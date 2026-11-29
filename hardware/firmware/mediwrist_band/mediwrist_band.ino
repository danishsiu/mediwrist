// MediWrist wristband firmware: ESP32-C3 Super Mini Plus + MAX30102 + MPU6050 (GY-521).
//
// Writes to Firebase in the shape the app reads (lib/vitals_service.dart):
//   patients/<uid>/current_vitals   heartRate, spo2, lastUpdated     every 10 s while on skin
//                                   deviceStatus "Danger", motionStatus "Fall Detected" on a fall
//   patients/<uid>/vitals_history   heartRate, spo2, timestamp       every minute (Trends)
//   patients/<uid>/device_health    connected, signalStrength, lastSync (+ batteryPercent)
// The account it reports to is linked from the band's setup page (account.h), so one band can
// move to a new account without reflashing.
// The fall write is what the notifyOnFallDetected Cloud Function and the app's monitoring
// service react to (siren, 15 s countdown, call). The band never writes "Safe" over an
// open fall: only the caregiver's "Mark as safe" in the app clears it.
//
// Board: "ESP32C3 Dev Module", Tools > USB CDC On Boot: Enabled. Setup in hardware/README.md.

#include <ArduinoJson.h>
#include <WiFi.h>
#include <esp_system.h>
#include <time.h>

#include "account.h"
#include "config.h"
#include "fall_detector.h"
#include "firebase_rest.h"
#include "sensors.h"
#include "wifi_setup.h"

FirebaseRest cloud;

bool connectedOnce = false;
bool fallOpen = false;        // a fall is in the database and not yet marked safe
bool fallUnsent = false;      // a fall was detected and hasn't reached the database yet
uint32_t fallClearedAt = 0;
long long lastSyncRequest = -1, lastSetupRequest = -1;
uint32_t lastVitals = 0, lastHistory = 0, lastHealth = 0, lastSyncPoll = 0, lastFallPoll = 0, lastLog = 0,
         lastSettingsPoll = 0;

bool due(uint32_t &last, uint32_t period) {
  if (last != 0 && millis() - last < period) return false;
  last = millis();
  if (last == 0) last = 1;
  return true;
}

const char *signalWord() {
  const long rssi = WiFi.RSSI();
  if (rssi >= -60) return "Excellent";
  if (rssi >= -70) return "Good";
  return "Poor";
}

int batteryPercent() {
  uint32_t mv = 0;
  for (int i = 0; i < 16; i++) mv += analogReadMilliVolts(PIN_BATTERY);
  mv = mv / 16 * 2;   // the divider halves the battery voltage
  // A LiPo's resting voltage against charge left, roughly.
  static const uint16_t curve[][2] = {{4200, 100}, {4100, 90}, {4000, 78}, {3900, 64}, {3800, 50},
                                      {3700, 34}, {3600, 18}, {3500, 8}, {3300, 0}};
  if (mv >= curve[0][0]) return 100;
  for (size_t i = 1; i < sizeof(curve) / sizeof(curve[0]); i++)
    if (mv >= curve[i][0])
      return curve[i][1] + (int)(mv - curve[i][0]) * (curve[i - 1][1] - curve[i][1]) / (curve[i - 1][0] - curve[i][0]);
  return 0;
}

bool wifiUp() {
  if (wifisetup::online()) {
    // Started here, not in setup(): SNTP before the network is up trips lwIP's
    // "Required to lock TCPIP core" assert and reboots the band (seen 2026-11-02).
    static bool ntpStarted = false;
    if (!ntpStarted) {
      ntpStarted = true;
      configTime(0, 0, "pool.ntp.org", "time.google.com");
    }
    return true;
  }
  return false;
}

// HTTPS needs the real date to check Google's certificates.
bool clockSet() { return time(nullptr) > 1700000000; }

// Why the chip last restarted. "brownout" on battery means the supply sagged under the Wi-Fi
// current peaks; it shows in the database because there is no serial cable to read.
const char *resetWord() {
  switch (esp_reset_reason()) {
    case ESP_RST_POWERON: return "power-on";
    case ESP_RST_BROWNOUT: return "brownout";
    case ESP_RST_SW: return "software";
    case ESP_RST_PANIC: return "crash";
    case ESP_RST_WDT: case ESP_RST_INT_WDT: case ESP_RST_TASK_WDT: return "watchdog";
    default: return "other";
  }
}

void sendHealth() {
  String json = String("{\"connected\":true,\"signalStrength\":\"") + signalWord() + "\",\"lastSync\":" +
                FirebaseRest::kServerTime +
                ",\"uptimeSeconds\":" + String(millis() / 1000) + ",\"lastReset\":\"" + resetWord() + "\",\"setupNetwork\":\"" + wifisetup::networkName() + "\"";
  if (HAS_BATTERY_DIVIDER) json += ",\"batteryPercent\":" + String(batteryPercent());
  json += "}";
  const int code = cloud.patch("device_health", json);
  Serial.printf("Device health sent: HTTP %d\n", code);
  if (code == 200) lastHealth = millis();
}

void sendFall() {
  const String json = String("{\"deviceStatus\":\"Danger\",\"motionStatus\":\"Fall Detected\",\"lastUpdated\":") +
                      FirebaseRest::kServerTime + "}";
  if (cloud.patch("current_vitals", json) == 200) {
    fallUnsent = false;
    lastFallPoll = millis();
    Serial.println("Fall sent: the app now counts down and calls");
  }
}

void checkFallCleared() {
  String status;
  if (cloud.get("current_vitals/deviceStatus", status) != 200) return;
  if (status.indexOf("Danger") < 0) {
    fallOpen = false;
    fallClearedAt = millis();
    Serial.println("Fall marked safe in the app");
  }
}

void sendVitals(bool toHistory) {
  const VitalsSnapshot v = sensors::latest();
  if (!v.contact || !v.valid || millis() - v.takenMs > READING_MAX_AGE_MS) return;   // nothing true to send
  const String reading = String("\"heartRate\":") + v.heartRate + ",\"spo2\":" + v.spo2;
  if (toHistory)
    cloud.post("vitals_history", "{" + reading + ",\"timestamp\":" + FirebaseRest::kServerTime + "}");
  else
    cloud.patch("current_vitals", "{" + reading + ",\"lastUpdated\":" + FirebaseRest::kServerTime + "}");
}

// The Device tab writes syncRequestedAt (Refresh: answer with fresh battery and signal) and
// setupRequestedAt (Open setup network: the same as holding BOOT). A request counts when it's
// newer than the last one seen; on the first poll after boot, when it's under a minute old, so
// one made while the band was starting isn't lost but an old one isn't replayed.
bool newRequest(long long at, long long lastSeen) {
  if (at <= 0) return false;
  if (lastSeen >= 0) return at > lastSeen;
  return (long long)time(nullptr) * 1000 - at < 60000;
}

void checkAppRequests() {
  String body;
  if (cloud.get("device_health", body) != 200) return;
  JsonDocument doc;
  if (deserializeJson(doc, body)) {
    Serial.printf("device_health unreadable: %s\n", body.substring(0, 120).c_str());
    return;
  }
  const long long sync = doc["syncRequestedAt"].as<long long>();
  const long long setup = doc["setupRequestedAt"].as<long long>();
  const bool syncAsked = newRequest(sync, lastSyncRequest);
  const bool setupAsked = newRequest(setup, lastSetupRequest);
  lastSyncRequest = sync;
  lastSetupRequest = setup;
  if (setupAsked) {
    Serial.println("Setup network requested from the app");
    // Said before going offline, so the app can show "open" and not wonder where the band went.
    cloud.patch("device_health", String("{\"connected\":false,\"setupOpenedAt\":") + FirebaseRest::kServerTime + "}");
    wifisetup::openSetup("asked from the app");
    return;
  }
  if (syncAsked) {
    Serial.println("Refresh requested from the app");
    sendHealth();
  }
}

// The caregiver's impact threshold, written only when they press Apply in the app
// (Profile > Fall Detection). No value means the standard one in FallConfig.
void checkFallSettings() {
  String body;
  if (cloud.get("settings/fall_detection/impactG", body) != 200) return;
  float g = body == "null" ? FallConfig().impactG : atof(body.c_str());
  if (g <= 0) return;
  if (g < FALL_IMPACT_MIN_G) g = FALL_IMPACT_MIN_G;
  if (g > FALL_IMPACT_MAX_G) g = FALL_IMPACT_MAX_G;
  if (fabsf(g - sensors::fallImpactG()) < 0.01f) return;
  sensors::setFallImpactG(g);
  Serial.printf("Fall impact threshold now %.2f g (from the app)\n", g);
}

void onFirstConnect() {
  String status;
  if (cloud.get("current_vitals/deviceStatus", status) != 200) return;
  if (status.indexOf("Danger") >= 0) {
    fallOpen = true;   // an earlier fall that nobody has marked safe yet
    Serial.println("An earlier fall is still open in the app");
  } else if (status == "null") {
    // notifyOnFallDetected fires on a change to deviceStatus, so it must exist first.
    cloud.patch("current_vitals", "{\"deviceStatus\":\"Safe\",\"motionStatus\":\"Normal\"}");
  }
  checkFallSettings();
  lastSettingsPoll = millis();
  sendHealth();
  connectedOnce = true;
}

void logStatus() {
  const VitalsSnapshot v = sensors::latest();
  Serial.printf("%s  HR %d  SpO2 %d%%  peak %.1f g  | Wi-Fi %s  | cloud %s%s\n", v.contact ? "on skin" : "no contact",
                v.valid ? v.heartRate : 0, v.valid ? v.spo2 : 0, sensors::takePeakG(),
                wifisetup::portalOpen() ? "setup open" : WiFi.status() == WL_CONNECTED ? signalWord() : "down", cloud.ready() ? "ok" : "not signed in",
                fallOpen ? "  | FALL OPEN" : "");
}

void setup() {
  Serial.begin(115200);
  delay(1500);
  Serial.println("\nMediWrist band starting");
  if (HAS_BATTERY_DIVIDER) analogSetPinAttenuation(PIN_BATTERY, ADC_11db);
  sensors::begin();
  sensors::startTask();
  account::begin();
  wifisetup::begin();
}

void loop() {
  if (account::restartDue()) ESP.restart();   // a new account (or none): start clean, nothing carried over
  if (sensors::takeFall() && !fallOpen && (fallClearedAt == 0 || millis() - fallClearedAt > FALL_COOLDOWN_MS)) {
    Serial.println("FALL DETECTED");
    fallOpen = true;
    fallUnsent = true;
  }
  if (due(lastLog, 2000)) logStatus();

  const bool up = wifiUp();
  if (!account::linked()) {
    wifisetup::openSetup("no account linked yet");
    delay(50);
    return;
  }
  if (!up || !clockSet()) {
    delay(50);
    return;
  }
  if (!cloud.ready() && !cloud.signIn()) {
    // A refused email or password won't start working on a retry (and retries soon lock the
    // account out), so open the setup page to have it re-linked. It closes after 5 idle
    // minutes, and the band tries once more.
    if (cloud.credentialsRejected())
      wifisetup::openSetup("the account's sign-in was refused");
    else
      delay(5000);
    return;
  }
  if (!connectedOnce) onFirstConnect();

  if (fallUnsent) sendFall();   // first, before anything else
  if (fallOpen && !fallUnsent && due(lastFallPoll, FALL_POLL_EVERY_MS)) checkFallCleared();
  if (due(lastVitals, VITALS_EVERY_MS)) sendVitals(false);
  if (due(lastHistory, HISTORY_EVERY_MS)) sendVitals(true);
  if (due(lastSyncPoll, SYNC_POLL_EVERY_MS)) checkAppRequests();
  if (due(lastSettingsPoll, SETTINGS_POLL_EVERY_MS)) checkFallSettings();
  if (due(lastHealth, HEALTH_EVERY_MS)) sendHealth();
  delay(20);
}

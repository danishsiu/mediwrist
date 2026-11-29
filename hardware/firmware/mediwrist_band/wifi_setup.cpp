#include "wifi_setup.h"

#include <DNSServer.h>
#include <Preferences.h>
#include <WebServer.h>
#include <WiFi.h>

#include "account.h"
#include "config.h"
#if __has_include("secrets.h")
#include "secrets.h"
#endif
#ifndef WIFI_SSID
#define WIFI_SSID ""
#define WIFI_PASSWORD ""
#endif

namespace wifisetup {
namespace {

constexpr int kMaxSaved = 5;
constexpr uint32_t kRetryMs = 15000;
constexpr uint32_t kPortalAfterMs = 60000;      // offline this long: open the setup network
constexpr uint32_t kPortalIdleMs = 300000;      // nobody on the page this long: go back to retrying
constexpr uint32_t kHoldMs = 2000;              // BOOT held this long opens the setup network

struct Network {
  String ssid, pass;
};

Network saved[kMaxSaved];
int savedCount = 0;

Preferences prefs;
WebServer server(80);
DNSServer dns;
bool portal = false;
bool serverStarted = false;
uint32_t portalActivity = 0;
uint32_t offlineSince = 0;   // 0 while online
uint32_t lastTry = 0;
uint32_t buttonDownAt = 0;
uint32_t joinAt = 0;         // after a save: join this many ms after the reply has gone out
bool joinNewest = false;     // the first try after a save goes to the network just saved
String scanHtml;
String apName;
String lastFailSsid, lastFailWhy;   // why the last join failed, for the log and the setup page

// The router's reason, in words a caregiver can act on.
const char *reasonWord(uint8_t r) {
  switch (r) {
    case WIFI_REASON_AUTH_FAIL:
    case WIFI_REASON_4WAY_HANDSHAKE_TIMEOUT:
    case WIFI_REASON_HANDSHAKE_TIMEOUT:
    case WIFI_REASON_MIC_FAILURE:
      return "wrong password";
    case WIFI_REASON_NO_AP_FOUND:
      return "network not found (out of range, or 5 GHz only)";
    case WIFI_REASON_NO_AP_FOUND_W_COMPATIBLE_SECURITY:
    case WIFI_REASON_NO_AP_FOUND_IN_AUTHMODE_THRESHOLD:
      return "the network's security type isn't supported";
    case WIFI_REASON_BEACON_TIMEOUT:
    case WIFI_REASON_NO_AP_FOUND_IN_RSSI_THRESHOLD:
      return "signal too weak";
    case WIFI_REASON_ASSOC_TOOMANY:
      return "the router is full";
    default:
      return nullptr;
  }
}

void onDisconnect(arduino_event_id_t, arduino_event_info_t info) {
  const uint8_t r = info.wifi_sta_disconnected.reason;
  if (r == WIFI_REASON_ASSOC_LEAVE) return;   // our own disconnect before a retry
  lastFailSsid = String((const char *)info.wifi_sta_disconnected.ssid).substring(0, info.wifi_sta_disconnected.ssid_len);
  const char *w = reasonWord(r);
  lastFailWhy = w ? String(w) : "couldn't connect (reason " + String(r) + ")";
  Serial.printf("Wi-Fi \"%s\": %s\n", lastFailSsid.c_str(), lastFailWhy.c_str());
}

// ---- Remembered networks ----

void load() {
  prefs.begin("wifi", true);
  savedCount = min<int>(prefs.getInt("n", 0), kMaxSaved);
  for (int i = 0; i < savedCount; i++) {
    saved[i].ssid = prefs.getString(("s" + String(i)).c_str(), "");
    saved[i].pass = prefs.getString(("p" + String(i)).c_str(), "");
  }
  prefs.end();
}

void store() {
  prefs.begin("wifi", false);
  prefs.clear();
  prefs.putInt("n", savedCount);
  for (int i = 0; i < savedCount; i++) {
    prefs.putString(("s" + String(i)).c_str(), saved[i].ssid);
    prefs.putString(("p" + String(i)).c_str(), saved[i].pass);
  }
  prefs.end();
}

void remember(const String &ssid, const String &pass) {
  int at = savedCount;
  for (int i = 0; i < savedCount; i++)
    if (saved[i].ssid == ssid) at = i;
  if (at == savedCount) at = min(savedCount, kMaxSaved - 1);   // a sixth pushes out the oldest
  for (int i = at; i > 0; i--) saved[i] = saved[i - 1];
  saved[0] = {ssid, pass};
  if (savedCount < kMaxSaved && at == savedCount) savedCount++;
  store();
}

void forget(const String &ssid) {
  int w = 0;
  for (int i = 0; i < savedCount; i++)
    if (saved[i].ssid != ssid) saved[w++] = saved[i];
  savedCount = w;
  store();
}

bool hasFallback() { return strlen(WIFI_SSID) > 0 && String(WIFI_SSID) != "your-wifi-name"; }
bool anyKnown() { return savedCount > 0 || hasFallback(); }

// ---- Status light: blinks while the setup network is open ----

void led(bool on) {
  if (PIN_STATUS_LED < 0) return;
  digitalWrite(PIN_STATUS_LED, on == STATUS_LED_ACTIVE_LOW ? LOW : HIGH);
}

// ---- Joining ----

void staMode() {
  WiFi.mode(WIFI_STA);
  if (WIFI_LOW_TX_POWER) WiFi.setTxPower(WIFI_POWER_8_5dBm);
  WiFi.setSleep(true);   // modem sleep between packets: most of the battery saving
}

// Joins the strongest remembered network in range. A network that isn't in the scan may be
// hidden, so with none in range the newest one is tried blind.
void tryJoin() {
  WiFi.disconnect();
  if (joinNewest && savedCount > 0) {
    joinNewest = false;
    Serial.printf("Connecting to Wi-Fi \"%s\"...\n", saved[0].ssid.c_str());
    WiFi.begin(saved[0].ssid.c_str(), saved[0].pass.c_str());
    return;
  }
  const int found = WiFi.scanNetworks(false, false, false, 120);
  const Network *best = nullptr;
  long bestRssi = -1000;
  Network fallback{WIFI_SSID, WIFI_PASSWORD};
  for (int i = 0; i < found; i++) {
    const String ssid = WiFi.SSID(i);
    const Network *match = nullptr;
    for (int k = 0; k < savedCount && !match; k++)
      if (saved[k].ssid == ssid) match = &saved[k];
    if (!match && hasFallback() && fallback.ssid == ssid) match = &fallback;
    if (match && WiFi.RSSI(i) > bestRssi) {
      best = match;
      bestRssi = WiFi.RSSI(i);
    }
  }
  WiFi.scanDelete();
  if (!best) best = savedCount > 0 ? &saved[0] : &fallback;
  Serial.printf("Connecting to Wi-Fi \"%s\"%s...\n", best->ssid.c_str(), bestRssi > -1000 ? "" : " (not seen in scan)");
  WiFi.begin(best->ssid.c_str(), best->pass.c_str());
}

// ---- The setup page ----

String esc(const String &s) {
  String o;
  o.reserve(s.length() + 8);
  for (char c : s) {
    if (c == '&') o += "&amp;";
    else if (c == '<') o += "&lt;";
    else if (c == '>') o += "&gt;";
    else if (c == '"') o += "&quot;";
    else if (c == '\'') o += "&#39;";
    else o += c;
  }
  return o;
}

const char kHead[] PROGMEM = R"(<!doctype html><html><head><meta charset=utf-8>
<meta name=viewport content="width=device-width,initial-scale=1"><title>MediWrist Setup</title><style>
body{font-family:system-ui,sans-serif;background:#E3EDEF;color:#14262A;margin:0;padding:16px;max-width:480px;margin:auto}
h1{font-size:22px;margin:8px 0 4px}h2{font-size:16px;margin:24px 0 8px}p{line-height:1.45;margin:6px 0}
.w{background:#fff;border-radius:12px;padding:12px;margin:8px 0}
button,input{font:inherit;box-sizing:border-box;width:100%;min-height:48px;border-radius:10px}
input{border:1px solid #9DB3B8;padding:0 12px;margin:4px 0 12px;background:#fff}
button{border:0;background:#2B616D;color:#fff;font-weight:600;margin-top:4px}
.n{background:#F2F7F8;color:#14262A;text-align:left;padding:0 12px;font-weight:500;display:flex;justify-content:space-between;align-items:center}
.f{background:none;color:#8A2B2B;width:auto;min-height:40px;padding:0 8px;margin:0}
.r{display:flex;justify-content:space-between;align-items:center;gap:8px}.m{color:#4C6267;font-size:14px}
</style></head><body><h1>Wristband Setup</h1>)";

void page(const String &body) {
  portalActivity = millis();
  server.send(200, "text/html", String(FPSTR(kHead)) + body + "</body></html>");
}

const char *bars(long rssi) { return rssi >= -60 ? "Strong" : rssi >= -70 ? "Good" : "Weak"; }

void scan() {
  const int found = WiFi.scanNetworks(false, false, false, 150);
  scanHtml = "";
  String seen = "\n";
  for (int i = 0; i < found; i++) {
    const String ssid = WiFi.SSID(i);
    if (ssid.isEmpty() || seen.indexOf("\n" + ssid + "\n") >= 0) continue;   // one row per name
    seen += ssid + "\n";
    scanHtml += "<button type=button class=n data-n=\"" + esc(ssid) + "\" onclick=\"s.value=this.dataset.n;p.focus()\">" +
                esc(ssid) + "<span class=m>" + bars(WiFi.RSSI(i)) + "</span></button>";
  }
  WiFi.scanDelete();
  if (scanHtml.isEmpty()) scanHtml = "<p class=m>No networks found. Is the router on, and on 2.4 GHz?</p>";
}

void handleRoot() {
  String b;
  if (!lastFailSsid.isEmpty())
    b += "<p class=w style=\"color:#8A2B2B\">Couldn't join <b>" + esc(lastFailSsid) + "</b>: " + esc(lastFailWhy) +
         ".</p>";
  if (account::linked() && !account::problem().isEmpty())
    b += "<p class=w style=\"color:#8A2B2B\">Couldn't sign in as <b>" + esc(account::email()) + "</b>: " +
         esc(account::problem()) + ". Link the account again below.</p>";
  else if (!account::linked())
    b += "<p class=w>No account is linked yet. Link one under Account, below.</p>";
  b +=
      "<p>Pick the network the wristband should use, type its password and press Save. "
      "Only 2.4 GHz networks work.</p><h2>Networks Nearby</h2><div class=w>" +
      scanHtml +
      "<form action=/rescan method=post><button class=n style=justify-content:center>Search again</button></form></div>"
      "<form action=/save method=post class=w><label for=s>Network name</label><input id=s name=s required maxlength=32>"
      "<label for=p>Password</label><input id=p name=p type=password maxlength=64 autocomplete=off>"
      "<button>Save</button></form>";
  if (savedCount > 0) {
    b += "<h2>Remembered Networks</h2><div class=w>";
    for (int i = 0; i < savedCount; i++)
      b += "<form action=/forget method=post class=r><span>" + esc(saved[i].ssid) +
           "</span><input type=hidden name=s value=\"" + esc(saved[i].ssid) + "\"><button class=f>Forget</button></form>";
    b += "<p class=m>The wristband joins whichever of these is strongest.</p></div>";
  }
  b += "<h2>Account</h2><div class=w>";
  b += account::linked() ? "<p>Reporting to <b>" + esc(account::email()) + "</b>.</p>"
                         : String("<p>Not linked to an account.</p>");
  b += "<p class=m>Type the email and password the caregiver signs in to the MediWrist app with. "
       "The wristband restarts and sends its readings and falls to that account.</p>"
       "<form action=/link method=post><label for=e>Email</label>"
       "<input id=e name=e type=email required maxlength=128 autocomplete=off autocapitalize=none>"
       "<label for=k>Password</label><input id=k name=k type=password required maxlength=128 autocomplete=off>"
       "<button>Link This Account</button></form>";
  if (account::linked())
    b += "<form action=/unlink method=post class=r><span class=m>Giving the wristband to someone else?</span>"
         "<button class=f>Unlink</button></form>";
  b += "</div>";
  page(b);
}

void handleLink() {
  String email = server.arg("e");
  email.trim();
  const String pass = server.arg("k");
  if (email.indexOf('@') < 1 || email.length() > 128 || pass.isEmpty() || pass.length() > 128) {
    page("<p>That doesn't look right: type the account's email address and its password.</p>"
         "<form action=/ method=get><button>Back</button></form>");
    return;
  }
  account::link(email, pass);
  page("<p>Linked to <b>" + esc(email) + "</b>. The wristband is restarting, and this setup network will close.</p>"
       "<p>Within a minute its readings appear in the app for that account. If the light starts blinking again, "
       "the email or password was refused: join <b>" + esc(apName) + "</b> again and the page says why.</p>");
}

void handleUnlink() {
  account::unlink();
  page("<p>Unlinked. The wristband is restarting and won't send anything until an account is linked. "
       "Its setup network opens again in a moment: join <b>" + esc(apName) + "</b> to link one.</p>");
}

void handleSave() {
  const String ssid = server.arg("s");
  const String pass = server.arg("p");
  if (ssid.isEmpty() || ssid.length() > 32 || pass.length() > 64 || (pass.length() > 0 && pass.length() < 8)) {
    page("<p>That doesn't look right: a Wi-Fi password is empty or 8 to 64 characters.</p>"
         "<form action=/ method=get><button>Back</button></form>");
    return;
  }
  remember(ssid, pass);
  Serial.printf("Wi-Fi \"%s\" saved from the setup page\n", ssid.c_str());
  page("<p>Saved. The wristband is now joining <b>" + esc(ssid) +
       "</b>, and this setup network will close.</p>"
       "<p>When the light stops blinking it is online. If it starts blinking again within a minute or two, "
       "the password was wrong: join <b>" + esc(apName) + "</b> again and re-enter it.</p>");
  joinAt = millis() + 1500;   // let the reply reach the phone first
  joinNewest = true;
}

void handleForget() {
  forget(server.arg("s"));
  server.sendHeader("Location", "/");
  server.send(303);
}

void handleRescan() {
  scan();
  server.sendHeader("Location", "/");
  server.send(303);
}

// Phones probe a fixed address when they join a network; answering every unknown path with
// the setup page makes them pop it up on their own ("Sign in to network").
void handleOther() {
  server.sendHeader("Location", "http://192.168.4.1/");
  server.send(302);
}

void openPortal(const char *why) {
  if (portal) return;
  const bool open = strlen(SETUP_AP_PASSWORD) == 0;
  Serial.printf("Opening the Wi-Fi setup network (%s): join \"%s\", %s%s%s\n", why, apName.c_str(),
                open ? "no password" : "password \"", SETUP_AP_PASSWORD, open ? "" : "\"");
  WiFi.disconnect();
  WiFi.setSleep(false);   // modem sleep isn't allowed with an access point up
  WiFi.mode(WIFI_AP_STA);
  if (WIFI_LOW_TX_POWER) WiFi.setTxPower(WIFI_POWER_8_5dBm);
  scan();
  WiFi.softAP(apName.c_str(), open ? nullptr : SETUP_AP_PASSWORD);
  dns.start(53, "*", WiFi.softAPIP());
  if (!serverStarted) {
    server.on("/", HTTP_GET, handleRoot);
    server.on("/save", HTTP_POST, handleSave);
    server.on("/forget", HTTP_POST, handleForget);
    server.on("/rescan", HTTP_POST, handleRescan);
    server.on("/link", HTTP_POST, handleLink);
    server.on("/unlink", HTTP_POST, handleUnlink);
    server.onNotFound(handleOther);
    serverStarted = true;
  }
  server.begin();
  portal = true;
  portalActivity = millis();
}

void closePortal() {
  if (!portal) return;
  server.stop();
  dns.stop();
  WiFi.softAPdisconnect(true);
  portal = false;
  led(false);
  staMode();
  lastTry = 0;
  offlineSince = millis();
  Serial.println("Wi-Fi setup network closed");
}

bool buttonHeld() {
  if (digitalRead(PIN_SETUP_BUTTON) != LOW) {
    buttonDownAt = 0;
    return false;
  }
  if (buttonDownAt == 0) buttonDownAt = millis() | 1;
  return millis() - buttonDownAt >= kHoldMs;
}

}  // namespace

void begin() {
  load();
  WiFi.onEvent(onDisconnect, ARDUINO_EVENT_WIFI_STA_DISCONNECTED);
  pinMode(PIN_SETUP_BUTTON, INPUT_PULLUP);
  if (PIN_STATUS_LED >= 0) pinMode(PIN_STATUS_LED, OUTPUT);
  led(false);
  const uint64_t mac = ESP.getEfuseMac();
  char name[24];
  snprintf(name, sizeof(name), "MediWrist-%02X%02X", (uint8_t)(mac >> 32), (uint8_t)(mac >> 40));
  apName = name;
  staMode();
  offlineSince = millis();
  Serial.printf("%d remembered Wi-Fi network(s)%s\n", savedCount, hasFallback() ? " + the one in secrets.h" : "");
}

bool portalOpen() { return portal; }

void openSetup(const char *why) { openPortal(why); }

const String &networkName() { return apName; }

bool online() {
  if (!portal && buttonHeld()) openPortal("BOOT held");

  if (portal) {
    dns.processNextRequest();
    server.handleClient();
    led((millis() / 500) % 2);
    if (joinAt && (long)(millis() - joinAt) >= 0) {
      joinAt = 0;
      closePortal();
    } else if (anyKnown() && account::linked() && millis() - portalActivity > kPortalIdleMs) {
      closePortal();   // the old network (or Firebase) may simply have been down: try it again
    }
    return false;
  }

  if (WiFi.status() == WL_CONNECTED) {
    if (offlineSince) Serial.printf("Wi-Fi joined: \"%s\"\n", WiFi.SSID().c_str());
    offlineSince = 0;
    lastFailSsid = "";
    return true;
  }
  if (offlineSince == 0) offlineSince = millis();
  if (!anyKnown()) {
    openPortal("no Wi-Fi saved yet");
    return false;
  }
  if (millis() - offlineSince > kPortalAfterMs) {
    openPortal("can't join a remembered network");
    return false;
  }
  if (lastTry == 0 || millis() - lastTry > kRetryMs) {
    lastTry = millis();
    tryJoin();
  }
  return false;
}

}  // namespace wifisetup

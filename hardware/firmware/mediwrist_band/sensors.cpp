#include "sensors.h"

#include <Wire.h>

#include "MAX30105.h"
#include "config.h"
#include "fall_detector.h"
#include "spo2_algorithm.h"

namespace {

constexpr uint8_t MPU_ADDR = 0x68;
constexpr float LSB_PER_G = 4096.0f;      // +-8 g range: a fall's impact stays on scale

MAX30105 pulse;
FallDetector fall;
bool imuOk = false;
bool pulseOk = false;

SemaphoreHandle_t lock;
VitalsSnapshot shared;
volatile bool fallPending = false;
volatile float peakG = 0;
volatile float pendingImpactG = 0;   // set from loop(), taken up by the sensor task
volatile float usedImpactG = FallConfig().impactG;

// The Maxim algorithm expects 100 samples at 25 per second: 4 s of signal.
// It is re-run every second over the latest 4 s.
constexpr int kWindow = BUFFER_SIZE;
constexpr int kStep = FreqS;
uint32_t irBuf[kWindow], redBuf[kWindow];
int filled = 0;
int sinceRun = 0;

// One window a second, so nine is about the last nine seconds of good signal.
constexpr int kMedian = 9;
int hrHistory[kMedian], spo2History[kMedian];
int historyCount = 0, historyNext = 0;

// A window this far from the running median is motion or a slipped strap, not the
// pulse changing. Five in a row means the pulse really did change, so start over.
constexpr int kMaxHrJump = 15;       // bpm
constexpr int kMaxSpo2Jump = 3;      // percentage points
constexpr int kOutliersToReset = 5;
int outlierRun = 0;
bool mpuWrite(uint8_t reg, uint8_t value) {
  Wire.beginTransmission(MPU_ADDR);
  Wire.write(reg);
  Wire.write(value);
  return Wire.endTransmission() == 0;
}

bool mpuRead(uint8_t reg, uint8_t *out, uint8_t n) {
  Wire.beginTransmission(MPU_ADDR);
  Wire.write(reg);
  if (Wire.endTransmission(false) != 0) return false;
  if (Wire.requestFrom(MPU_ADDR, n) != n) return false;
  for (uint8_t i = 0; i < n; i++) out[i] = Wire.read();
  return true;
}

bool startImu() {
  uint8_t who = 0;
  if (!mpuRead(0x75, &who, 1)) return false;   // clone chips report other ids; any answer will do
  mpuWrite(0x6B, 0x01);                          // wake, clock from the gyro PLL
  delay(10);
  mpuWrite(0x1A, 0x03);                          // 44 Hz low-pass
  mpuWrite(0x19, 9);                             // 1 kHz / (1 + 9) = 100 Hz
  mpuWrite(0x1C, 0x10);                          // accelerometer +-8 g
  Serial.printf("MPU6050 ok (id 0x%02X)\n", who);
  return true;
}

bool startPulse() {
  if (!pulse.begin(Wire, I2C_SPEED_FAST)) return false;
  // LED 60 (about 12 mA), average 4, red + IR, 100 samples/s, 411 us, 4096 nA:
  // 25 averaged samples a second, the rate the SpO2 algorithm is written for.
  // 100 (about 20 mA) gave no valid reading at all on the owner's wrist (2026-11-02).
  pulse.setup(60, 4, 2, 100, 411, 4096);
  Serial.println("MAX30102 ok");
  return true;
}

int median(const int *values, int n) {
  int sorted[kMedian];
  for (int i = 0; i < n; i++) sorted[i] = values[i];
  for (int i = 1; i < n; i++)
    for (int j = i; j > 0 && sorted[j - 1] > sorted[j]; j--) {
      int t = sorted[j];
      sorted[j] = sorted[j - 1];
      sorted[j - 1] = t;
    }
  return sorted[n / 2];
}

void readImu(uint32_t now) {
  uint8_t b[6];
  if (!mpuRead(0x3B, b, 6)) return;
  const int16_t x = (int16_t)((b[0] << 8) | b[1]);
  const int16_t y = (int16_t)((b[2] << 8) | b[3]);
  const int16_t z = (int16_t)((b[4] << 8) | b[5]);
  const float gx = x / LSB_PER_G, gy = y / LSB_PER_G, gz = z / LSB_PER_G;
  const float mag = sqrtf(gx * gx + gy * gy + gz * gz);
  if (mag > peakG) peakG = mag;
  const float newImpact = pendingImpactG;
  if (newImpact > 0) {
    fall.setImpactG(newImpact);
    usedImpactG = newImpact;
    pendingImpactG = 0;
  }
  const bool fell = fall.update(gx, gy, gz, now);
  FallDetector::Report r;
  if (fall.takeReport(r))
    Serial.printf("Fall check: impact %.1f g (needs >= %.2f), movement %.2f g (needs <= %.2f), turned %.0f deg (needs >= %.0f) -> %s\n",
                  r.impactG, fall.config().impactG, r.stdG, fall.config().stillStdG, r.tiltDeg,
                  fall.config().minTiltDeg, fell ? "FALL" : "not a fall");
  if (fell) fallPending = true;
}

void computeVitals(uint32_t now) {
  uint64_t irSum = 0;
  for (int i = 0; i < kWindow; i++) irSum += irBuf[i];
  const bool contact = irSum / kWindow >= CONTACT_IR;

  int32_t spo2 = 0, hr = 0;
  int8_t spo2Valid = 0, hrValid = 0;
  if (contact) maxim_heart_rate_and_oxygen_saturation(irBuf, kWindow, redBuf, &spo2, &spo2Valid, &hr, &hrValid);
  const bool good = contact && hrValid && spo2Valid && hr >= HR_MIN && hr <= HR_MAX && spo2 >= SPO2_MIN &&
                    spo2 <= 100;

  xSemaphoreTake(lock, portMAX_DELAY);
  shared.contact = contact;
  if (!contact) {
    historyCount = 0;   // a new placement starts a new median
    outlierRun = 0;
  }
  bool accept = good;
  if (good && historyCount >= 3) {
    const int hrMid = median(hrHistory, historyCount), spo2Mid = median(spo2History, historyCount);
    if (abs((int)hr - hrMid) > kMaxHrJump || abs((int)spo2 - spo2Mid) > kMaxSpo2Jump) {
      accept = false;
      if (++outlierRun >= kOutliersToReset) {
        historyCount = 0;
        historyNext = 0;
        outlierRun = 0;
        accept = true;
      }
    } else {
      outlierRun = 0;
    }
  }
  if (accept) {
    // The algorithm jumps around from window to window; the median of the last
    // nine good windows is what gets reported.
    hrHistory[historyNext] = hr;
    spo2History[historyNext] = spo2;
    historyNext = (historyNext + 1) % kMedian;
    if (historyCount < kMedian) historyCount++;
    shared.heartRate = median(hrHistory, historyCount);
    shared.spo2 = median(spo2History, historyCount);
    shared.valid = true;
    shared.takenMs = now;
  }
  xSemaphoreGive(lock);
}

void readPulse(uint32_t now) {
  pulse.check();
  while (pulse.available()) {
    if (filled == kWindow) {
      memmove(irBuf, irBuf + kStep, (kWindow - kStep) * sizeof(uint32_t));
      memmove(redBuf, redBuf + kStep, (kWindow - kStep) * sizeof(uint32_t));
      filled = kWindow - kStep;
    }
    redBuf[filled] = pulse.getFIFORed();
    irBuf[filled] = pulse.getFIFOIR();
    filled++;
    sinceRun++;
    pulse.nextSample();
    if (filled == kWindow && sinceRun >= kStep) {
      sinceRun = 0;
      computeVitals(now);
    }
  }
}

void sensorTask(void *) {
  TickType_t wake = xTaskGetTickCount();
  for (;;) {
    const uint32_t now = millis();
    if (imuOk) readImu(now);
    if (pulseOk) readPulse(now);
    vTaskDelayUntil(&wake, pdMS_TO_TICKS(10));
  }
}

}  // namespace

namespace sensors {

bool begin() {
  lock = xSemaphoreCreateMutex();
  Wire.begin(PIN_SDA, PIN_SCL, 400000);
  imuOk = startImu();
  if (!imuOk) Serial.println("MPU6050 not found at 0x68: check SDA/SCL/3V3/GND to the GY-521");
  pulseOk = startPulse();
  if (!pulseOk) Serial.println("MAX30102 not found at 0x57: check SDA/SCL/VIN/GND to the MAX30102");
  return imuOk && pulseOk;
}

void startTask() {
  // Above loop() (priority 1), so TLS handshakes can't starve the accelerometer.
  xTaskCreate(sensorTask, "sensors", 6144, nullptr, 3, nullptr);
}

VitalsSnapshot latest() {
  xSemaphoreTake(lock, portMAX_DELAY);
  VitalsSnapshot copy = shared;
  xSemaphoreGive(lock);
  return copy;
}

bool takeFall() {
  if (!fallPending) return false;
  fallPending = false;
  return true;
}

float takePeakG() {
  const float peak = peakG;
  peakG = 0;
  return peak;
}

void setFallImpactG(float g) { pendingImpactG = g; }
float fallImpactG() { return usedImpactG; }

bool imuReady() { return imuOk; }
bool pulseReady() { return pulseOk; }

}  // namespace sensors

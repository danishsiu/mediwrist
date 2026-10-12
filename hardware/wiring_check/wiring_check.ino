// MediWrist bench check: run once after soldering, before closing the case.
// Arduino IDE, board "ESP32C3 Dev Module", Tools > USB CDC On Boot: Enabled, Serial Monitor at 115200.
// Expect: MPU6050 at 0x68 (WHO_AM_I 0x68), MAX30102 at 0x57 (PART_ID 0x15), then live readings.
#include <Wire.h>

constexpr int PIN_SDA = 4;
constexpr int PIN_SCL = 3;
constexpr int PIN_IMU_INT = 1;   // optional wire

constexpr uint8_t MPU_ADDR = 0x68;
constexpr uint8_t MAX_ADDR = 0x57;

uint8_t readReg(uint8_t addr, uint8_t reg) {
  Wire.beginTransmission(addr);
  Wire.write(reg);
  if (Wire.endTransmission(false) != 0) return 0;
  if (Wire.requestFrom(addr, (uint8_t)1) != 1) return 0;
  return Wire.read();
}

void writeReg(uint8_t addr, uint8_t reg, uint8_t value) {
  Wire.beginTransmission(addr);
  Wire.write(reg);
  Wire.write(value);
  Wire.endTransmission();
}

void check(const char *name, uint8_t addr, uint8_t idReg, uint8_t expected) {
  uint8_t id = readReg(addr, idReg);
  const char *verdict = id == expected ? "OK" : id == 0 ? "FAIL: no answer, check its 4 wires"
                                                      : "answers, other id (clone chips do this; fine)";
  Serial.printf("%-9s 0x%02X: id 0x%02X %s\n", name, addr, id, verdict);
}

void setup() {
  Serial.begin(115200);
  delay(2000);
  pinMode(PIN_IMU_INT, INPUT);
  Wire.begin(PIN_SDA, PIN_SCL, 400000);

  Serial.println("\nI2C scan:");
  for (uint8_t a = 1; a < 127; a++) {
    Wire.beginTransmission(a);
    if (Wire.endTransmission() == 0) Serial.printf("  found 0x%02X\n", a);
  }
  check("MPU6050", MPU_ADDR, 0x75, 0x68);
  check("MAX30102", MAX_ADDR, 0xFF, 0x15);

  writeReg(MPU_ADDR, 0x6B, 0x00);             // wake the MPU6050
  writeReg(MAX_ADDR, 0x09, 0x40);             // MAX30102 reset
  delay(10);
  writeReg(MAX_ADDR, 0x09, 0x03);             // SpO2 mode (red + IR)
  writeReg(MAX_ADDR, 0x0A, 0x27);             // 4096 nA range, 100 sps, 411 us
  writeReg(MAX_ADDR, 0x0C, 0x24);             // red LED ~7 mA
  writeReg(MAX_ADDR, 0x0D, 0x24);             // IR LED ~7 mA
}

void loop() {
  Wire.beginTransmission(MPU_ADDR);
  Wire.write(0x3B);
  Wire.endTransmission(false);
  Wire.requestFrom(MPU_ADDR, (uint8_t)6);
  int16_t ax = (Wire.read() << 8) | Wire.read();
  int16_t ay = (Wire.read() << 8) | Wire.read();
  int16_t az = (Wire.read() << 8) | Wire.read();

  Wire.beginTransmission(MAX_ADDR);
  Wire.write(0x07);                           // FIFO data: 3 bytes red, 3 bytes IR
  Wire.endTransmission(false);
  Wire.requestFrom(MAX_ADDR, (uint8_t)6);
  uint32_t red = 0, ir = 0;
  for (int i = 0; i < 3; i++) red = (red << 8) | Wire.read();
  for (int i = 0; i < 3; i++) ir = (ir << 8) | Wire.read();

  // Lying flat, |a| is about 1.00 g. IR jumps from a few thousand to over 50000 with a finger on the sensor.
  Serial.printf("accel g: %5.2f %5.2f %5.2f   IR %6lu  red %6lu   INT %d\n",
                ax / 16384.0, ay / 16384.0, az / 16384.0, (unsigned long)(ir & 0x3FFFF), (unsigned long)(red & 0x3FFFF), digitalRead(PIN_IMU_INT));
  delay(250);
}

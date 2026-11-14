#pragma once
#include <Arduino.h>

struct VitalsSnapshot {
  bool contact = false;     // the sensor is on skin
  bool valid = false;       // heartRate and spo2 hold a real reading
  int heartRate = 0;        // bpm, median of the last few good readings
  int spo2 = 0;             // %
  uint32_t takenMs = 0;     // millis() of the last good reading
};

// The GY-521 and MAX30102 share one I2C bus, so both are read from one task at
// 100 Hz. Wi-Fi and HTTPS run in loop(), and a slow upload never makes this task
// miss accelerometer samples.
namespace sensors {
bool begin();               // false if either sensor didn't answer (see Serial)
void startTask();
VitalsSnapshot latest();
bool takeFall();            // true once for each confirmed fall
float takePeakG();
void setFallImpactG(float g);   // applied by the sensor task before its next sample
float fallImpactG();            // the threshold in use          // the hardest acceleration since the last call, for the serial log
bool imuReady();
bool pulseReady();
}  // namespace sensors

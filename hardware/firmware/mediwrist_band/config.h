#pragma once
#include <stdint.h>

// ---- Pins (hardware/wiring.png) ----
constexpr int PIN_SDA = 4;
constexpr int PIN_SCL = 3;
constexpr int PIN_BATTERY = 0;          // only read when HAS_BATTERY_DIVIDER is true

// Two 100 kOhm resistors from TP4056 B+ to GPIO0 to GND (the divider on wiring.png; not in
// the kit). Set false if the divider isn't fitted: GPIO0 would float and report nonsense.
constexpr bool HAS_BATTERY_DIVIDER = true;

// Some ESP32-C3 Super Mini boards won't join Wi-Fi at full transmit power. If yours
// keeps failing to connect next to the router, set this to true.
constexpr bool WIFI_LOW_TX_POWER = true;

// ---- Firebase project: the same public client values as lib/firebase_options.dart ----
#define FIREBASE_API_KEY "AIzaSyClgKwndSDhBfPZhtIwfecufCGQ_CNQYJM"
#define FIREBASE_DB_HOST "mediwrist-f35e9-default-rtdb.asia-southeast1.firebasedatabase.app"

// ---- What the band sends, and how often ----
// Every write to current_vitals runs the notifyOnAbnormalVitals Cloud Function once, so
// this is a cost as well as a freshness choice. The app counts a reading stale after
// 10 minutes (readingFreshFor in lib/device_link.dart).
constexpr uint32_t VITALS_EVERY_MS = 10000;
constexpr uint32_t HISTORY_EVERY_MS = 60000;       // one Trends point a minute
constexpr uint32_t HEALTH_EVERY_MS = 15000;        // battery, signal, lastSync: the Device tab stays live on its own
constexpr uint32_t SYNC_POLL_EVERY_MS = 20000;     // the app's Refresh writes syncRequestedAt
constexpr uint32_t FALL_POLL_EVERY_MS = 5000;      // while a fall is open, wait for "Mark as safe"
constexpr uint32_t FALL_COOLDOWN_MS = 30000;       // after a fall is cleared

// ---- Pulse sensor ----
constexpr uint32_t CONTACT_IR = 50000;             // below this the sensor isn't on skin
constexpr uint32_t READING_MAX_AGE_MS = 20000;     // don't send a reading older than this
constexpr int HR_MIN = 35, HR_MAX = 220;
constexpr int SPO2_MIN = 70;

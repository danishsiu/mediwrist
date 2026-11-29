# MediWrist wristband firmware

Runs on the ESP32-C3 Super Mini Plus. It reads the MAX30102 (heart rate, blood oxygen) and the
MPU6050 (falls), and writes to the same Firebase paths the app already reads, so the app works
with the band without any app change.

| Path under `patients/<uid>/` | What the band writes | When |
|---|---|---|
| `current_vitals` | `heartRate`, `spo2`, `lastUpdated` | every 10 s while the sensor is on skin |
| `current_vitals` | `deviceStatus: "Danger"`, `motionStatus: "Fall Detected"` | the moment a fall is confirmed |
| `vitals_history` | `heartRate`, `spo2`, `timestamp` | once a minute (the Trends tab) |
| `device_health` | `connected`, `signalStrength`, `lastSync` (+ `batteryPercent`) | every 15 s, and when the app's Refresh is pressed |

How the band fits the app's alerting:
- **A fall** is the `deviceStatus` change. The `notifyOnFallDetected` Cloud Function and the app's
  monitoring service react to it with the siren, the 15 s countdown and the call.
- **Clearing a fall:** the band never clears one itself. It waits until the caregiver presses
  "Mark as safe", and only then arms for the next fall.
- **Abnormal readings** are left to the server: `notifyOnAbnormalVitals` alerts on them.

## Files

| File | |
|---|---|
| `mediwrist_band/mediwrist_band.ino` | Main sketch: Wi-Fi, schedule, what gets sent |
| `mediwrist_band/sensors.cpp` | 100 Hz sensor task: MAX30102 + SpO2 algorithm, MPU6050, fall detector |
| `mediwrist_band/fall_detector.cpp` | Fall detection (impact, settle, still at a new angle) |
| `mediwrist_band/wifi_setup.cpp` | Remembered Wi-Fi networks and the setup page (Wi-Fi and account) |
| `mediwrist_band/account.cpp` | The account the band reports to, linked from the setup page and kept in flash |
| `mediwrist_band/firebase_rest.cpp` | Firebase Auth sign-in and Realtime Database over HTTPS |
| `mediwrist_band/config.h` | Pins, send intervals, sensor limits, Firebase project |
| `mediwrist_band/secrets.example.h` | Optional template for a fallback Wi-Fi and account (copy to `secrets.h`) |
| `mediwrist_band/root_ca.h` | Google's root certificates, so the HTTPS connection is checked |
| `test/test_fall_detector.cpp` | The fall detector on simulated motion; runs on a PC |

## Set up (Windows, Arduino IDE 2)

1. Install **Arduino IDE 2** from arduino.cc.
2. **Add the ESP32 board package:**
   - In File → Preferences → *Additional boards manager URLs*, paste
     `https://espressif.github.io/arduino-esp32/package_esp32_index.json`.
   - In Boards Manager, install **esp32 by Espressif Systems**, version 3.x.
3. **Libraries:** in Library Manager, install
   **SparkFun MAX3010x Pulse and Proximity Sensor Library** and **ArduinoJson** (7.x).
4. **Your secrets (optional):** both the Wi-Fi and the account can be set from the band's setup
   page after flashing (below), so one build works for every band and every account. To build one
   in, copy `secrets.example.h` in `hardware/firmware/mediwrist_band/` to `secrets.h` and fill in:
   - a Wi-Fi name and password (2.4 GHz only: the ESP32-C3 can't join 5 GHz);
   - the email and password of the MediWrist account the band reports to, the one the caregiver
     signs in to the app with. It's used only until an account is linked from the setup page.

   `secrets.h` is git-ignored.
5. **Open the sketch:** `mediwrist_band/mediwrist_band.ino`.
6. **Board settings, under Tools:**
   - Board: **ESP32C3 Dev Module**
   - USB CDC On Boot: **Enabled** (otherwise Serial Monitor stays blank)
   - Port: the band's COM port
7. **Upload.** If it won't connect, hold the BOOT button, tap RESET, let go of BOOT, then upload again.
8. **Watch it run:** open Serial Monitor at **115200**. You should see:
   ```
   MPU6050 ok (id 0x68)
   MAX30102 ok
   Connecting to Wi-Fi "…"
   Signed in, writing to patients/<uid>
   on skin  HR 74  SpO2 98%  | Wi-Fi Good  | cloud ok
   ```

Run `hardware/wiring_check/wiring_check.ino` first if a sensor isn't found.

## Changing the Wi-Fi (no reflashing)

The band remembers up to five Wi-Fi networks and joins the strongest one in range, so home and,
say, a presentation venue can both be saved. To add or change one:

1. **Open the band's setup network.** Either hold the board's **BOOT** button for 2 seconds while
   the band is running, or just take it somewhere it knows no Wi-Fi: after a minute of failing to
   join, it opens the setup network by itself. The board's blue light blinks while it's open.
   (Don't hold BOOT while plugging in or pressing RESET: that starts the chip's upload mode.)
2. **On your phone, join the Wi-Fi `MediWrist-XXXX`.** It's an open network, with no password
   (`SETUP_AP_PASSWORD` in `config.h`; put 8+ characters there to require one). The setup page
   usually pops up by itself; if not, open `http://192.168.4.1` in the browser. While it's open,
   anyone in range could join it too, so don't leave it open unattended.
3. **Tap your network, type its password, press Save.** The band closes the setup network and joins
   it. The light stops blinking. If it starts blinking again a minute or two later, the password was
   wrong: join `MediWrist-XXXX` again and re-enter it. The top of the page then says why the last
   try failed ("wrong password", "network not found", "signal too weak"…), and so does the serial log.

The page also lists the remembered networks, each with a Forget button. If nobody uses the setup
page for 5 minutes, the band closes it and goes back to trying its remembered networks (in case the
router was only down). The network in `secrets.h`, if any, is always tried last. Readings and falls
aren't sent while the band is offline or the setup page is open; a fall detected then is sent as
soon as it's back online.

## Linking the band to an account (no reflashing)

The band sends its readings, falls and battery to one MediWrist account: the caregiver's, the one
they sign in to the app with. To give a band to a new account, or set up a new band:

1. **Create the account in the app** if it doesn't exist yet (Create account, then verify the email).
   The band signs in with an email and password, so the account needs a password.
2. **Open the band's setup network.** Easiest: in the app signed in to the account the band
   reports to now, Device > Wristband Setup > **Open setup network**. The band hears it within
   20 seconds (it must be online), and the app then names its network. Or hold **BOOT** for 2
   seconds. A band with no account linked, or one that can't join any Wi-Fi for a minute, opens
   it by itself.
3. **Join `MediWrist-XXXX`** (no password) and scroll to **Account**. Type the account's
   email and password and press **Link This Account**.
4. The band restarts, signs in as that account and starts writing under its `patients/<uid>/`.
   Within a minute the new account's Vitals and Device tabs fill in. The serial log says
   `Signed in as …`.

The page shows which account the band reports to. **Unlink** (under Account) leaves the band
linked to nothing: it sends nothing until a new account is linked. The old account keeps its past
readings; its Vitals goes to "No recent readings" after 10 minutes, as for a band that's switched off.

If Firebase refuses the email or password (a typo, or the caregiver changed their password in the
app), the band opens its setup network by itself, the light blinks, and the top of the page says
why ("wrong email or password"). It doesn't keep retrying, which would lock the account out; it
closes the page after 5 idle minutes and tries once more.

The email and password are kept in the band's flash, like the Wi-Fi passwords. Unlink before
giving a band away. An account in `secrets.h` is used only until the setup page has linked or
unlinked one; after that the page decides, even after reflashing.

## Before you rely on it

- **Turn the demo switch off in the app.** Set `kSeededDemoData = false` in `lib/device_link.dart`,
  and flip its pin in `test/care_ux_test.dart`. While the switch is on, the app shows "All Clear"
  and "Connected to Device" even if the band stops sending.
- **Test a fall with a phone number you control.** A confirmed fall makes the app call the patient's
  phone after 15 s. To trigger one, drop the band about 1 m onto a cushion and leave it lying at a
  different angle for 3 seconds. Press "Mark as safe" in the app to clear it.
- **It writes over the demo data.** The band replaces the seeded readings of the account it's linked to.

## Tuning

- **Falls:** the impact threshold can be changed from the app without reflashing: Profile >
  Fall Detection, step it up or down, then press **Apply** (1.5-6 g, standard 2.5 g). The band
  reads `settings/fall_detection/impactG` on connecting and every 20 s, prints "Fall impact
  threshold now … g", and keeps a hard impact (no free fall needed) 1 g above it. The other
  thresholds are in `FallConfig` (`fall_detector.h`). The serial log prints "FALL DETECTED" when
  one triggers. Too many false alarms: raise the threshold. Real falls missed: lower it, or lower
  `minTiltDeg`. After a change to the code, run the PC test:
  ```
  cd hardware/firmware/test
  g++ -std=c++17 -I../mediwrist_band test_fall_detector.cpp ../mediwrist_band/fall_detector.cpp -o t && ./t
  ```
- **Readings:** `CONTACT_IR` sets when the sensor counts as on skin. The send intervals are in `config.h`.
  Every `current_vitals` write runs one Cloud Function, so don't drop below about 5 s.
- **Battery:** the level comes from the 2 × 100 kΩ divider on GPIO0 (`hardware/wiring.png`), with
  `HAS_BATTERY_DIVIDER = true`. It's an estimate from the voltage: it reads near 100% while charging and
  dips briefly while Wi-Fi transmits (16 readings are averaged). If you build without the divider, set it
  `false`, or GPIO0 floats and reports a made-up level.
- **Wi-Fi:** to change networks, see "Changing the Wi-Fi" above. If it never connects next to the router, set `WIFI_LOW_TX_POWER = true` in `config.h`.
  Some Super Mini boards only join at reduced power.

## What has and hasn't been checked

- **Compiles:** for the ESP32-C3 (Espressif core 3.3.12, arduino-cli 1.5.1, 2026-11-13, with the
  Wi-Fi setup page): 1.22 MB of flash (93%), 42 KB of RAM. Room is getting short for big additions.
- **The Wi-Fi setup page** compiles but hasn't yet been tried on the band with a phone.
- **Fall detector tests:** pass on simulated motion. It catches a fall with free fall, and a hard
  impact without one. It ignores walking, a clap, a slapped table, sitting down hard and a mild bump.
- **Not run on the band yet.** No real heart rate, oxygen, fall, Wi-Fi or Firebase traffic has been seen.
- **The readings aren't medical-grade.** The SpO2 and heart rate use Maxim's reference algorithm.
  Wrist readings are noisy, and readings taken while the arm moves are rejected rather than sent.
- **Battery life isn't measured.** With Wi-Fi always on, expect most of a day from 800 mAh, not several.
- **Linking an account from the setup page** (2026-11-29) compiles, with and without a `secrets.h`
  (1.24 MB, 94% of flash), and the band was flashed with it: it boots, takes its account from
  `secrets.h` as before, signs in and sends device health. Linking a new account from a phone
  hasn't been tried yet.
- **Database rules:** the band signs in as the account it writes to. If your rules allow that
  account to write under its own `patients/<uid>`, as the app does, the band's writes are allowed too.

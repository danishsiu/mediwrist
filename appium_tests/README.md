# MediWrist Appium tests

End-to-end tests for the MediWrist Android app: test cases TC01–TC14 from the FYP report (Table 4.10), plus a smoke test (TC00). The same tests run on your own emulator or phone, or on real devices on BrowserStack; one setting in `.env` switches between them.

Appium finds Flutter widgets through Android's accessibility tree (the UiAutomator2 driver), by the words on screen. The app needs no test-only code, and the normal release APK is what gets tested.

A wristband simulator (`firebase_sim.py`) writes readings to Firebase in the same shape the hardware will. Fall, heart-rate and oxygen scenarios can therefore be tested before the hardware is connected.

## Files

| File | What it is |
|---|---|
| `test_01_auth.py` | TC00 smoke, TC01 sign in, TC02 wrong password, TC03 weak password |
| `test_02_vitals.py` | TC04 normal readings, TC05 high heart rate, TC06 low blood oxygen |
| `test_03_fall.py` | TC07 countdown, TC08 Mark as safe, TC09 auto-call, TC10 alert with the app closed |
| `test_04_alerts.py` | TC11 Acknowledge all |
| `test_05_admin.py` | TC12 invalid thresholds, TC13 valid thresholds and audit log, TC14 no self-revoke |
| `conftest.py` | Starts the app locally or on BrowserStack; marks BrowserStack sessions passed/failed; screenshots failures to `reports/` |
| `firebase_sim.py` | The wristband simulator and the test-account set-up |
| `helpers.py` | Find, tap, type, sign in, switch tabs |
| `upload_to_browserstack.py` | Uploads the APK and saves its `bs://` id in `.env` |
| `run_browserstack.py` | Runs the suite on every phone in the device matrix |
| `results_table.py` | Turns the results into a CSV for the report |

## One-time set-up

Already done on the development PC: Appium 3, the UiAutomator2 driver and the Python packages.

On another PC:

```
npm install -g appium
appium driver install uiautomator2
pip install -r requirements.txt
```

Then:

1. `copy .env.example .env`, and fill it in. `.env` is git-ignored.
2. **Test accounts:** choose an email and password for `CAREGIVER_*` and `ADMIN_*`. Use dedicated test addresses, not the demo patient. The simulator creates both accounts, marks them verified, and makes the admin one an admin.
3. **Firebase key:** Firebase console → Project settings → Service accounts → *Generate new private key*. Save it here as `service-account.json`. It is git-ignored: never commit or share it, because it has full access to the database.

Without the key, only TC00, TC02 and TC03 run; the others are skipped with a message.

## Run on your emulator

```
set ANDROID_HOME=C:\Users\ACER\AppData\Local\Android\Sdk
appium                                   (leave this running in its own terminal)
flutter build apk --release              (in the project root, after any app change)
adb install -r ..\build\app\outputs\flutter-apk\app-release.apk
python -m pytest                         (in this folder)
python -m pytest -k tc07                 (one test)
```

Start the emulator from Android Studio's Device Manager, or with `emulator -avd Pixel_9a`.

## Run on BrowserStack

1. Sign up for **App Automate** and copy your username and access key (dashboard → *Access key*) into `.env`.
2. `python upload_to_browserstack.py`: uploads the APK and fills in `BROWSERSTACK_APP`. Repeat this after every new build.
3. `set TARGET=browserstack` (or change it in `.env`), then either:
   - `python -m pytest` for one device (`BS_DEVICE` and `BS_OS_VERSION` in `.env`), or
   - `python run_browserstack.py` for every device in the matrix.
4. Open https://app-automate.browserstack.com/dashboard: every test is a session with a video, device logs and pass/fail. Screenshots of it are the evidence for the report (Figure 4.12).

Free-trial minutes run out quickly. Develop and fix tests on the emulator, and use BrowserStack only for the final runs.

## Results for the report

```
python results_table.py
```

This writes `reports/results_table.csv`, with one row per test and device (Pass, Fail or Not run, the actual result and the duration). Paste it into Table 4.10.

## Notes

- **The database:** the tests write only to the test caregiver's record, plus the global alert thresholds for TC12–TC13. The thresholds are restored afterwards. Every run adds audit-log entries, which is expected.
- **TC09 (auto-call):** BrowserStack phones may have no SIM, so the test passes when the dialer opens or the auto-call is logged. It doesn't need the call to connect.
- **TC10 (app closed):** needs the Cloud Function deployed and push notifications working on the device.
- **Google sign-in is not tested,** because it needs its Firebase console set-up first.
- **When a test fails,** its screenshot is saved in `reports/`. If a label in the app changes, update the matching text in the test.

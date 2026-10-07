# MediWrist

MediWrist is a caregiver app for a fall-detecting wristband. The wristband is worn by an older or at-risk person (the **patient**). The app runs on the phone of the person looking after them (the **caregiver**). It shows the patient's heart rate, blood oxygen and fall status live. When the wristband detects a fall, the caregiver's phone sounds an emergency siren and starts a 15-second countdown. If nobody responds, it calls the patient automatically, even when the app is closed.

It is a Final Year Project (FYP): a Flutter Android app with a Firebase backend, plus an admin console for staff in the same app.

> **Status:** the wristband hardware isn't built yet. Every reading in the app today is seeded demo data in Firebase, used for the supervisor demo. `kSeededDemoData` in `lib/device_link.dart` keeps the demo showing "All Clear" and "Connected to Device"; set it to `false` once real hardware writes readings.

---

## Who it's for

| User | Who they are | What they need |
|---|---|---|
| **Family caregiver** | An adult child or spouse looking after an older parent or partner, often from another room or town | To know at a glance that the patient is OK, and to be told at once when they aren't |
| **Professional caregiver** | A nurse or care-home staff member | Fast, unambiguous alerts and a record of what happened |
| **Admin staff** | Staff running the service | Manage patients, devices, alert thresholds, admin access and the audit log |

**Accounts belong to caregivers, not patients.** A caregiver registers, enters the patient's details (name, age, phone number and a second contact) in Profile, and from then on watches that one patient. The patient never signs in. Each caregiver account is linked to exactly one patient, and the wristband's readings are stored under that account.

Caregivers are of mixed ages, and some are older adults themselves, so the app is built to work at large system font sizes and on small phones.

---

## How it works

```
 Wristband ──► Firebase Realtime Database ──► Caregiver app (Flutter, Android)
                  patients/{uid}/...            live vitals, alerts, fall countdown
                        │                       monitoring service (runs with the app closed)
                        │
                        ├──► Cloud Functions (asia-southeast1)
                        │      notifyOnFallDetected     fall push, wakes the app
                        │      notifyOnAbnormalVitals   out-of-range reading push
                        │
                        └──► Admin console (same app, admin role only)
                               patients, devices, thresholds, audit log
```

**What is stored for each patient** (`patients/{uid}`, where `uid` is the caregiver's account):

- `current_vitals`: heart rate, SpO2, motion status, device status (`Safe` / `Danger`), last-updated time
- `vitals_history`: readings over time, for Trends
- `alerts`: out-of-range and fall alerts, each one can be acknowledged
- `device_health`: battery, signal, connected flag, last sync
- `profile`, `profile_photo`, `settings`: patient details and phone numbers, photo, theme and privacy choices
- `fcm_token`: where the server sends push notifications

The safe ranges for heart rate and SpO2 are set centrally by admin staff in `system_config/alert_thresholds` (50–120 bpm and 92% by default). Caregivers don't set them.

---

## Alerts

### A fall

1. The wristband sets `deviceStatus` to `Danger`.
2. The caregiver's phone shows **Fall Detected** with an emergency **siren** (an 8-second two-tone alarm, played at alarm volume) and a long **8-second buzz**. The notification shows a live countdown and two buttons: **Call patient** and **Mark as safe**.
3. If the app is open, a countdown screen shows the same thing: Detected → Countdown → Calling.
4. After **15 seconds** with no response, the patient's phone ("Patient Phone" in Profile) is **called automatically from the caregiver's phone**. **Call patient** calls straight away; **Mark as safe** cancels the call and clears the fall.

The "Emergency Contact" (second contact) is stored and shown in Profile, but it isn't called.

### An out-of-range reading

When heart rate goes outside the safe range, or blood oxygen drops below its minimum, the app sends one ordinary notification with the normal buzz ("Heart Rate High", "Heart Rate Low", "Blood Oxygen Low"), writes a warning to Alerts, and turns the Vitals status amber. It notifies again only after the reading has come back into range and gone out again.

### How alerts reach a closed app

- **The monitoring service** is an Android foreground service that runs while the caregiver is signed in. It watches the readings itself, shows the notifications, runs the countdown and places the call. Calls go through Android's telephony service (`packages/mediwrist_caller`), so no app screen is needed.
- **The Cloud Functions** send a push for every fall and out-of-range reading. If Android has stopped the app, the push wakes it and restarts the monitoring service, which then takes over the countdown and the call.
- **Limits:**
  - A **force-stopped** app (Settings → Force stop) gets no notifications at all; that's Android's rule.
  - iPhones can't place a call by themselves.
  - Android 15+ limits this kind of background service to about 6 hours a day; after that, the next push starts it again.
- **Permissions:** the app asks for notification and phone permission when it opens, so it can call later without being opened.

---

## The caregiver app

### Before the app

- **Sign in:** the MediWrist logo and name, then one panel with the email and password fields (labels above), Forgot password and Sign in. Below it come "or", **Sign in with Google**, and "New here? Create an account". Passwords need 8+ characters with a letter and a number. Google sign-in only works for accounts that already exist. New accounts verify their email first.
- **Opening:** the logo writes itself in from left to right and lifts away to reveal the app. Android's own launch screen is a plain Teal screen, so the two run together as one.

### The five tabs

A bottom navigation bar with labels always visible: **Vitals · Trends · Alerts · Device · Profile**.

| Tab | What it shows |
|---|---|
| **Vitals** | A status panel ("All Clear", "Heart Rate High", "Fall Detected"…) with the connection and when it last updated, then heart rate and blood oxygen on their safe ranges (tap one to open its trend), and motion. During a fall, the panel becomes a red **Call patient** key with **Mark as safe** beneath it |
| **Trends** | A heart-rate or blood-oxygen chart (Latest, 24 Hours or 7 Days) with the safe range shaded, plus the latest, lowest and highest values |
| **Alerts** | A live fall panel while a fall is on, then **Needs Attention** (Acknowledge, or Acknowledge all) and **Acknowledged** (with Clear). With nothing open, it says "No Open Alerts" |
| **Device** | Battery as a ring gauge with when it last synced, signal, and Refresh (pull to refresh works too) |
| **Profile** | The patient's photo, name and age, patient phone, Emergency Contact, appearance (colour theme, light or dark), privacy, change password, log out and delete account |

---

## Design

The full design system is in [`DESIGN.md`](DESIGN.md), and the product brief is in [`PRODUCT.md`](PRODUCT.md).

- **Logo:** the owner's artwork (a wristband band with a heartbeat), `assets/images/mediwrist_logo.png`, always shown on its own with no tile. The app icons on every platform use it on its `#014052` ground, and notifications use its silhouette.
- **The Base Station:** the phone is drawn as the wristband's home unit. Readings sit in panels set into the page, and everything you can press is a raised key that sinks when pressed. There are no floating cards, drop shadows or glass effects.
- **Colour:** **Teal is the main colour**; Graphite, Indigo and Rose are also available. Panels lean toward the chosen colour, and in dark mode they are deep tinted panes rather than black. Green, amber and red always mean in range, out of range and a fall, in every theme.
- **Type:** Rubik for titles, key labels and figures; Public Sans for everything written. Both are bundled, so nothing is fetched at runtime. Headers are in Title Case.
- **Accessibility:**
  - Every colour pair clears WCAG AA, and every tap target is at least 48dp.
  - Every screen is tested at 320–412dp widths with text up to 2×.
  - All motion honours Android's "Remove animations".

The **admin console** (`lib/Admin section/`) has its own look, the older Call Light design in its own blue (#004F94), with a light/dark switch. Admin and caregiver theme code must never import each other.

---

## Tech stack

- **App:** Flutter (Dart `^3.12.2`), Material 3, Android first
- **Backend:** Firebase Auth, Realtime Database (`asia-southeast1`), Cloud Messaging, Cloud Functions (Node 24)
- **Packages:**
  - `fl_chart` for the charts
  - `flutter_background_service` for the monitoring service
  - `flutter_local_notifications` and `firebase_messaging` for alerts
  - `permission_handler` and `image_picker` for permissions and the profile photo
  - `shared_preferences` for the admin console's light/dark choice
  - `mediwrist_caller` (local, `packages/`) for background calls
- **Firebase project:** `mediwrist-f35e9`

## Project layout

```
lib/
  main.dart                 app entry, auth gate, admin/caregiver role gate
  auth_screen.dart          sign in / create account
  home_screen.dart          caregiver shell: streams, alerts, fall flow, the five tabs
  background_service.dart   monitoring service: watches readings, fall countdown, auto-call
  notification_service.dart notifications (fall siren and countdown, reading alerts), push handling
  caregiver/                pure caregiver views (vitals, trends, alerts, device, profile, countdown)
  theme/                    the Base Station design system; import theme/mediwrist_theme.dart
  care_brand.dart           sign-in welcome and launch sequence
  mediwrist_logo.dart       the logo widget
  Admin section/            admin console
packages/mediwrist_caller/  local plugin: places calls through Android's TelecomManager
functions/index.js          Cloud Functions: fall and out-of-range pushes
android/app/src/main/res/   app icons, notification icon, the fall siren (raw/fall_alarm.ogg)
assets/                     the logo and bundled fonts
test/                       contrast, status, layout, errors, feedback, brand and sign-in tests
appium_tests/               end-to-end tests (emulator or BrowserStack); see its README
video/                      Remotion promo video (separate Node project)
```

## Running it

```
flutter pub get
flutter run                 # on an Android device or emulator
flutter analyze
flutter test
```

Cloud Functions:

```
cd functions
npm install
npm run serve               # local emulator
npm run deploy              # deploy to Firebase
```

**Tests:**

- `test/theme_contrast_test.dart` checks WCAG AA for every colour against the surface it sits on, in all four themes, light and dark.
- `test/caregiver_layout_test.dart` lays out every caregiver screen on 320, 360 and 412dp phones at 1.0×, 1.3× and 2.0× text in both modes, and fails on any overflow.
- `test/admin_layout_test.dart` does the same for the admin console.
- `test/widget_test.dart` is the stale Flutter starter test and is known to fail.

To see every screen as an image: `flutter test test/_render` (writes PNGs to `.impeccable/review/render/`).

---

For AI coding agents working in this repo, see [`AGENTS.md`](AGENTS.md).

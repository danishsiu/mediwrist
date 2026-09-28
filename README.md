# MediWrist

MediWrist is a caregiver app for a fall-detecting wristband. The wristband is worn by an older or at-risk person (the **patient**). The app runs on the phone of the person looking after them (the **caregiver**). It shows the patient's heart rate, blood oxygen and fall status live. If the wristband detects a fall, the app starts a 30-second countdown and then calls the patient automatically unless the caregiver responds first.

It is a Final Year Project (FYP): a Flutter Android app with a Firebase backend, plus a separate admin console for staff.

> **Status:** the wristband hardware isn't built yet. Every reading in the app today is seeded demo data in Firebase, used for the supervisor demo.

---

## Who it's for

| User | Who they are | What they need |
|---|---|---|
| **Family caregiver** | An adult child or spouse watching an older parent or partner, often from another room or town | To know within a glance that the patient is OK, and to stop worrying when they are |
| **Professional caregiver** | A nurse or care-home staff member | Fast, unambiguous alerts and a record of what happened |
| **Admin staff** | Staff running the service | Manage patients, devices, alert thresholds, admin access and the audit log |

Caregivers are of mixed ages, and some are older adults themselves. The app has to work at large system font sizes and on small phones.

Each caregiver account is linked to **exactly one patient**. The caregiver app never shows a list of patients, only the one person it is watching.

---

## How it works

```
 Wristband ──► Firebase Realtime Database ──► Caregiver app (Flutter, Android)
                  patients/{uid}/...            live vitals, alerts, fall countdown
                        │
                        ├──► Cloud Function notifyOnFallDetected
                        │      push notification even when the app is closed
                        │
                        └──► Admin console (same app, admin role only)
                               patients, devices, thresholds, audit log
```

**What is stored for each patient** (`patients/{uid}`):

- `current_vitals`: heart rate, SpO2, motion status, device status (`Safe` / `Danger`), last-updated time
- `vitals_history`: the last 50 readings
- `alerts`: the last 20, typed critical / warning / info, each one can be acknowledged
- `device_health`: battery, signal, connected flag, last sync
- `settings`, `profile`: theme, privacy toggles, patient details and phone numbers

The safe ranges for heart rate and SpO2 are set centrally by admin staff in `system_config/alert_thresholds`. Caregivers don't set them.

**Fall alerts go out by two independent paths**, so a fall is still reported if the app is closed:

1. An on-phone background service watches `deviceStatus` and raises the countdown and a local notification.
2. A server-side Cloud Function (`functions/index.js`) sends a push notification through FCM.

---

## The caregiver app, screen by screen

This is the "user side", and it's what a UI revision touches.

### Before the app
- **Sign in / Create account:** email and password, with a password rule (8+ characters, a letter and a number), then an email-verification gate. "Sign in with Google" works for accounts that already exist, never for new sign-ups.
- **Sign-in wall:** a heartbeat trace runs through the logo and an oxygen pulse wave runs below the form. Each draws in once, then holds still.
- **Launch sequence:** the logo (a wristband ring with an EKG pulse) draws itself while the app checks the account's role, then lifts away to reveal the app.

### The five tabs
A docked bottom navigation bar with labels always visible: **Vitals · Trends · Alerts · Device · Profile**.

| Tab | Top-bar title | What it shows |
|---|---|---|
| **Vitals** | Live vitals | A status summary ("All clear" / "Heart rate high" / "Fall detected" / "No readings yet") with the connection and when it was last updated, then a tile each for heart rate and blood oxygen on its safe range (tap one to open its trend), and motion |
| **Trends** | Trends | A heart-rate or blood-oxygen chart of the last 50 readings, with the safe range shaded behind it, plus the latest, lowest and highest values |
| **Alerts** | Alerts | A live fall card while a fall is active, then **Needs attention** (with Acknowledge) and **Acknowledged** (with Clear) |
| **Device** | Device | Battery as a ring gauge with when it last synced, signal, and a Refresh status button |
| **Profile** | Profile | Patient details, including the phone number called after a fall and a second contact; appearance (color theme and light/dark); privacy toggles; change password; log out; delete account |

### When something goes wrong
- **Fall:** a countdown dialog that can't be dismissed. It shows three steps (Detected → Countdown → Calling) and a 30-second ring. **Mark as safe** cancels it. **Call now**, or the countdown running out, calls the patient: directly on Android when the phone permission is granted, otherwise through the dialer.
- **Out-of-range reading:** writes a warning alert and turns the Vitals status amber.
- **Notifications:** arrive with a call action, even when the app is closed.

---

## Design direction: the Base Station

The full system is in [`DESIGN.md`](DESIGN.md) and the product brief is in [`PRODUCT.md`](PRODUCT.md). This section is the short version, so a UI revision starts from what already exists instead of from a generic health-app template.

**The idea:** the phone is the wristband's home base station, the kind of care-alarm unit families install for an older parent. Everything on screen is moulded into that unit: raised keys you press, recessed windows you read, and one red key you can't miss.

**Product principles**, in priority order:

1. **Status before detail.** Within a glance the caregiver knows whether the patient is OK.
2. **An emergency is unmissable and one step from action.** A fall shows on every screen, and calling the patient is always one tap away.
3. **Calm when all is well.** Normal readings should feel settled, never busy or alarming.
4. **Readable for every caregiver:** large font sizes, 320dp phones, 48dp touch targets, WCAG AA contrast.
5. **The app only claims what the data shows.** No implied medical-grade accuracy, certification or clinical outcomes, because none exist.

**How it looks today:**

- **Raised means press, recessed means read.** Readings sit in windows sunk into the body; every button is a raised key with its lip showing, and it sinks when pressed. The current tab, segment and theme are latched down into a well. No cards float on the page, and there are no shadows, gradients, glass or glow.
- **The status ring:** Vitals opens on the MediWrist mark's own ring, lit green, amber or red, and its shape says the state too: whole when all is clear, notched when a reading is out of range, broken for a fall, a ring of dots with a flat line while waiting. During a fall the ring becomes the round red **Call patient** key, with **Mark as safe** right under it.
- **Colour:** the default Graphite is an untinted porcelain unit (charcoal at night) with graphite keys and steel legends. Indigo, Teal and Rose tint the body in their own hue. Green, amber and red mean in range, out of range and a fall, and are the same in every theme.
- **Type:** Rubik for everything moulded into the unit (titles, key legends, every figure), Public Sans for everything written. Readings are 56sp with tabular figures, and times never show seconds.
- **Charts:** fl_chart in ink on a recessed window, with the safe range as a groove between engraved dashed limits, amber beads on out-of-range readings, and an inverted tooltip.
- **Motion:** keys sink when pressed, tabs slide along one axis, the ring redraws its mark once on a change, and only the digits that change roll (a reading never counts through values that weren't measured). All of it honours Android's "Remove animations".

**AI-slop tells this app has already removed, and that shouldn't come back:**

- Electric-violet branding with gradients, and any stock Material purple or blue as the accent.
- Glassmorphism, frosted cards, ambient glow blobs, coloured button shadows.
- Plain white cards stacked on a tinted page, and pastel metric tiles.
- A full-strength colour block across the top half of every screen.
- Nav bars that hide labels behind icons, and tabs repeating their own title under the top bar.
- Loading spinners. The app shows a breathing outline of the content that's coming instead.
- Raw exception text in snackbars; em-dashes in UI text; uppercase micro-labels.
- Mixed icon styles: legend glyphs share one outlined stroke.

### Out of bounds for a UI revision

- **The admin console** (`lib/Admin section/`, with its own Call Light theme in `call_light/`) keeps its own look and must not be restyled as part of caregiver work.
- **Functionality stays as it is.** A UI pass changes looks and wording only.
- **Some strings are secretly functional.** The stored alert text is parsed by `AlertSummary`, and "Connected to Device" is kept word for word at the owner's request. Check where a string is used before rewording it.
- **Caregiver views stay pure.** `lib/caregiver/*` takes data and callbacks only, with no Firebase calls, so the layout tests can render every state.

---

## Tech stack

- **App:** Flutter (Dart `^3.12.2`), Material 3, Android only
- **Backend:** Firebase Auth, Realtime Database (`asia-southeast1`), Cloud Messaging, Cloud Functions (Node 24)
- **Packages:** `fl_chart`, `flutter_background_service`, `flutter_local_notifications`, `flutter_phone_direct_caller`, `permission_handler`
- **Firebase project:** `mediwrist-f35e9`

## Project layout

```
lib/
  main.dart                 app entry, auth gate, admin/caregiver role gate
  auth_screen.dart          sign in / create account
  home_screen.dart          caregiver shell: streams, alerts, fall flow, the five tabs
  caregiver/                pure caregiver views (monitor, trends, alerts, device, profile, countdown)
  theme/                    the Base Station design system: colour tokens, type, spacing, radii,
                            moulding, the Material theme, and components (keys, windows, status
                            ring, reading windows, top and nav bars); import theme/mediwrist_theme.dart
  care_brand.dart           sign-in wall and launch sequence
  Admin section/            admin console (frozen look)
functions/index.js          server-side fall alert (Cloud Function)
test/                       contrast, status, layout matrix, errors, feedback, brand, sign-in tests
assets/fonts/               bundled Rubik and Public Sans (Google Fonts, OFL)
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

**Tests that guard the UI:**

- `test/theme_contrast_test.dart` checks WCAG AA for every colour against the surface it sits on, in all four themes, light and dark, and pins the moulding: windows sit below the body, keys above it.
- `test/care_status_test.dart` checks that every status state keeps its own ring mark, colour and weight, that a figure never shows an unmeasured value, and that every key is a full 48dp target.
- `test/caregiver_layout_test.dart` lays out every caregiver screen on 320, 360 and 412dp phones, at 1.0×, 1.3× and 2.0× text, in both modes, and fails on any overflow.

Run both after any visual change. `test/widget_test.dart` is the stale Flutter starter test and is known to fail.

---

For AI coding agents working in this repo, see [`AGENTS.md`](AGENTS.md).

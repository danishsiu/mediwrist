# AGENTS.md

This file is the shared briefing for any AI coding agent working in this repo — Claude Code, Codex, Cursor, Copilot, or a human picking up cold. Keep it accurate as the source of truth; provider-specific files (e.g. `CLAUDE.md`) should import or defer to this one rather than duplicating it, so switching agents doesn't mean re-explaining the project.

## Project scope & goals

**MediWrist** is a Flutter mobile app (patient side) + Firebase backend for remote health monitoring, built as a Final Year Project (FYP). It pairs with a wearable device that streams vitals to Firebase Realtime Database.

Core goals:
- **Patient app**: display live vitals (heart rate, SpO2, fall/device status), manage profile, receive push notifications.
- **Fall detection**: the wearable reports `deviceStatus` into RTDB; both the app (foreground/background service) and a Cloud Function (server-side, works even if the app is fully closed) watch for a transition into `"Danger"` and alert.
- **Emergency response**: on a fall/danger alert, notify caregivers/admins and support direct calling of the patient (`flutter_phone_direct_caller`).
- **Admin dashboard**: a separate role-gated view (`/admins/{uid}` in RTDB) for staff to manage patients, device fleet, per-patient alert thresholds, admin access grants, and a system audit log.
- **Audit trail**: significant admin/system actions (threshold changes, admin grants, alerts) are written to `audit_log` in RTDB, including entries written server-side via the Admin SDK. The log is kept for a rolling week: `purgeOldAuditLogs` (`functions/index.js`, daily 03:00 Asia/Kuala_Lumpur) deletes older entries, and `AuditService.auditStream` hides them meanwhile.

Target users: patients (likely elderly/at-risk) wearing a monitoring device, and admin/caregiver staff overseeing them.

## Tech stack

- **Client**: Flutter (Dart SDK `^3.12.2`), Material 3. Caregiver side: the Base Station design system in `lib/theme/`, with bundled Rubik and Public Sans. Admin console: the older Call Light system in `lib/Admin section/call_light/`, now in the caregiver Teal and the same Rubik + Public Sans. No font is fetched at runtime.
- **Backend**: Firebase — Auth, Realtime Database, Cloud Messaging (FCM), Cloud Functions (Node 24, `firebase-functions` v7 / `firebase-admin` v13).
- **Charts**: `fl_chart` for vitals visualization.
- **Local storage**: `shared_preferences`, only for the admin console's light/dark choice on this device.
- **Background work**: `flutter_background_service` (+ Android variant) for in-app background monitoring; `notification_service.dart` + `flutter_local_notifications` for local/FCM notifications with action buttons (e.g. call patient).
- Firebase project: `mediwrist-f35e9`, RTDB instance `mediwrist-f35e9-default-rtdb` (region: `asia-southeast1`).

## Repository layout

```
lib/
  main.dart                  # App entry, Firebase init, auth-state routing, admin/patient role gate
  auth_screen.dart           # Login/signup
  home_screen.dart           # Patient home (largest screen, 1400+ lines)
  profile_screen.dart / profile_service.dart
  vitals_service.dart        # Reads live vitals from RTDB
  notification_service.dart  # FCM + local notifications (CareAlerts: fall with countdown, reading alerts), the notification-button and FCM background handlers
  background_service.dart    # The monitoring service (_CareWatch): watches the readings, runs the fall countdown, auto-calls the patient
  admin_service.dart         # Shared data access for admin screens
  audit_service.dart         # Writes/reads audit_log
  theme/                     # The Base Station design system; screens import theme/mediwrist_theme.dart
    palette.dart             # AppPalette/AppPalettes: 4 colourways x light/dark, status colours, LedState
    tokens.dart              # Mw: spacing, radii, sizes, motion, reduceMotion()
    typography.dart          # MwType (Rubik + Public Sans, figure/unit) and mwTextTheme()
    molding.dart             # MwKeyShape (raised key), MwWellShape/MwWellInputBorder (recess), engrave()
    theme_data.dart          # buildMediWristTheme(), MwKeys (key styles), mwOverlayStyle()
    components/              # window, status (ring, panel, Call key), reading_window, figure (digit roll),
                             # indicators (LED, range groove, engraved rule), navigation, controls, feedback
  theme_controller.dart      # Selected colourway + brightness mode, AppThemeScope
  care_format.dart           # careEventTime/careUpdatedTime: times as a caregiver says them
  device_link.dart           # kSeededDemoData switch; readingIsStale() and deviceLink(): when a reading stops counting, what the Vitals link line says
  care_errors.dart           # careErrorMessage(): failures as plain-language, actionable sentences
  care_brand.dart            # Brand moments: SignInWelcome (logo, name, one line) and CareLaunchSequence
  password_rule.dart         # passwordProblem(): the one password rule for sign-up and change password
  sign_in_policy.dart        # Who "Sign in with Google" lets in (registered accounts only)
  google_logo.dart           # Google's official "G", drawn from its path data
  caregiver/                 # Pure caregiver views (data in, callbacks out; no Firebase)
    monitor_view.dart, trends_view.dart, alerts_view.dart, device_view.dart,
    profile_body.dart, fall_countdown_dialog.dart
  mediwrist_logo.dart        # MediWristLogo (the owner's logo artwork, assets/images/mediwrist_logo.png), the status ring's geometry, and addHeartbeat() (the one heartbeat shape)
  Admin section/
    admin_dashboard.dart     # Wires AdminShell to the four screens
    admin_kit.dart           # AdminShell (band top bar; sidebar >=840dp, docked nav below), AdminPageTitle, light/dark toggle, confirm dialogs
    call_light/              # Admin-only copy of the pre-Base Station theme: theme_palette, care_theme (Care, buildCareTheme), care_widgets (Plate, Lamp…)
    admin_theme.dart         # AdminPalettes (#004F94, light + dark), AdminPaletteScope, AdminAppearanceStore, AdminAppearanceReveal
    device_fleet.dart        # Device management
    system_overview.dart     # Dashboard summary
    system_audit.dart        # Alert thresholds + audit log view
    users_links.dart         # Patient/admin account management, admin grant/revoke
functions/
  index.js                   # Cloud Functions (server-side fall detection watcher)
test/
  theme_contrast_test.dart   # WCAG AA for every token pair, 4 colourways x light/dark; windows recessed, keys raised; body tinted only
  care_ux_test.dart          # Demo switch, stale readings, link line, Acknowledge all, trend thinning, Device refresh, Profile header, latch lamp
  care_status_test.dart      # Ring marks and colours per state; Call key in a fall; figures never show unmeasured values; keys sink; 48dp targets
  caregiver_layout_test.dart # Every caregiver screen/state x 3 phone widths x 3 text sizes x light/dark; reading windows open their trend
  care_errors_test.dart      # careErrorMessage: plain-language errors, raw exception text never shown
  care_feedback_test.dart    # Log-out confirmation; loading outline (no spinner, honors Remove animations)
  care_brand_test.dart       # Launch sequence hand-over rules; sign-in traces settle
  password_rule_test.dart    # Shared password rule (8+ chars, a letter, a number)
  google_sign_in_test.dart   # Google sign-in rules, button placement, turned-away notice, logo geometry
  admin_layout_test.dart     # Every admin screen/state x phones + desktop x 3 text sizes x light/dark; shell nav, log out, light/dark toggle and its dial turn, title motion
  admin_contrast_test.dart   # WCAG AA for the admin blue, light and dark; admin lamps match the Call Light lamps
  admin_theme_test.dart      # Admin blue; saved light/dark choice (opens light until dark is chosen); the appearance reveal
  widget_test.dart           # Stale Flutter starter test (fails; predates the app)
video/                       # Remotion promo video (60s, 1080p; app screens replicated in video/src/components/App.tsx); see video/README.md. Separate Node project, not part of the Flutter build
hardware/                    # Wristband build plan: wiring plan (wiring.png), two OpenSCAD cases, printable STLs in hardware/stl/ (MediWrist_Case1_DonutBoard_*, MediWrist_Case2_NoBoard_*), wiring_check.ino; see hardware/README.md
  firmware/mediwrist_band/   # Wristband firmware (Arduino, ESP32-C3): readings, falls, device health to RTDB; secrets.h is git-ignored. See hardware/firmware/README.md
appium_tests/                # End-to-end Appium tests (TC00–TC14) for the emulator or BrowserStack; firebase_sim.py simulates the wristband. See its README; .env and the service account key are git-ignored
assets/fonts/                # Bundled Rubik and Public Sans (Google Fonts, OFL)
PRODUCT.md / DESIGN.md       # Product record and design system (Impeccable); .impeccable/ holds its briefs
android/ ios/ linux/ macos/ web/ windows/   # Flutter platform scaffolding
```

Note the space in `Admin section/` — quote the path in shell commands.

## Setup & common commands

```
flutter pub get                 # install Dart deps
flutter run                     # run on connected device/emulator
flutter test                    # run test/
flutter analyze                 # lint (see analysis_options.yaml, flutter_lints)
flutter build <platform>        # e.g. apk, windows, web

cd functions
npm install
npm run serve                   # local emulator for functions
npm run deploy                  # firebase deploy --only functions
npm run logs
```

Firebase config lives in `firebase.json` / `.firebaserc` (project `mediwrist-f35e9`); `lib/firebase_options.dart` is generated (FlutterFire CLI) — regenerate with `flutterfire configure` rather than hand-editing if platform keys change.

## Conventions & things to know

- **Role gating**: admin vs. patient is decided once per sign-in in `_RoleGate` (`main.dart`) by checking `/admins/{uid}` in RTDB — don't duplicate this check elsewhere; extend it there if routing logic changes.
- **Use-case references**: some validation/business logic is annotated with `UC n.0` comments (e.g. `system_audit.dart`, `users_links.dart`) tying code to a formal use-case spec (FYP documentation) — preserve these comments when editing that logic, and add them for new use-case-driven validation.
- **Alerts work with the app closed** (rebuilt 2026-10-07 at the owner's request). Keep both sides in step when changing alert behaviour:
  - **The monitoring service** (`background_service.dart`, Android foreground service, started while the caregiver is signed in) watches `patients/{uid}/current_vitals` and the thresholds itself. On a fall it shows the fall notification (`CareAlerts.showFall`: channel `fall_alerts_v3`, the emergency siren `res/raw/fall_alarm.ogg`, 15 s so it lasts the whole countdown, at alarm volume plus an ~8 s vibration pattern; falls only, a live countdown, "Call patient" / "Mark as safe") and after `kFallCountdown` (**15 s**, in `notification_service.dart`) calls the patient through `mediwrist_caller`. A reading crossing out of range gives one ordinary notification (channel `vital_alerts`, normal buzz). A fall first seen more than 10 minutes after it happened isn't counted down.
  - **Keeping the siren going** (2026-10-07, checked on the emulator): Android plays one notification sound at a time (any newer alert's sound replaces it), and stops a sound early only when its notification is removed. So:
    - When the call goes out, `showFallCalled` takes the alert down and posts the "Calling" note silently. An update would start the siren over the call.
    - When a server push lands while the service's alert is up, it takes the siren over. The handler hands it to the service (`invoke('serverPush')`), and `_CareWatch.onServerPush` sounds the alert again 2 s later (Android mutes an app's alerts less than a second apart), then clears the push. Clearing it at once cut the siren to about 2 s.
    - Reading alerts arrive silently while the siren sounds.
    - Without the service, the open app takes its alert down when the fall clears or when it calls (`_stopFallSiren`).
    - If `kFallCountdown` changes, remake the siren to the new length (recipe in CLAUDE.md, 2026-10-07 (2)).
  - **One owner of the countdown:** on Android the service places the call. The open app's countdown dialog only mirrors it (its keys go to the service via `invoke('fallCallNow')`) and closes itself when the fall is cleared anywhere (`FallCountdownDialog.active`). Elsewhere (no service), the app does it all, as before.
  - **Calling** goes through `packages/mediwrist_caller`, a local plugin over Android's `TelecomManager.placeCall`. It needs no Activity on screen, unlike `ACTION_CALL`, which Android 10+ blocks from the background. `CALL_PHONE` is asked for when HomeScreen opens. iOS can never place a call by itself.
  - **The notification buttons** need `ActionBroadcastReceiver` declared in `AndroidManifest.xml`. It was missing until 2026-10-07, so the buttons had never worked.
  - **Server side:** `notifyOnFallDetected` and `notifyOnAbnormalVitals` (`functions/index.js`) send pushes on the same channels, tagged `mediwrist_fall_push` / `mediwrist_{kind}_push`, with `data.type`. `firebaseMessagingBackgroundHandler` starts the service if Android stopped it (a high-priority push may start it), or hands the push to the service to clear if it already shows its own (see the siren above). A **force-stopped** app gets no pushes at all (Android's rule).
- **The caregiver side is the "Base Station"** (see `DESIGN.md` and `PRODUCT.md`): the phone drawn as the wristband's home unit, a moulded care appliance. It replaced the calm clinical monitor on 2026-09-24, when the owner asked for a complete redesign that someone could recognise as MediWrist from a screenshot. Its rules, which the code relies on:
  - **Raised means press, recessed means read.** Readings, lists and panels sit in recessed windows (`MwWindow`: a `MwWellShape` with a shaded top edge and a catch-light below). Everything pressable is a raised key (`MwKeyShape`: a face with its darker lip showing). The current tab, segment and theme are latched: a well in `accentWash`. A latched segment also carries a short lit bar (the lamp) under its legend, since a sunk key alone reads dimmer than the raised ones beside it; lists with a tick (colour theme) use the tick instead. Nothing floats: no cards on the page, no drop shadows, no gradients, glass or glow.
  - **The body carries the colourway.** The page (`body`) is the unit's moulded face, tinted with the chosen colourway. Text and its lines are one neutral ramp shared by all four colourways. Windows lean toward their colourway (35% toward `accentWash` by day, 60% by night, where a window is a deep lit pane a step above the body rather than a near-black recess), and so do keys by night (45%); see `AppPalettes._build`. A test fails if a window, key or text tone picks up a tint, if the body loses its tint, or if a window stops sitting below the body (or a key above it).
  - **Teal is the default and the main colour** (owner's choice, 2026-10-06, after a one-day logo-blue "MediWrist" colourway was tried and dropped). Words printed straight on the body use the `body…` tones (`bodyInk`, `bodyAccent`, `bodyEdge`, `bodyShade`/`bodyGlint`…) and text keys and forms on the body sit in `MwOnBody`; today every colourway's body tones equal its window tones, but keep using them on the body so a colourway with a dark body under light windows can be added by supplying only those tones.
  - **Keys:** `MwKeys` holds every key style (`primary`, `face`, `danger`, `safe`, `latch`, `outlinedDanger`), and `buildMediWristTheme()` gives Material's own buttons the same moulding. A key stands 2dp off the body (`Mw.lip`) and its face sinks 1.5dp onto the lip when pressed, without its box changing size; windows read 2.5dp deep (`Mw.recess`). Kept shallow on purpose (2026-09-25, the owner's "subtler" option) so the moulding is a quiet texture, not depth. Text keys are legends printed on the body in `accent`.
  - **Status:** one cause per colour: green = in range, amber = out of range, red = fall (`LedState`, `palette.ledColor/ledInk`). Status colours are identical in every colourway, and a test enforces this. Status is always said by shape and words as well as colour:
    - `MwStatusPanel` on Vitals and the Alerts live-fall panel: the `MwStatusRing` (the brand mark's ring lit in the status colour, with its pulse inside) above a 28sp headline and a supporting line. The ring's shape carries the state: whole (clear), notched (check), broken (fall), a ring of dots with a flat line (waiting). On Vitals the footer holds the link line and "Updated 9:36 AM" under an engraved rule. The link line comes from `deviceLink()` (`device_link.dart`): "Connected to Device" (exact wording kept), "Wristband not connected" or "Waiting for the wristband". A reading older than `readingFreshFor` (10 min) puts the panel in the waiting ring with "No recent readings" and marks each reading "Not current"; a fall still wins.
    - During a fall the ring's place is taken by the round red `MwCallKey`, with "Mark as safe" (`MwEmergencyKeys`, `showCall: false`) beneath: the problem and the response are one object.
    - severity glyph wells on open alert rows, and status words in their status ink under each reading. Indicator lights (`MwLed`) are rationed to places nothing else shows the state: the Vitals connection line and the Device signal line. Reading tiles, Motion and Battery have none, because the groove bead or ring already shows it.
  - **Layout:** each tab has a structure that fits it.
    - **Vitals:** the status panel, then heart rate and blood oxygen as two `MwReadingWindow`s (side by side while width ÷ text scale ≥ 300), then motion. Each reading window opens Trends on that reading (`MonitorView.onOpenTrend`) and shows its round Trend key only when it can.
    - **Trends:** `MwSegmented` metric keys, then one window: its header, the span as text tabs (Latest / 24 Hours / 7 Days, the current one in ink with the latch lamp; above the notice when there's nothing to chart), stats, an engraved rule, the chart.
    - **Alerts:** each open alert in a compact window: severity and time, then the headline with its reading beside it, the range groove, then the safe range and a legend-sized Acknowledge key on one line (stacked when narrow). "Acknowledge all" (one atomic write, `VitalsService.resolveAlerts`) appears beside the count while two or more are open. Acknowledged ones are an engraved timeline on the body. Headlines are sentence case, the same words Vitals uses.
    - **Device:** battery as a ring gauge moulded like the status ring, with "Updated …" and a Refresh text key in its footer, then signal. Pull-to-refresh asks too. Vitals has no pull-to-refresh on purpose: it's a live stream, so a pull would only pretend.
    - **Profile:** laid out as a profile summary (the owner's reference, 2026-09-25). The top bar's "Profile" is the only heading. First comes an identity window: the patient's photo (116dp, with a small 32dp camera key on its edge; the photo itself is also a target), and beside it the name and "Patient, 78 years", vertically centred on the photo. Below that is the patient phone as a raised chip that copies it, with the Edit pencil (an icon-only key; a cross while editing) at the right. Then windows titled inside: Emergency Contact (two-column grid), Alert Ranges (the caregiver's own heart-rate and blood-oxygen limits as stepper keys, stored at `patients/{uid}/settings/alert_thresholds`; they override the admin's global ones field by field, and `notifyOnAbnormalVitals`, the monitoring service and `VitalsService.thresholdsStream` must all apply the same merge), Fall Detection (the wristband's impact threshold, 1.5-6 g in 0.25 g steps, standard 2.5 g; the steppers only change a draft, and nothing is written until **Apply** is pressed, with Undo and Use Standard beside it; stored at `patients/{uid}/settings/fall_detection/impactG`, polled by the band every 20 s; `FallSensitivity` in `vitals_service.dart` and `FALL_IMPACT_MIN_G`/`MAX_G` in the firmware's `config.h` must agree), Appearance, Privacy, and Account ("Signed in as …", Change Password, Log Out). Delete Account is set apart below. Editing swaps Emergency Contact for the form, as wells on the body.
    - **Profile photo:** picked with `image_picker` (gallery or camera, scaled to 512px, JPEG 80), stored as base64 at `patients/{uid}/profile_photo` (`ProfileService.fetchPhoto/savePhoto/removePhoto`), apart from `profile` so the fall flow's profile reads never download it. No Firebase Storage needed. iOS usage strings are in `Info.plist`.
  - **Dark mode:** soft-touch charcoal (or the colourway's deep tone), windows sunk near black, keys lifted pale with dark legends.
- **Theming (caregiver side)**: never hardcode a colour or size in a caregiver screen. Import `theme/mediwrist_theme.dart`, read colours off the `AppPalette` from `AppThemeScope.of(context)`, measurements off `Mw`, and let Material components pick theirs up from `buildMediWristTheme()` (cached per palette, so rebuilding a screen never animates a theme change). Colourway and brightness are independent axes (`themeMode` + `brightnessMode` in `patients/{uid}/settings`). Ids are `teal | graphite | indigo | rose` in picker order; the four are the ids older builds already stored, so saved choices keep their colour, and `mediwrist` (the dropped logo-blue colourway), the retired ids (`sky`, `blue`, `violet`, `ruby`, `haiti`) and anything unknown fall through to `AppPalettes.defaultHueId`. **The default is `teal`** (sign-in and email verification paint in it too); a test pins its key and accent more than 40° from every status hue (teal sits about 45° from the in-range green; the bar was 60° while Graphite led). Adding a colourway means supplying its tinted `body` and its `key`/`keyLip`/`onKey`/`accent`/`accentWash`/`onAccentWash` for light and dark (plus body tones if its body is dark under light windows), then running the contrast test. `AppPalettes.brand` is the default colourway in light.
- **The logo** is the owner's artwork, `MediWristLogo` (`assets/images/mediwrist_logo.png`, cut from its `#014052` ground so it shows on its own, with no plaque). Every place the app shows its logo uses it: the caregiver top bar, sign-in (on the heartbeat trace), email verification, the holding screen, the launch sequence (it writes itself in left to right, then lifts away) and the admin top bar, sidebar and holding screen. Never redraw it or put it back on a tile; the owner asked for it exactly as drawn. The app icons on every platform are made from the same artwork on its `#014052` ground, and Android notifications use its silhouette (`@drawable/ic_stat_mediwrist`; never point a notification at `@mipmap/ic_launcher`, which the status bar turns into a white square). The asset is a cut of the 1280px source image the owner supplied on 2026-10-06; a vector original would be sharper if one exists.

  **Type:**
  - Two faces from Google Fonts, bundled in `assets/fonts`: **Rubik** for everything moulded into the unit (page titles, the status headline, key and window legends, every figure) and **Public Sans** for everything written (explanations, values, captions, input). Roles come from `mwTextTheme` in `theme/typography.dart`.
  - Weights: 400 to read, 500 for legends, values and figures, 600 for titles. `TextTheme.criticalHeadline` (700) is the fall headline and the only 700.
  - No widget picks a size, weight or family by hand: no `TextStyle(` outside `theme/typography.dart` (Google's own button label is the one exception, `MwType.googleButtonLabel`), and a `.copyWith` on a role changes its colour only.
  - `MwType.figure()` is Rubik with tabular figures, for readings, countdowns and chart axes; `MwType.unit()` sets "bpm" or "%" on the baseline. Live figures go through `MwFigure`, which rolls only the digits that changed and never counts through values that weren't measured.
  - Times never show seconds, and a reading from another day names the day (`careUpdatedTime`, `careEventTime` in `care_format.dart`).
  - Fonts are never fetched at runtime. Adding a weight means adding its `.ttf` to `assets/fonts`, to `pubspec.yaml`, and to `_loadFonts` in `test/caregiver_layout_test.dart`, which loads the real files so the layout matrix measures real metrics.
- **The admin console is Call Light, in the caregiver Teal** (merged 2026-09-28 from the `admin-section-updates` branch). It was built on the Call Light system the caregiver side used before Base Station, so that system's three files live on, admin-only and unchanged, in `lib/Admin section/call_light/` (`theme_palette.dart`, `care_theme.dart`, `care_widgets.dart`), set in Rubik + Public Sans like the caregiver side. Never import them from caregiver code, and never import `lib/theme/` from admin code: both define an `AppPalette`. The same plates, lamps, section headers, loading outlines, `careErrorMessage` and `showCareSnack`, but on a fixed palette, `AdminPalettes`: the caregiver Teal's green/cyan only (accent #2B616D by day, lifted to #8FC7D2 by night), neutral ink. It never follows the colourway a caregiver picks. `AdminDashboard` wraps the console in `Theme(buildCareTheme(adminPalette))` and `AdminPaletteScope`; admin screens read `AdminPaletteScope.of(context)`, never `AppThemeScope`, and open dialogs from a context below that Theme. Its lamps match the Call Light lamps (`test/admin_contrast_test.dart`). Light and dark are the only two appearances: each press of the top bar's toggle flips them (no menu, no following the device), revealed from the button by `AdminAppearanceReveal`, which wraps the console in `AdminDashboard` (the toggle hands up its center as the reveal's origin), the console opens light until dark is chosen, and the choice is saved on the device by `AdminAppearanceStore` (`shared_preferences`, key `admin.brightnessMode`). Never store it under `patients/{uid}`: that would list an admin-only account as a patient. Each screen file holds a Firebase-bound `...Screen` and a pure `...View` (data in, callbacks out) so `test/admin_layout_test.dart` can render it; keep that split. The logo is `MediWristLogo`, the bundled artwork, never the old missing `logo.jpeg`. Keep the nav labels (`adminDestinations`) stable.
- **Sign in with Google is for registered accounts only** (`sign_in_policy.dart`, enforced in `_AuthGate` before any of the app is built, ahead of `_RoleGate`).
  - **Checked:** every account without a `password` provider. This fails closed.
  - **Let in:** accounts with the registered marker (`patients/{uid}/profile/registered`, written by `_AuthGate` for every password account) and admins.
  - **Removed:** an account created by this very sign-in (server `creationTime` == `lastSignInTime`) is deleted and signed out. Any other unregistered account is only signed out.
  - **Why the marker:** don't infer "registered" from the password provider alone. Firebase's trusted-provider rule replaces an unverified password with Google for @gmail.com addresses.
  - **Console:** keep "Enable delete" on under Authentication > Settings > User actions, and "Link accounts that use the same email" on.
- **Headers are Title Case** (owner's rule, 2026-09-25): page titles, window and section titles, status and alert headlines, empty-state and dialog titles, field labels ("Live Vitals", "Heart Rate High", "No Readings in the Last 24 Hours", "Contact Phone"). Minor words (of, the, in, or, and, to, for) stay lower case mid-title. Sentences, status words beside LEDs, and ordinary buttons stay in sentence case. `AlertSummary` headlines follow the rule, and so do the fall notification titles in `notification_service.dart` and `functions/index.js`.
- **Empty tabs** show their `MwEmptyNotice` at the top of the page, under the top bar (the owner prefers it there over centring).
- **Seeded demo data**: `kSeededDemoData` in `lib/device_link.dart` is now `false` (2026-10-20), since the wristband firmware writes `current_vitals` and `device_health`. Stale readings and a disconnected band show on Vitals. Setting it to `true` switches both checks off again, so an account with only hand-seeded data keeps showing "All clear" and "Connected to Device" for a demo. `test/care_ux_test.dart` pins it `false` so it can't flip unnoticed. HomeScreen re-reads the clock once a minute, so "Updated" names the day and a reading goes stale without waiting for a new one.
- **Trends windows**: Latest (the last 50 readings, the default), 24 hours and 7 days (`TrendWindow`, `VitalsService.historyStream(since:)`, capped at 2000). The chart draws at most 60 points via `trendSample()`, which keeps each stretch's latest reading unless one was out of range, so thinning never hides an alarm. Stats are from every reading. Over 36 hours the axis names days. `trendAxisTicks` labels both ends and spreads the rest evenly.
- **Haptics**: selection click on choices and tab changes, light impact on Acknowledge, medium on Mark as safe, heavy on Call patient, and a vibration when a fall starts. Keep new keys to the same scale.
- **Caregiver-facing errors** go through `careErrorMessage(e, fallback: ...)` in `care_errors.dart`: never interpolate an exception into a snackbar or field. Logging out stops this phone's background fall monitoring, so every log-out entry point goes through `confirmCareLogout()`.
- **Caregiver views are pure**: `lib/caregiver/*` widgets take data and callbacks only. Streams, Firebase calls, dialogs and all behavior stay in `HomeScreen` / `ProfileScreen` / the auth screens. That split is what lets `test/caregiver_layout_test.dart` render every state without Firebase — keep it.
- **Patient navigation**: five flat tabs on `MwNavigationBar`, no nested stacks. It is built by hand, not on Material's `NavigationBar`, whose pill behind the icon read as stock. The current tab is a latched key: the whole destination sits in a steel-wash well, with the `MwLatchLamp` bar under its label (the same lamp as latched segments). The top bar (`MwTopBar`) holds the logo, the page name and, in its right corner, the account button (`MwAccountButton`, owner's request 2026-10-20): a grey person-in-a-disc that opens a menu with "User Profile" (goes to the Profile tab) and "Log Out". Log out is never one tap away: the menu item still goes through `confirmCareLogout()`, since it stops fall monitoring. Log Out also stays in Profile. It names the current tab from `_pageTitles` (echoing the nav labels), so tab bodies must *not* repeat their own page heading. Nav labels stay visible for every tab. The Alerts indicator (`alertLit`) is wired to `_vitals.isDanger` only, not to unresolved entries in `alertsStream`.
- **Motion** is small and has one grammar (durations and curves in `Mw`):
  - Keys sink onto their lip while held (90ms). Tabs slide along a shared axis in the direction of travel (`MwTabSwitcher`, 300ms). A status change redraws the ring's mark once, clockwise from the top, and the panel's tint follows (320ms). Changed digits roll (220ms); the range bead and battery arc slide to a new value.
  - Loading outlines breathe on a 1.6s cycle, and a test requires it.
  - Nothing in the status panel loops, even during a fall. In an emergency the countdown ring draining is the only thing that keeps moving.
  - The brand moments in `care_brand.dart`: `SignInWelcome` (the top of the owner's "Refined, in one panel" sign-in (2026-10-06): the logo at 64dp, "MediWrist" in Rubik (`headlineMedium`), "Sign in to your caregiver account", then one recessed `MwWindow` holding the two fields (labels above, merged for screen readers; wells in the key face), Forgot password and Sign in; then "or" (engraved rules either side meeting at a small recessed pill), Google and Create account. No heartbeat traces; "Forgot password?" at the smaller legend size (`labelMedium`). By night the panel is a deep teal pane (window blended 60% toward `accentWash`) with darker teal wells and the logo's cyan (`AppPalettes.logoGlow`) as a lit rim along its top edge (`_GlassRim`), the owner's "teal glass edge". Field names sit above their fields (`MwLabelledField`), here and in the Profile edit form. By day it stays the ordinary window. 48dp fields and keys, 360dp wide) rises in once and holds; `CareLaunchSequence` writes the logo in between sign-in and the app. `_RoleGate` hands it the destination, and it never hands over mid-intro.
  - In the admin console only: the top bar's page name rolls along the navigation (`AdminPageTitle`), and the light/dark switch spreads the new look out from its button (`AdminAppearanceReveal`, 480ms) while its moon/sun turns a quarter (360ms).
  - Everything honors Android's "Remove animations" via `Mw.reduceMotion()` / `Mw.motion()`. Never hand `AnimatedSize` a zero duration — it relayouts itself mid-layout and throws; skip the widget instead.
- **Contrast**: `test/theme_contrast_test.dart` asserts WCAG AA (4.5:1 text, 3:1 graphics and control outlines) for every colourway in both modes against the surface each tone is actually painted on: the body, a window, a key face, the amber and red panel tints, every ring state on its panel, every glyph well, and the emergency keys. It also pins the moulding (windows below the body, keys above it), the shared untinted ramp, the tinted body, the body tones on the body, and constant status colours. Retuning a tone or adding a colourway means running it. The admin blue has its own, `test/admin_contrast_test.dart`. `test/care_status_test.dart` pins that every ring state keeps its own mark and colour, that only a fall's headline is heavier, that figures never show an unmeasured value, and that every key is a full 48dp target.
- **Layout on phones**: `test/caregiver_layout_test.dart` lays out every caregiver screen and state on 320/360/412dp phones at 1.0×, 1.3× and 2.0× text in light and dark, and fails on any overflow. Add new screens and states to its matrix rather than trusting one emulator size.
- **Audit log**: prefer writing through `audit_service.dart` client-side, or `admin.database()` + `ServerValue.TIMESTAMP` server-side (as in `functions/index.js`), so entries stay consistent.
- Comments in this codebase generally explain *why*, not *what* — match that style; don't add narration comments.
- No CI config currently in the repo — verify changes locally via `flutter analyze` / `flutter test` before considering a change done.

## Known issues / rough edges

- `test/widget_test.dart` is still the Flutter starter test (counter smoke test) and fails — it predates the real app and was never updated. Meaningful coverage is the contrast, caregiver-layout and admin-layout tests; services and Firebase-bound state have none.
- `crash_log.txt` and `flutter_01.png` at repo root look like stray debug artifacts, not intentional project files — confirm with the user before deleting.
- Working tree may carry uncommitted in-progress changes; check `git status` / `git diff` rather than assuming the last commit reflects current state.

## Guidance for agents

- This is a solo/small-team FYP repo — prefer small, focused diffs over broad refactors unless asked.
- Don't invent Firebase security rules or backend behavior; if RTDB rules aren't in the repo, ask before assuming what's enforced server-side vs. client-side only.
- Never commit secrets. Firebase web config in `firebase_options.dart` is expected to be public (client-side keys); service account keys or `.env`-style secrets are not and must not be added to the repo.
- When switching between agent providers mid-task, re-read this file plus current `git status`/`git diff` first — don't rely solely on prior conversation memory, since it may not carry over between providers.

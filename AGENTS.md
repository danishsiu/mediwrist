# AGENTS.md

This file is the shared briefing for any AI coding agent working in this repo — Claude Code, Codex, Cursor, Copilot, or a human picking up cold. Keep it accurate as the source of truth; provider-specific files (e.g. `CLAUDE.md`) should import or defer to this one rather than duplicating it, so switching agents doesn't mean re-explaining the project.

## Project scope & goals

**MediWrist** is a Flutter mobile app (patient side) + Firebase backend for remote health monitoring, built as a Final Year Project (FYP). It pairs with a wearable device that streams vitals to Firebase Realtime Database.

Core goals:
- **Patient app**: display live vitals (heart rate, SpO2, fall/device status), manage profile, receive push notifications.
- **Fall detection**: the wearable reports `deviceStatus` into RTDB; both the app (foreground/background service) and a Cloud Function (server-side, works even if the app is fully closed) watch for a transition into `"Danger"` and alert.
- **Emergency response**: on a fall/danger alert, notify caregivers/admins and support direct calling of the patient (`flutter_phone_direct_caller`).
- **Admin dashboard**: a separate role-gated view (`/admins/{uid}` in RTDB) for staff to manage patients, device fleet, per-patient alert thresholds, admin access grants, and a system audit log.
- **Audit trail**: significant admin/system actions (threshold changes, admin grants, alerts) are written to `audit_log` in RTDB, including entries written server-side via the Admin SDK.

Target users: patients (likely elderly/at-risk) wearing a monitoring device, and admin/caregiver staff overseeing them.

## Tech stack

- **Client**: Flutter (Dart SDK `^3.12.2`), Material 3. Both the caregiver side and the admin console use `care_theme.dart` with bundled Atkinson Hyperlegible Next/Mono; no font is fetched at runtime.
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
  notification_service.dart  # FCM + local notifications, background message handler
  background_service.dart    # flutter_background_service setup
  admin_service.dart         # Shared data access for admin screens
  audit_service.dart         # Writes/reads audit_log
  theme_palette.dart         # AppPalette/AppPalettes: 4 ward colors x light/dark + lamp colors
  theme_controller.dart      # Selected hue + brightness mode, AppThemeScope
  care_theme.dart            # Caregiver type scale, motion/spacing tokens, buildCareTheme()
  care_widgets.dart          # Caregiver kit: Plate, Lamp, StatusDome, RangeScale, top/nav bars
  care_errors.dart           # careErrorMessage(): failures as plain-language, actionable sentences
  care_brand.dart            # Brand moments: sign-in wall (LoginWall, LoginPulseHeader) and CareLaunchSequence
  password_rule.dart         # passwordProblem(): the one password rule for sign-up and change password
  sign_in_policy.dart        # Who "Sign in with Google" lets in (registered accounts only)
  google_logo.dart           # Google's official "G", drawn from its path data
  caregiver/                 # Pure caregiver views (data in, callbacks out; no Firebase)
    monitor_view.dart, trends_view.dart, alerts_view.dart, device_view.dart,
    profile_body.dart, fall_countdown_dialog.dart
  mediwrist_logo.dart        # Brand mark (ring + EKG) and the flat ward-color tile
  Admin section/
    admin_dashboard.dart     # Wires AdminShell to the four screens
    admin_kit.dart           # AdminShell (band top bar; sidebar >=840dp, docked nav below), AdminPageTitle, light/dark toggle, confirm dialogs
    admin_theme.dart         # AdminPalettes (#004F94, light + dark), AdminPaletteScope, AdminAppearanceStore, AdminAppearanceReveal
    device_fleet.dart        # Device management
    system_overview.dart     # Dashboard summary
    system_audit.dart        # Alert thresholds + audit log view
    users_links.dart         # Patient/admin account management, admin grant/revoke
functions/
  index.js                   # Cloud Functions (server-side fall detection watcher)
test/
  theme_contrast_test.dart   # WCAG AA for every ward color in both modes
  caregiver_layout_test.dart # Every caregiver screen/state x 3 phone widths x 3 text sizes x light/dark
  care_errors_test.dart      # careErrorMessage: plain-language errors, raw exception text never shown
  care_feedback_test.dart    # Log-out confirmation; loading outline (no spinner, honors Remove animations)
  care_brand_test.dart       # Launch sequence hand-over rules; sign-in traces settle
  password_rule_test.dart    # Shared password rule (8+ chars, a letter, a number)
  google_sign_in_test.dart   # Google sign-in rules, button placement, turned-away notice, logo geometry
  admin_layout_test.dart     # Every admin screen/state x phones + desktop x 3 text sizes x light/dark; shell nav, log out, light/dark toggle and its dial turn, title motion
  admin_theme_test.dart      # Admin blue; saved light/dark choice (opens light until dark is chosen); the appearance reveal
  widget_test.dart           # Stale Flutter starter test (fails; predates the app)
assets/fonts/                # Bundled Atkinson Hyperlegible Next + Mono (OFL)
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
- **Fall alerting has two independent paths**: the Flutter background service (app installed, backgrounded/killed-but-serviced) and the Cloud Function `notifyOnFallDetected` (server-side, fires regardless of app/device state). Changes to alert behavior usually need to be considered on both sides.
- **The caregiver side is the "Call Light" design** (see `DESIGN.md` and `PRODUCT.md`): the phone as the nurse-call light over one person's door — calm and unlit when all is well, lit only when something needs the caregiver. Its rules, which the code relies on:
  - Surfaces are opaque enamel plates (`Plate`) on the `canvas` wall, separated by tone steps of one hue-tinted neutral ramp (`canvas → plate → sunk → hairline`, `ink → inkSoft → inkFaint`). No glass, blur, gradient fills or glow halos — those were the old look.
  - The ward color (`zone`, `lens`, `band`) only orients, and it never signals status. It appears in:
    - the ward band: the top bar plus `WardBackdrop`'s 96dp stripe behind each tab's first plate, which sits behind the tab switcher so tab changes don't flash it;
    - section headers;
    - the navigation indicator;
    - primary buttons and links.

    A tab's first element must read on the band. Use a plate, or a light control like the connection chip — never bare wall text.
  - Status is carried by lamps, one cause per color: green = in range, amber = out of range, red = fall (`LampState`, `palette.lampColor/lampInk`). Lamp colors are identical across all four ward colors so an alert never changes meaning with the theme — a test enforces this.
  - Dark mode is a night corridor (near-neutral wall, plates one tone up, pale ward color), not an inverted light theme. Light mode is its day twin: near-neutral wall, white plates, and the band as a pale ward tone with deep ward ink. Never paint the band in full-strength ward color; that reads as a stock template header.
- **Theming (caregiver side)**: never hardcode a color in a caregiver screen — read it off the `AppPalette` from `AppThemeScope.of(context)` and let Material components pick theirs up from `buildCareTheme()`. Hue and brightness are independent axes (`themeMode` + `brightnessMode` in `patients/{uid}/settings`); ward ids are `violet | blue | teal | graphite`, and retired ids map in `AppPalettes.resolve` (`sky→blue`, `haiti→graphite`, `ruby→violet`). Type roles come from the theme's text scale; `Care.figure()` (the Mono cut) is for measurements only — readings, countdowns, timestamps. Fonts are bundled in `assets/fonts`, not fetched at runtime.
- **The admin console is Call Light too, in its own blue**: the same plates, lamps, section headers, loading outlines, `careErrorMessage` and `showCareSnack`, but on a fixed palette, `AdminPalettes` (#004F94 by day; a pale tint of it with a navy band by night, since #004F94 reads at about 2:1 on a dark wall). It never follows the caregiver ward color. `AdminDashboard` wraps the console in `Theme(buildCareTheme(adminPalette))` and `AdminPaletteScope`; admin screens read `AdminPaletteScope.of(context)`, never `AppThemeScope`, and open dialogs from a context below that Theme. Lamps are copied from the caregiver palettes, so status colors match on both sides. Light and dark are the only two appearances: each press of the top bar's toggle flips them (no menu, no following the device), revealed from the button by `AdminAppearanceReveal`, which wraps the console in `AdminDashboard` (the toggle hands up its center as the reveal's origin), the console opens light until dark is chosen, and the choice is saved on the device by `AdminAppearanceStore` (`shared_preferences`, key `admin.brightnessMode`). Never store it under `patients/{uid}`: that would list an admin-only account as a patient. Each screen file holds a Firebase-bound `...Screen` and a pure `...View` (data in, callbacks out) so `test/admin_layout_test.dart` can render it; keep that split. The brand mark is `MediWristTile`, never an image asset. Keep the nav labels (`adminDestinations`) stable.
- **Sign in with Google is for registered accounts only** (`sign_in_policy.dart`, enforced in `_AuthGate` before any of the app is built, ahead of `_RoleGate`).
  - **Checked:** every account without a `password` provider. This fails closed.
  - **Let in:** accounts with the registered marker (`patients/{uid}/profile/registered`, written by `_AuthGate` for every password account) and admins.
  - **Removed:** an account created by this very sign-in (server `creationTime` == `lastSignInTime`) is deleted and signed out. Any other unregistered account is only signed out.
  - **Why the marker:** don't infer "registered" from the password provider alone. Firebase's trusted-provider rule replaces an unverified password with Google for @gmail.com addresses.
  - **Console:** keep "Enable delete" on under Authentication > Settings > User actions, and "Link accounts that use the same email" on.
- **Caregiver-facing errors** go through `careErrorMessage(e, fallback: ...)` in `care_errors.dart`: never interpolate an exception into a snackbar or field. Logging out stops this phone's background fall monitoring, so every log-out entry point goes through `confirmCareLogout()`.
- **Caregiver views are pure**: `lib/caregiver/*` widgets take data and callbacks only. Streams, Firebase calls, dialogs and all behavior stay in `HomeScreen` / `ProfileScreen` / the auth screens. That split is what lets `test/caregiver_layout_test.dart` render every state without Firebase — keep it.
- **Patient navigation**: five flat tabs on a docked Material `NavigationBar` (`CareNavigationBar`), no nested stacks. The top bar names the current tab from `_pageTitles` (echoing the nav labels), so tab bodies must *not* repeat their own page heading. Nav labels stay visible for every tab. The Alerts lamp (`alertLit`) is wired to `_vitals.isDanger` only, not to unresolved entries in `alertsStream`.
- **Motion** is the lamp ritual and little else: lamps fade (240ms), a fall's dome breathes (1.6s), loading outlines breathe on the same cycle, tabs fade through, figures crossfade. The admin top bar's page name rolls along the navigation when the page changes (`AdminPageTitle`: across on phones, down the sidebar on wide screens, the old name gone before the new one shows). The admin light/dark switch spreads the new look out from its button: `AdminAppearanceReveal` photographs the console (`toImageSync` after a finished frame), switches it underneath, and cuts the photo away in a growing circle (480ms, ease-out), while the button's moon/sun turns a quarter like a dial (360ms). The only other motion is the two brand moments in `care_brand.dart`: the sign-in wall's heart and oxygen traces write in once, and `CareLaunchSequence` draws the mark between sign-in and the app. `_RoleGate` hands it the destination, and it never hands over mid-intro. Everything honors Android's "Remove animations" via `Care.reduceMotion()`. Never hand `AnimatedSize` a zero duration — it relayouts itself mid-layout and throws; skip the widget instead.
- **Contrast**: `test/theme_contrast_test.dart` asserts WCAG AA (4.5:1 text, 3:1 graphics and control outlines) for every ward color and the admin blue, in both modes, against the surface each tone is actually painted on. Retuning a tone or adding a ward color means running it.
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

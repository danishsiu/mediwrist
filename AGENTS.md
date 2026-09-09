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

- **Client**: Flutter (Dart SDK `^3.12.2`), Material design with a custom theme (`app_theme.dart`, Google Fonts "Inter").
- **Backend**: Firebase — Auth, Realtime Database, Cloud Messaging (FCM), Cloud Functions (Node 24, `firebase-functions` v7 / `firebase-admin` v13).
- **Charts**: `fl_chart` for vitals visualization.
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
  app_theme.dart             # Colors, typography (AppColors, AppText)
  theme_palette.dart         # AppPalette/AppPalettes: 4 hues x light/dark
  theme_controller.dart      # Selected hue + brightness mode, AppThemeScope
  glass_card.dart            # GlassCard/GlassDialog frosted surfaces
  floating_nav_bar.dart      # Shared patient/admin bottom nav pill
  lantern_button.dart        # Custom glow/lantern-effect button widget
  Admin section/
    admin_dashboard.dart     # Admin shell/nav
    device_fleet.dart        # Device management
    system_overview.dart     # Dashboard summary
    system_audit.dart        # Alert thresholds + audit log view
    users_links.dart         # Patient/admin account management, admin grant/revoke
functions/
  index.js                   # Cloud Functions (server-side fall detection watcher)
test/
  widget_test.dart           # Default Flutter widget test (minimal coverage currently)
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
- **Light and dark are structurally different, on purpose.** Light builds depth from translucency and blur over an ambient gradient; dark uses opaque elevation steps (`glassSurface` → `raisedSurface`) on a near-neutral base, with the hue carried by the accent alone. Don't "unify" them by inverting light's treatment — a white veil over a dark ground flattens the hierarchy and is what made dark look generic before. Gate decoration on `palette.usesBlur` / `palette.usesAmbientGlow`, and use `palette.buttonShadow()` rather than a hand-rolled colored glow.
- **Theming (patient side)**: never hardcode a color in a patient screen — read it off the `AppPalette` from `AppThemeScope.of(context)`. Hue and brightness are independent axes (`themeMode` + `brightnessMode` in `patients/{uid}/settings`), and every hue must work in both. Two traps the palette exists to prevent: shadows must use `palette.shadow()` (tinting one with `foreground` paints a white halo in dark mode), and tinted icon fills must use `palette.iconWash(accent)` rather than a literal pastel. Semantic status colors (danger/safe/warning) stay recognisable across every theme so alert meaning never shifts with the brand color. `AppColors` is the *admin* section's palette and is deliberately not theme-aware.
- **Patient navigation**: five flat tabs, no nested stacks. The shared header in `home_screen.dart` names the current tab from `_pageTitles`/`_pageSubtitles` (indexed by tab), so tab bodies must *not* repeat their own page heading. Nav labels stay visible for every tab — don't reintroduce selected-only labels. `attentionIndexes` on `FloatingNavBar` surfaces an alert from any tab; it's currently wired to `_vitals.isDanger` only, not to unresolved entries in `alertsStream`.
- **Contrast**: `test/theme_contrast_test.dart` asserts WCAG AA (4.5:1 body, 3:1 large/graphical) for every hue in both modes against the surface text is actually painted on. Adding a hue or retuning a text tone means running it — several tones already had to be darkened to pass.
- **Audit log**: prefer writing through `audit_service.dart` client-side, or `admin.database()` + `ServerValue.TIMESTAMP` server-side (as in `functions/index.js`), so entries stay consistent.
- Comments in this codebase generally explain *why*, not *what* — match that style; don't add narration comments.
- No CI config currently in the repo — verify changes locally via `flutter analyze` / `flutter test` before considering a change done.

## Known issues / rough edges

- `test/widget_test.dart` is still the Flutter starter test (counter smoke test) and fails — it predates the real app and was never updated. `test/theme_contrast_test.dart` is the only meaningful coverage; services and screens still have none.
- `crash_log.txt` and `flutter_01.png` at repo root look like stray debug artifacts, not intentional project files — confirm with the user before deleting.
- Working tree may carry uncommitted in-progress changes; check `git status` / `git diff` rather than assuming the last commit reflects current state.

## Guidance for agents

- This is a solo/small-team FYP repo — prefer small, focused diffs over broad refactors unless asked.
- Don't invent Firebase security rules or backend behavior; if RTDB rules aren't in the repo, ask before assuming what's enforced server-side vs. client-side only.
- Never commit secrets. Firebase web config in `firebase_options.dart` is expected to be public (client-side keys); service account keys or `.env`-style secrets are not and must not be added to the repo.
- When switching between agent providers mid-task, re-read this file plus current `git status`/`git diff` first — don't rely solely on prior conversation memory, since it may not carry over between providers.

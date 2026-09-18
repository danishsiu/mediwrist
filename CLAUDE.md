# CLAUDE.md

Project-shared context lives in `AGENTS.md` (imported below) — that file is the cross-agent source of truth (scope, architecture, commands, conventions) and is kept provider-agnostic on purpose so the project can move between Claude Code, Codex, Cursor, etc. without re-briefing each one. Update `AGENTS.md` for anything that should persist across agents; use this file only for Claude-Code-specific notes and the progress log below.

@AGENTS.md

## Environment notes (this machine)

- Windows 11, PowerShell primary shell, Bash tool also available (POSIX syntax, separate from PowerShell).
- Repo root: `C:\Users\User\mediwrist`
- Quote `Admin section/` in any path — it contains a space.

## Progress log

Keep this section current — newest entry on top. One entry per meaningful session/change; a line or two is enough. This is a running project diary, not a duplicate of `git log`.

- **2026-09-19** (4) — Added "Sign in with Google" to the login page (sign-in mode only), for registered accounts only.
  - **How it signs in:** `FirebaseAuth.signInWithProvider(GoogleAuthProvider)` with `prompt=select_account`. No new package is needed.
  - **The gate:** `_AuthGate` checks every password-less account first. It lets in the registered marker or admins. An account this sign-in created is deleted, with "new" judged by server `creationTime` == `lastSignInTime`; anything else is signed out. `AuthScreen.pendingNotice` explains the refusal on the fresh login screen.
  - **Review:** a two-agent review (docs fact-check plus adversarial probe) confirmed the gate holds in-app and nothing runs for a turned-away account. It also caught a real flaw in the first version: Firebase replaces an unverified @gmail.com password with Google, so "has a password" can't prove registration. The marker fixes that, and the delete now uses server timestamps only.

- **2026-09-19** (3) — Added clearing of acknowledged alerts, a functional feature the user asked for. There's a "Clear" button in the Acknowledged header, then a confirmation dialog (`confirmCareClearAlerts`), then `VitalsService.clearAcknowledgedAlerts()`. That deletes every `resolved: true` alert under `patients/{uid}/alerts` in one multi-path update and writes an ALERT audit entry. Open alerts are untouched, and the admin console's unresolved counts are unaffected. It relies on the same RTDB write access that acknowledging already uses. Tests are in `care_feedback_test.dart` plus the layout matrix.

- **2026-09-19** (2) — Light mode rebuilt as the day twin of dark mode. The user said the light mode looked like AI slop: a full-strength ward-color block on the top half of every tab, with white cards overlapping it. The band is now a pale ward tone with deep ward ink (violet `#E6DEF5` / `#3F2365`), and the walls are near-neutral (no lilac/blue/teal wash). The top-bar brand tile is solid ward color by day. Status-bar icons follow the band's luminance. Dark mode is unchanged. The contrast test now also pins the band as a visible step from the wall and the plates.

- **2026-09-19** — Brand moments revised at the user's request.
  - **Sign-in:** the corner rings with heart/droplet glyphs are replaced by an oxygen pulse wave (SpO2 pleth) below the form, so the page reads as a two-channel bedside monitor. Each oxygen pulse follows its heartbeat by a pulse-transit gap. `LoginWall` draws it only in free wall.
  - **Launch:** reduced to the mark alone. The ring draws, the pulse traces, then the mark lifts away as the app fades in; the tile, the wordmark and the "Opening MediWrist…" caption are gone. The intro is now 1.1s.
  - **Smooth hand-off:** the user saw the hand-off stutter on device. Building HomeScreen at the moment of the transition put its first build, stream setup and theme load on the first frames. Now the app is mounted, covered and painted beneath the mark as soon as the role is known, plus a 250ms settle. The exit moves only the mark's cached layer and the app's repaint-boundary layer.

- **2026-09-18** (5) — Two brand moments, built with `/high-end-visual-design` inside the Call Light rules (no glass, glow or ward-color decoration). Both are in `lib/care_brand.dart`.
  - **Sign-in wall:** a full-width heartbeat trace runs through the logo tile and draws in once. Wristband rings sit around a heart and a droplet in the free corners. `LoginWall` lays out the form itself, so the corners never overlap text or the trace; on short screens they drop away.
  - **Launch sequence:** after sign-in, the ring draws, the pulse traces and the tile lights up, then "MediWrist" rises in. A monitor sweep runs while the role check finishes, then the app fades through.
  - **Supporting changes:** `_RoleGate` is now stateful, so the admin check runs once and the launch can't replay on rebuild. The mark's geometry moved into shared helpers in `mediwrist_logo.dart`. Tests are in `test/care_brand_test.dart`, plus a new layout-matrix entry.

- **2026-09-18** (4) — Wording and visual-polish pass, with no change to behavior. The user confirmed the wristband isn't built and all data is demo data, so functional ideas (stale-data warnings, a real connection lamp) are out of scope.
  - **Wording:** every visible string was reviewed by four parallel reviewers (mechanics, terminology, clarity, admin), and a skeptic checked each change for hidden functional uses. The Vitals headline now uses the Alerts wording ("Heart rate high", "Blood oxygen low", "Check both readings"). Other fixes: "Below safe range", "No readings yet", "Active" instead of a hard-coded "Just now", "Log out" everywhere, sentence-case notification buttons that match the in-app ones, curly apostrophes on the caregiver side, and plainer admin subtitles and messages.
  - **Left alone:** stored alert text (parsed by `AlertSummary`) and `functions/index.js`, which needs a redeploy.
  - **Visual:** "System" no longer breaks as "Syste/m" in Profile, and the Trends metric switch no longer wraps; icons drop first, then the choices stack. Trends time labels no longer crowd. "Updated" and the Device times use the text face, with only bare clock times in Mono. Admin audit rows show the date.
  - **Tests:** a new layout test fails if any choice label wraps or is cut off.
  - **Password rule (a functional fix, at the user's request):** Change password accepted 6 characters, but sign-up requires 8 with a letter and a number. Both now use `passwordProblem()` from `lib/password_rule.dart`, and Change password shows the same hint as sign-up.

- **2026-09-18** (3) — Fixes from a `/design-taste-frontend` audit of the caregiver app. The skill targets web pages, so only its rules that carry over to a native app were applied. Work began in one session and was finished in another.
  - **Log-out safety:** the top-bar log-out icon signed out on one tap, which also stops background fall monitoring. It now asks first through the shared `confirmCareLogout()`, and Profile's row uses the same helper.
  - **Errors:** a new `care_errors.dart` holds `careErrorMessage()`, and every caregiver-facing error goes through it, so raw exceptions such as "[firebase_auth/invalid-credential] …" no longer reach the screen.
  - **Dashes:** caregiver-visible em-dashes are gone (the foreground push snackbar and the fall notification title), and a missing reading shows "--". Ranges keep the en-dash on purpose.
  - **Loading:** loading states show a breathing outline of the coming content, not a spinner, and sign-in → home shows `CareHoldingScreen`. Off-scale radii are gone too.
  - **Tests:** `test/care_errors_test.dart` and `test/care_feedback_test.dart` are new. The whole suite passes except the known stale `widget_test.dart`.

- **2026-09-18** (2) — Two follow-ups after the user tested the redesign on their phone.
  - **Color:** the ward color barely showed in light mode. The fix is a ward band across the top of every tab: the top bar plus `WardBackdrop`'s stripe behind the first plate. Light walls are also tinted with the ward hue, and section headers are set in the ward color. Switching themes now visibly recolors the app. The new `band`/`onBand` tokens are covered by the contrast test.
  - **Alerts:** the tab read too wordy and Acknowledge hugged the card edge. It is now "Needs attention" and "Acknowledged" plates. Each row is `AlertSummary`'s short headline plus its reading, parsed from the stored alert text with a fallback to the text as-is. Acknowledge is a padded lens button.

- **2026-09-18** — Caregiver-side UI rebuilt from scratch as the "Call Light" design (chosen via `/impeccable`; recorded in `PRODUCT.md`, `DESIGN.md`, `.impeccable/surfaces/`). The user found the old violet glass theme AI-generic. Four changes stand out:
  - **Palette:** purple regraded from electric #8A3FFC to amethyst #6941A1. The other three hues were replaced (Clinic blue, Scrubs teal, Graphite) and old ids migrate automatically.
  - **Lamps:** status is shown by lamps whose colors never change with the theme.
  - **Components:** docked Material nav, bundled Atkinson Hyperlegible fonts, and plain-language labels. "Connected to Device" is kept verbatim at the user's request.
  - **Structure:** tab bodies were extracted into pure widgets under `lib/caregiver/`, so `test/caregiver_layout_test.dart` can prove no overflow on 320–412dp phones at up to 2× text.

  No behavior or data flow changed, with four small UI-level exceptions:
  - "Mark as safe" also appears on the Vitals fall card; it calls the same `_dismissAlert`.
  - Profile's Cancel now discards unsaved edits.
  - Before the first reading, vitals show "Waiting" instead of a red "out of range".
  - The Vitals headline says "Heart rate out of range" and similar, with an amber dome, when a reading breaks a threshold, instead of always saying "All Clear" while the device reports Safe.

  Admin console untouched: it gets a frozen copy of its old theme in `main.dart`. `glass_card.dart` and `lantern_button.dart` were removed.

- **2026-09-08** (3) — Dark mode rebuilt on its own structure after feedback that it looked generic. Root cause: dark was inheriting light's *decoration* (glassmorphism + ambient glow) rather than getting a dark-appropriate treatment. Now: near-neutral backgrounds carrying only a whisper of hue (identity moved to the accent), opaque `cardSurface`/`cardRaised`/`cardBorder` elevation steps instead of translucent white, ambient blobs and backdrop blur disabled via `usesAmbientGlow`/`usesBlur`, colored button glows replaced by `palette.buttonShadow()`, and accents/status colors desaturated off the stock neon values. Light mode is untouched — the two modes now differ structurally, which is intended. Contrast tests still pass at the new values.

- **2026-09-08** (2) — Layout/navigation pass. Nav bar: labels now always visible (previously `fontSize: isSelected ? 10.5 : 0`, so 4 of 5 destinations were unlabelled icons), clearer icons (`watch_rounded` for Device, `monitor_heart_rounded` for Monitor), and an attention dot on Alerts driven by `_vitals.isDanger` so an active fall is visible from any tab. Removed the duplicated header: the top bar showed a non-actionable email while each tab *also* repeated its own large title — now one page-aware header (avatar doubling as a Profile shortcut, page title/subtitle, icon logout). Vitals and diagnostic cards pair up 2-across on phones instead of one full-width card per row (the old breakpoints were 800/650, i.e. desktop values applied to phones). Tabs cross-fade, and only the visible tab is built now (was building all five on every vitals tick). Covered by `test/floating_nav_bar_test.dart`, including a 320dp overflow check.

- **2026-09-08** — Aesthetic pass: added a real light/dark mode. `theme_palette.dart` now builds every hue in both brightnesses (was light-only despite an unused `isDark` flag); `ThemeController` gained an `AppBrightnessMode` (system/light/dark) axis independent of hue, persisted as `settings.brightnessMode` in RTDB. The controller moved from `HomeScreen` up to `MyApp` (above `MaterialApp`) so Material's own defaults resolve against the selected appearance instead of a hardcoded light theme. Violet Bloom remains the default hue. Also fixed dark-mode bugs the old code implied but never exercised (shadows tinted with `foreground` painted white halos; hardcoded pastel icon fills). Contrast tones were tightened to clear WCAG AA — verified by `test/theme_contrast_test.dart` (38 tests), the repo's first real test. No functional/data-flow changes.

- **2026-08-12** — Created `AGENTS.md` and `CLAUDE.md` (neither existed before). Captured current architecture: Flutter patient app + Firebase (Auth/RTDB/FCM/Cloud Functions) backend, dual fall-detection path (in-app background service + server-side `notifyOnFallDetected` Cloud Function), role-gated admin dashboard. Uncommitted working-tree changes at the time: password-visibility toggle in `auth_screen.dart`, threshold input validation (UC 6.0) in `system_audit.dart`, and self-revoke protection for admin access (UC 10.0) in `users_links.dart`.

## Open items to track

- Google sign-in needs Firebase console setup, then a device test, before it works.
  - **Console:** enable Google under Authentication → Sign-in method. Add the SHA-1 (and SHA-256) of every signing key (debug, release, Play) to the Android app (`cd android && ./gradlew signingReport`). Then download `android/app/google-services.json` again: its `oauth_client` list is currently empty.
  - **Plugin path is undocumented:** `signInWithProvider` for Google isn't FlutterFire's documented Android path, so test it on a real device. If it fails, switch to the `google_sign_in` plugin plus `signInWithCredential`; the gate is unaffected.
  - **Optional hardening:** a `beforeUserCreated` blocking function rejecting `google.com` sign-ups (needs the Identity Platform upgrade). It would stop Firebase ever creating the account; today the client gate removes it right after.
- Pre-existing, found by the Google-gate probe: `patients/{uid}/fcm_token` is never cleared on logout, and the `onTokenRefresh` listener is never cancelled. The server-side fall push therefore keeps going to this phone after the caregiver logs out. Clearing the token (or `FirebaseMessaging.instance.deleteToken()`) before sign-out would fix it.
- Test coverage is UI-only: contrast, caregiver layout, admin nav, the log-out confirmation and the pure error mapper. Services and Firebase-bound state have none, which is worth flagging if a session adds meaningful logic without tests.
- The Android launcher icon still uses the old electric-violet gradient (`android/app/src/main/res/mipmap-*`). Regenerating it in the new amethyst needs the user's go-ahead.
- `crash_log.txt` / `flutter_01.png` at repo root appear to be stray artifacts, not confirmed as intentional — don't delete without checking with the user first.
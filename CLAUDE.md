# CLAUDE.md

Project-shared context lives in `AGENTS.md` (imported below) — that file is the cross-agent source of truth (scope, architecture, commands, conventions) and is kept provider-agnostic on purpose so the project can move between Claude Code, Codex, Cursor, etc. without re-briefing each one. Update `AGENTS.md` for anything that should persist across agents; use this file only for Claude-Code-specific notes and the progress log below.

@AGENTS.md

## Environment notes (this machine)

- Windows 11, PowerShell primary shell, Bash tool also available (POSIX syntax, separate from PowerShell).
- Repo root: `C:\Users\User\mediwrist`
- Quote `Admin section/` in any path — it contains a space.

## Progress log

Keep this section current — newest entry on top. One entry per meaningful session/change; a line or two is enough. This is a running project diary, not a duplicate of `git log`.

- **2026-09-08** (3) — Dark mode rebuilt on its own structure after feedback that it looked generic. Root cause: dark was inheriting light's *decoration* (glassmorphism + ambient glow) rather than getting a dark-appropriate treatment. Now: near-neutral backgrounds carrying only a whisper of hue (identity moved to the accent), opaque `cardSurface`/`cardRaised`/`cardBorder` elevation steps instead of translucent white, ambient blobs and backdrop blur disabled via `usesAmbientGlow`/`usesBlur`, colored button glows replaced by `palette.buttonShadow()`, and accents/status colors desaturated off the stock neon values. Light mode is untouched — the two modes now differ structurally, which is intended. Contrast tests still pass at the new values.

- **2026-09-08** (2) — Layout/navigation pass. Nav bar: labels now always visible (previously `fontSize: isSelected ? 10.5 : 0`, so 4 of 5 destinations were unlabelled icons), clearer icons (`watch_rounded` for Device, `monitor_heart_rounded` for Monitor), and an attention dot on Alerts driven by `_vitals.isDanger` so an active fall is visible from any tab. Removed the duplicated header: the top bar showed a non-actionable email while each tab *also* repeated its own large title — now one page-aware header (avatar doubling as a Profile shortcut, page title/subtitle, icon logout). Vitals and diagnostic cards pair up 2-across on phones instead of one full-width card per row (the old breakpoints were 800/650, i.e. desktop values applied to phones). Tabs cross-fade, and only the visible tab is built now (was building all five on every vitals tick). Covered by `test/floating_nav_bar_test.dart`, including a 320dp overflow check.

- **2026-09-08** — Aesthetic pass: added a real light/dark mode. `theme_palette.dart` now builds every hue in both brightnesses (was light-only despite an unused `isDark` flag); `ThemeController` gained an `AppBrightnessMode` (system/light/dark) axis independent of hue, persisted as `settings.brightnessMode` in RTDB. The controller moved from `HomeScreen` up to `MyApp` (above `MaterialApp`) so Material's own defaults resolve against the selected appearance instead of a hardcoded light theme. Violet Bloom remains the default hue. Also fixed dark-mode bugs the old code implied but never exercised (shadows tinted with `foreground` painted white halos; hardcoded pastel icon fills). Contrast tones were tightened to clear WCAG AA — verified by `test/theme_contrast_test.dart` (38 tests), the repo's first real test. No functional/data-flow changes.

- **2026-08-12** — Created `AGENTS.md` and `CLAUDE.md` (neither existed before). Captured current architecture: Flutter patient app + Firebase (Auth/RTDB/FCM/Cloud Functions) backend, dual fall-detection path (in-app background service + server-side `notifyOnFallDetected` Cloud Function), role-gated admin dashboard. Uncommitted working-tree changes at the time: password-visibility toggle in `auth_screen.dart`, threshold input validation (UC 6.0) in `system_audit.dart`, and self-revoke protection for admin access (UC 10.0) in `users_links.dart`.

## Open items to track

- No test coverage beyond the Flutter starter widget test — worth flagging if a session adds meaningful logic without tests.
- `crash_log.txt` / `flutter_01.png` at repo root appear to be stray artifacts, not confirmed as intentional — don't delete without checking with the user first.
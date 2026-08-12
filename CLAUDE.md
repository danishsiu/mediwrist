# CLAUDE.md

Project-shared context lives in `AGENTS.md` (imported below) — that file is the cross-agent source of truth (scope, architecture, commands, conventions) and is kept provider-agnostic on purpose so the project can move between Claude Code, Codex, Cursor, etc. without re-briefing each one. Update `AGENTS.md` for anything that should persist across agents; use this file only for Claude-Code-specific notes and the progress log below.

@AGENTS.md

## Environment notes (this machine)

- Windows 11, PowerShell primary shell, Bash tool also available (POSIX syntax, separate from PowerShell).
- Repo root: `C:\Users\User\mediwrist`
- Quote `Admin section/` in any path — it contains a space.

## Progress log

Keep this section current — newest entry on top. One entry per meaningful session/change; a line or two is enough. This is a running project diary, not a duplicate of `git log`.

- **2026-08-12** — Created `AGENTS.md` and `CLAUDE.md` (neither existed before). Captured current architecture: Flutter patient app + Firebase (Auth/RTDB/FCM/Cloud Functions) backend, dual fall-detection path (in-app background service + server-side `notifyOnFallDetected` Cloud Function), role-gated admin dashboard. Uncommitted working-tree changes at the time: password-visibility toggle in `auth_screen.dart`, threshold input validation (UC 6.0) in `system_audit.dart`, and self-revoke protection for admin access (UC 10.0) in `users_links.dart`.

## Open items to track

- No test coverage beyond the Flutter starter widget test — worth flagging if a session adds meaningful logic without tests.
- `crash_log.txt` / `flutter_01.png` at repo root appear to be stray artifacts, not confirmed as intentional — don't delete without checking with the user first.
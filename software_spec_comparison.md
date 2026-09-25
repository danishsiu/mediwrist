# Software Specification: Report vs. Actual Implementation

Comparison of FYP02 Report Chapter III, §3.1.1 / Table 3.1.1 (Software Specification) against the current codebase (`pubspec.yaml`, `functions/package.json`, `firebase.json`, and source files).

| Report claims | Actual implementation | Match? |
|---|---|---|
| **Node.js & Express.js** — REST-style backend handling API requests, "communication between devices and the database" | `functions/` has no Express dependency at all. It's serverless Firebase Cloud Functions (`firebase-functions` v7, `firebase-admin` v13, Node 24) triggered by RTDB writes — `notifyOnFallDetected` reacts to a database event, there's no HTTP API layer | ❌ Mismatch — architecture described (traditional server) isn't what's built (event-driven serverless functions) |
| **Cloud Firestore** — NoSQL *document*-based store | `firebase_database: ^12.4.6` in `pubspec.yaml`, and every data-access file (`vitals_service.dart`, `admin_service.dart`, `audit_service.dart`, `profile_service.dart`, `notification_service.dart`) uses `FirebaseDatabase`/RTDB. No `cloud_firestore` package anywhere | ❌ Mismatch — biggest one. Firestore and Realtime Database are different products with different data models (collections/documents vs. one JSON tree); the report names the wrong one |
| **Firebase Authentication** — email/password + *optional* Google sign-in | `firebase_auth: ^6.5.4`, email/password confirmed in `auth_screen.dart`. No `google_sign_in` package — Google sign-in was never implemented | ⚠️ Partial — core login matches, the "optional" Google sign-in doesn't exist |
| **Firebase Cloud Messaging** | `firebase_messaging: ^16.4.3`, implemented in `notification_service.dart` | ✅ Matches |
| **Firebase SDK** (Flutter↔Firebase integration) | `firebase_core`, `firebase_options.dart` (FlutterFire-generated) | ✅ Matches |
| **Figma** (mockups) | Not code-verifiable, design-tool claim only | — n/a |
| **Arduino IDE (C/C++)** (device firmware) | Outside this repo — no firmware source here to check | — n/a |
| **Appium** (mobile automation testing) | No Appium config/scripts anywhere in the repo | ❌ Not present |
| **BrowserStack** (cloud device testing) | No BrowserStack config anywhere in the repo | ❌ Not present |
| **Android Studio**, Kotlin/Java, Gradle | `android/` uses Kotlin (`MainActivity.kt`); the only `.java` file is the auto-generated `GeneratedPluginRegistrant`; Gradle via `build.gradle.kts` | ✅ Matches (Kotlin, not Java, is what's actually hand-written) |

## Dependencies used in the app but not listed in the report's software spec table

- `fl_chart` — vitals charts
- `flutter_local_notifications`
- `flutter_background_service` + `flutter_background_service_android` — in-app background fall-detection path
- `flutter_phone_direct_caller` — emergency calling
- `permission_handler`
- `url_launcher`
- `google_fonts`

## Recommended fixes before submission

1. **Cloud Firestore → Firebase Realtime Database.**
2. **Node.js & Express.js → Firebase Cloud Functions** (serverless, event-triggered, not an Express API).
3. Either add the missing dependencies above to Table 3.1.1, or note that the table only covers primary technologies.
4. Confirm whether Appium/BrowserStack were used outside this repo (e.g. a separate testing pass) — if not, the testing-tools section should reflect that only `flutter_test` widget tests exist, and per `CLAUDE.md`/`AGENTS.md` the starter `widget_test.dart` currently fails.

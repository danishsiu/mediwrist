# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users

Caregivers keeping watch over one person who wears the MediWrist wristband. Two kinds, and the app has to feel right for both:

- **Family caregivers**: an adult child or spouse checking on an older parent or partner, often from another room or another town.
- **Professional caregivers**: nurses or care-home staff looking after the wearer as part of their job.

Ages are mixed; some caregivers are older adults themselves.

Each signed-in account is linked to exactly one wearer (the `patients/{uid}` record), so the caregiver app always shows a single patient. In the product's own terms, the **patient** is the wristband wearer and the **caregiver** is the person using the app.

A separate admin role (staff managing patients, devices, thresholds and the audit log) uses the role-gated admin console. It runs on Call Light, the caregiver app's previous design system, in its own fixed blue, and is out of scope for caregiver-side design work.

## Product Purpose

MediWrist lets a caregiver see, at a glance and from anywhere, whether the wearer is OK: live heart rate, blood oxygen, and motion/fall status streamed from the wristband. When something goes wrong it gets the caregiver to act fast. A fall raises a 30-second countdown that calls the wearer automatically unless the caregiver responds first, and push notifications arrive even when the app is closed.

Success means the caregiver trusts the app enough to stop worrying when all is well, and responds to a real fall within seconds.

## Positioning

A wrist-worn monitor paired with a caregiver app. What sets it apart:

- **Two independent fall-alert paths.** An on-phone background service and a server-side Cloud Function both watch the wearer's status, so an alert still goes out if the app is closed.
- **Zero-tap call to the wearer.** If nobody responds to the countdown, the phone calls the wearer's own number with no tap needed (Android, with the phone permission granted).
- **Central thresholds.** The ranges that count as abnormal heart rate or SpO2 are set by admin staff for every patient, not by each caregiver.

## Operating Context

- The caregiver checks in several times a day, including at night. Otherwise they are interrupted by an alert: the in-app countdown dialog, a local notification with a call action, or an FCM push.
- Data comes from Firebase Realtime Database under `patients/{uid}`:
  - `current_vitals`: heart rate, SpO2, motion status, device status "Safe"/"Danger", last-updated time.
  - `vitals_history`: the last 50 readings.
  - `alerts`: the last 20, typed critical/warning/info, each one resolvable.
  - `device_health`: battery, signal, connected flag, last sync.
- The global thresholds live in `system_config/alert_thresholds`.
- This is a Final Year Project, so the app is demonstrated and assessed. A demo account with pre-seeded vitals and history exists; it is exempt from email verification in `main.dart`.

## Capabilities and Constraints

Caregiver side:

- **Sign-in:** email/password sign-in and registration with a password-strength rule, then an email-verification gate. "Sign in with Google" works for already-registered accounts only.
- **Vitals tab:** fall/device status, heart rate, SpO2 and motion, with in-range/out-of-range labels driven by the thresholds.
- **Trends tab:** heart-rate and SpO2 chart of the last 50 readings.
- **Alerts tab:** a live fall card while in danger, plus the alert log with acknowledge.
- **Device tab:** battery, signal/connection, and a sync request.
- **Profile tab:** patient details (including the auto-call number and a secondary contact), appearance (color theme plus Light/Dark/System), two privacy toggles, change password, log out, delete account.

How alerts work:

- **Fall flow:** when `deviceStatus` becomes "Danger", a non-dismissible 30-second countdown opens. "Mark as safe" clears the status back to Safe. "Call now" or expiry calls the wearer: a direct call on Android with the phone permission, the dialer as fallback.
- **Threshold alerts:** a reading outside the thresholds writes a warning alert.

Constraints:

- **Platform:** Android only.
- **Admin console:** keeps its own Call Light look (`lib/Admin section/`); staff open it on phones and desktops, so it has a sidebar layout from 840dp. Caregiver design changes must not touch it.

## Brand Commitments

- **Name:** MediWrist.
- **Mark:** a wristband ring with an EKG pulse, drawn in code in `lib/mediwrist_logo.dart`.
- **Color:** the app is drawn as the wristband's base station. The default colourway, Graphite, is an untinted porcelain unit (charcoal at night) with graphite keys and low-chroma steel legends. Indigo (the owner's `#2F314E` as a key colour), Teal and Rose are the alternatives the caregiver can pick, and they tint the unit's body in their own hue. The accent marks what can be pressed or is latched; it never signals a status. (Purple was the brand until 2026-09-20; then blue, then indigo `#41436A` on 2026-09-21 and `#2F314E` on 2026-09-24; the Base Station redesign on 2026-09-24 opened the palette at the owner's request.)
- **Status colors:** danger, safe and warning keep a recognizable meaning in every theme, so an alert never changes color along with the brand.

## Evidence on Hand

- **Data:** real readings come only from the wristband via RTDB; the demo account holds seeded data for demonstrations.
- **Claims:** there is no clinical validation, certification, accuracy figure, testimonial or user study. Never state or imply medical-grade accuracy, certification or clinical outcomes.

## Product Principles

1. **Status before detail.** Within a glance the caregiver knows whether the wearer is OK; everything else comes after.
2. **An emergency is unmissable and one step from action.** A fall shows on every screen, and calling the wearer is always one tap away.
3. **Calm when all is well.** Normal readings should feel settled and reassuring, never busy or alarming.
4. **Readable for every caregiver.** It works for older and younger users, at large system font sizes and on small phones.
5. **The app only claims what the data shows.** Readings, connection and freshness are presented as they actually are.

## Accessibility & Inclusion

- **Contrast:** WCAG AA, 4.5:1 for body text and 3:1 for large text and graphics, in light and dark. `test/theme_contrast_test.dart` enforces this.
- **Text size:** follow the Android font-size setting without clipping or overflow, on phones down to 320dp wide.
- **Touch targets:** at least 48dp.
- **Status meaning:** never carried by color alone; always pair it with text or an icon.
- **Motion:** honor the system "Remove animations" setting.

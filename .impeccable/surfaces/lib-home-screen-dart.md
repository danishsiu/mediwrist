---
version: 1
slug: "lib-home-screen-dart"
primary_target: "lib/home_screen.dart"
related_targets: ["lib/auth_screen.dart","lib/email_verification_screen.dart","lib/profile_screen.dart","lib/theme_palette.dart"]
---

# Caregiver app surface brief

## Scope
Every caregiver-facing (non-admin) screen: sign-in, email verification, the five-tab home (Vitals, Trends, Alerts, Device, Profile), and the fall countdown dialog. Visitor mode: **Operate**. The admin console (`lib/Admin section/`) is out of scope and must render exactly as before.

## Audience, job, task
Family and professional caregivers of mixed ages, each watching one wristband wearer on an Android phone. The job has three parts:
- know within a glance whether the wearer is OK;
- respond to a fall within seconds;
- review readings, alerts and wristband health.

## Constraints (user-confirmed 2026-09-18)
- This is a UI/UX refresh only: no functional or data-flow changes.
- Purple stays the main color, regraded. The four themes stay: purple plus three new hues replacing Haiti, Clear Sky and Ruby Bloom.
- Technical labels may be rewritten in plain language, keeping the same meaning and adding no new claims.
- The "Connected to Device" chip text stays exactly as it is.
- Android only. No overflow on phones down to 320dp or at large system font scales.

## Direction contract
THESIS: The phone is the call light over one person's door: unlit when all is well, lit only when something needs the caregiver. It refuses the category default of pastel metric tiles, glass cards and gradient-violet chrome.

OWN-WORLD:
- **Surfaces:** matte enamel plates on a wall tinted with the ward's hue; in dark mode, a night corridor.
- **Lamps:** milky lens lamps that light green (in range), amber (out of range) or red (fall), never decoratively.
- **Purple:** amethyst #6941A1, used only for wayfinding: the ward band (a signage stripe across the top of every tab), section headers, the navigation lens and primary actions.
- **Type:** Atkinson Hyperlegible Next for text; Atkinson Hyperlegible Mono for live figures.
- **Never:** gradient fills on surfaces, blur, glow halos or glass.

STORY: The caregiver glances at the app, sees the dome unlit and "All clear", reads two figures against their drawn safe ranges, and leaves. When a fall lights the dome, they call the wearer or mark them safe with one tap, from any tab.

FIRST VIEWPORT:
- **Top bar:** the head of the ward band, in solid ward color with the page title in white. An inverted zone tab carrying the mark (Profile shortcut) and log out sit on it. The band continues about 96dp behind the first plate, which overlaps its edge.
- **Status:** the "Connected to Device" plate chip, then the status door plate: dome lamp, state in headline type, update time in Mono.
- **Readouts:** heart-rate and blood-oxygen plates side by side, each with a range scale; a full-width motion plate below.
- **Navigation:** docked Material navigation bar; the Alerts lamp lights during a fall.
- **During a fall:** the door plate becomes the emergency, with a red breathing dome and "Call patient" (red) and "Mark as safe" (green) stacked full width.

FORM: Call Light, from hospital nurse-call systems and ward wayfinding. It was #3 of 7 grounded directions (the assigned roll). Seed key 914ea548.

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance

## Raises kept from declined challengers
- **Dance-notation score:** every mark encodes a value. Lamp state, band width and marker position are data, never decoration.
- **Vertical video feed:** during a fall the emergency owns the screen, with its two actions stacked within thumb reach.
- **Gravity-rain garden:** each color has one cause. Purple orients; red means only a fall; amber only out of range; green only in range.
- **Paper-crane sequence:** the fall response reads as steps (detected, countdown, call), with the current step lit.
- **Live text render:** one tonal ramp is the whole scale. Every surface and text tone is a step of the same hue-tinted neutral.

## Signature interaction and motion grammar
The lamp ritual:
- A fall lights the dome red, and it breathes on a 1.6s cycle.
- The Alerts tab lamp lights from any tab.
- The countdown ring drains second by second.
- "Mark as safe" fades the lamp out over 240ms.

Other motion:
- Tabs change with a Material fade-through.
- Changing figures crossfade.
- Nothing else moves.
- The system "Remove animations" setting turns the breathing and transitions into instant, steady states.

## Themes (ward colors)
Purple (default, id `violet`), Clinic blue (`blue`), Scrubs teal (`teal`), Graphite (`graphite`). Each ships in light and dark from one tonal ramp. Legacy ids map to the nearest theme: `sky`→blue, `haiti`→graphite, `ruby` and unknown→purple.

## Revisions
- 2026-09-18 (user request): the ward color was invisible in light mode. Added the ward band, tinted light walls with the ward hue, and set section headers in the ward color. The ward color still never signals status.
- 2026-09-18 (user request): Alerts simplified to "Needs attention" / "Acknowledged" plates. Each row is a short headline plus its reading instead of the stored sentence, and a padded, right-aligned Acknowledge button.

## Unresolved
- The launcher icon still carries the old violet; changing a raster asset needs the user's go-ahead.

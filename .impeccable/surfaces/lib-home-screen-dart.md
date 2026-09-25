---
version: 1
slug: "lib-home-screen-dart"
primary_target: "lib/home_screen.dart"
related_targets: ["lib/auth_screen.dart","lib/email_verification_screen.dart","lib/profile_screen.dart","lib/theme/palette.dart"]
---

# Caregiver app surface brief

## Scope
Every caregiver-facing (non-admin) screen: sign-in, email verification, the holding and launch screens, the five-tab home (Vitals, Trends, Alerts, Device, Profile), and the fall countdown dialog. Visitor mode: **Operate**. The admin console (`lib/Admin section/`, `app_theme.dart`, `floating_nav_bar.dart`, `_adminTheme` in `main.dart`) is out of scope and must render exactly as before (owner, 2026-09-24).

## Audience, job, task
Family and professional caregivers of mixed ages, each watching one wristband wearer on an Android phone, several times a day and sometimes at night after an alert. The job:
- know within a glance whether the wearer is OK;
- respond to a fall within seconds;
- review readings, alerts and wristband health.

## Constraints (owner, 2026-09-24)
- Complete visual redesign; no change to functionality, business logic, Firebase calls, routes or data models.
- Palette open: the old indigo/teal/rose/graphite wards may be replaced. The Profile colour picker keeps four choices and stored ids keep resolving.
- Faces from Google Fonts, bundled in `assets/fonts` (not fetched at runtime).
- Must have: intentional light and dark; vitals readable at a glance; fl_chart styled to the theme; subtle motion (page transitions, value changes, button feedback); WCAG AA, 48dp targets, text that scales.
- Avoid: default Material purple/blue, generic gradients, plain white cards everywhere, emoji icons, clutter.
- "Connected to Device" keeps its exact wording.

## Direction contract
THESIS: The phone is the wristband's home base station: a moulded appliance face where raised keys are what you press, recessed windows are what you read, and one red key is the only way to call. It refuses the category's white metric cards on a tinted page.

OWN-WORLD: Matte moulded polymer: porcelain body by day, soft-touch charcoal by night. Readings sit in recessed windows with a moulded top shade; every control is a raised key with a lip that sinks when pressed; the selected tab and segment are latched down. Graphite keys, legends in a low-chroma steel (never a stock Material blue), alarm red for the call key only, green/amber/red status. Dialogs are plain face panels over a scrim: lips belong to keys only. Rubik legends and figures, Public Sans text. No drop shadows, no gradients, no cards floating on the page.

STORY: The caregiver glances at the status ring, reads "All clear" and two figures in their windows, and leaves. When the ring breaks red, it has become the Call key; one press calls the wearer, "Mark as safe" sits right under it.

FIRST VIEWPORT: The brand plaque, the page title and a small round Log out key (an existing entry point, kept under the owner's no-functional-change rule) on the body, above an engraved seam. A 148dp status ring (the MediWrist mark's ring, drawn in the status colour, pulse inside) centred under it, headline and supporting line beneath, the connection legend and update time as a footer rule. Two recessed windows, heart rate and blood oxygen, at 56sp side by side, each with a small raised Trend key; motion in a full-width window. Docked nav of legends with the current tab latched.

FORM: Base Station, from home care-alarm base units and help-button pendants. #4 of 7 grounded directions (the assigned roll). Seed key b75132a5.

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance

## Raises kept from declined challengers
- **Deployable sheet:** a reading's window unfolds into its trend in one continuous motion.
- **Select rail:** state is a mark, not only a colour: the ring is whole (clear), notched (out of range), broken (fall), dashed with a flat line (waiting).
- **Dark console:** destructive actions stand alone: Log out and Delete account sit apart, Delete outlined until pressed.
- **Deep dive:** every number is an instrument figure, every word beside it a quiet note.
- **Datamatics:** under Remove animations the app holds one still, high-contrast frame.

## Signature interaction and motion grammar
- **Key press:** every key's face sinks 2dp onto its lip while held and springs back (Material buttons included).
- **Status ring:** a state change redraws the ring's mark (whole, notched, broken, dashed) over 320ms; nothing loops, even during a fall.
- **Figures:** only the digits that change roll (old out, new in, 220ms). A value never counts through numbers that weren't measured.
- **Tabs:** shared-axis slide in the direction of travel; tapping a reading window opens its trend with the same slide.
- **Remove animations:** every one of these becomes an instant cut.

## Themes (Profile colour picker)
Four colourways. Graphite (the default) is untinted porcelain by day and charcoal by night, with graphite keys and steel legends. Indigo, Teal and Rose tint the body in their own hue, because the owner asked on 2026-09-24 to "make the theme color more present on the background"; windows, keys and text stay one neutral ramp in all four. Stored ids `graphite | indigo | teal | rose` keep resolving; retired ids map to Graphite.

Accent note (finish review, 2026-09-24): the reviewer asked for a teal-leaning petrol accent. Not taken: the owner recorded on 2026-09-21 that teal cannot lead because it neighbours the safe green, and a test pins the default accent more than 60° from every status hue. The Material-blue reading was fixed by dropping the accent's chroma to a steel instead.

## Unresolved
- The launcher icon still carries the old violet; changing a raster asset needs the owner's go-ahead.

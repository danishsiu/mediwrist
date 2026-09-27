---
name: MediWrist
description: Caregiver app for a fall-detecting wristband, built as a hospital call light that stays unlit until something needs the caregiver.
colors:
  amethyst-zone: "#6941A1"
  amethyst-deep: "#512E80"
  on-zone: "#FFFFFF"
  amethyst-lens: "#EAE1FE"
  on-lens: "#3F2365"
  amethyst-wall: "#F7F6FA"
  amethyst-band: "#E6DEF5"
  on-band: "#3F2365"
  enamel-plate: "#FEFDFF"
  sunk-well: "#EDEAF2"
  hairline: "#DDD9E4"
  control-edge: "#837C90"
  lens-milk: "#E6E2EE"
  ink: "#201B2B"
  ink-soft: "#50495C"
  ink-faint: "#645E70"
  night-wall: "#121015"
  night-plate: "#1B191F"
  night-sunk: "#25232B"
  night-hairline: "#333039"
  night-edge: "#777182"
  night-lens-milk: "#3A3741"
  night-ink: "#EAE8EE"
  night-ink-soft: "#BCB8C5"
  night-ink-faint: "#A09CA9"
  night-amethyst-zone: "#C2A8F1"
  night-on-zone: "#2B1845"
  night-amethyst-lens: "#3D3054"
  night-on-lens: "#E9DEFF"
  night-amethyst-band: "#37284F"
  clinic-blue-zone: "#155AA7"
  scrubs-teal-zone: "#00696E"
  graphite-zone: "#535B6B"
  safe-lamp: "#2C9E58"
  safe-ink: "#1B6C3A"
  safe-wash: "#E4F9E9"
  warn-lamp: "#F2AB35"
  warn-ink: "#8D5416"
  warn-wash: "#FFF3DA"
  danger-lamp: "#CC2E2C"
  danger-ink: "#A32321"
  danger-wash: "#FFECEB"
  danger-fill: "#C22826"
  night-safe-lamp: "#5EC57F"
  night-safe-ink: "#98DEAA"
  night-safe-wash: "#132819"
  night-warn-lamp: "#F2B54A"
  night-warn-ink: "#F1CC7E"
  night-warn-wash: "#2F220C"
  night-danger-lamp: "#ED615C"
  night-danger-ink: "#FDB1AA"
  night-danger-wash: "#3B1917"
  night-danger-fill: "#CA3732"
typography:
  headline-status:
    fontFamily: "Atkinson Hyperlegible Next, sans-serif"
    fontSize: "28px"
    fontWeight: 800
    lineHeight: "34px"
    letterSpacing: "-0.4px"
  headline-dialog:
    fontFamily: "Atkinson Hyperlegible Next, sans-serif"
    fontSize: "24px"
    fontWeight: 800
    lineHeight: "30px"
    letterSpacing: "-0.3px"
  title-bar:
    fontFamily: "Atkinson Hyperlegible Next, sans-serif"
    fontSize: "20px"
    fontWeight: 700
    lineHeight: "26px"
    letterSpacing: "-0.2px"
  title-medium:
    fontFamily: "Atkinson Hyperlegible Next, sans-serif"
    fontSize: "17px"
    fontWeight: 700
    lineHeight: "23px"
  title-small:
    fontFamily: "Atkinson Hyperlegible Next, sans-serif"
    fontSize: "15px"
    fontWeight: 700
    lineHeight: "20px"
  body-large:
    fontFamily: "Atkinson Hyperlegible Next, sans-serif"
    fontSize: "16px"
    fontWeight: 400
    lineHeight: "24px"
  body-medium:
    fontFamily: "Atkinson Hyperlegible Next, sans-serif"
    fontSize: "15px"
    fontWeight: 400
    lineHeight: "22px"
  body-small:
    fontFamily: "Atkinson Hyperlegible Next, sans-serif"
    fontSize: "13.5px"
    fontWeight: 400
    lineHeight: "19px"
  label-large:
    fontFamily: "Atkinson Hyperlegible Next, sans-serif"
    fontSize: "16px"
    fontWeight: 700
    lineHeight: "20px"
  label-medium:
    fontFamily: "Atkinson Hyperlegible Next, sans-serif"
    fontSize: "13px"
    fontWeight: 700
    lineHeight: "16px"
  label-small:
    fontFamily: "Atkinson Hyperlegible Next, sans-serif"
    fontSize: "12px"
    fontWeight: 700
    lineHeight: "16px"
    letterSpacing: "0.2px"
  figure-hero:
    fontFamily: "Atkinson Hyperlegible Mono, monospace"
    fontSize: "44px"
    fontWeight: 600
    lineHeight: 1
    letterSpacing: "-0.035em"
    fontFeature: "\"tnum\""
  figure-countdown:
    fontFamily: "Atkinson Hyperlegible Mono, monospace"
    fontSize: "52px"
    fontWeight: 700
    lineHeight: 1
    letterSpacing: "-0.035em"
    fontFeature: "\"tnum\""
  figure-stamp:
    fontFamily: "Atkinson Hyperlegible Mono, monospace"
    fontSize: "13.5px"
    fontWeight: 500
    lineHeight: 1
    fontFeature: "\"tnum\""
rounded:
  tooltip: "8px"
  control: "14px"
  plate: "18px"
  dialog: "26px"
  pill: "9999px"
spacing:
  hairline-gap: "2px"
  tight: "6px"
  inline: "8px"
  stack: "12px"
  gutter: "16px"
  section: "28px"
  page-bottom: "32px"
components:
  button-primary:
    backgroundColor: "{colors.amethyst-zone}"
    textColor: "{colors.on-zone}"
    typography: "{typography.label-large}"
    rounded: "{rounded.control}"
    padding: "14px 20px"
    height: "52px"
  button-primary-disabled:
    backgroundColor: "{colors.sunk-well}"
    textColor: "{colors.ink-faint}"
    rounded: "{rounded.control}"
  button-outlined:
    backgroundColor: "{colors.enamel-plate}"
    textColor: "{colors.ink}"
    typography: "{typography.label-large}"
    rounded: "{rounded.control}"
    padding: "14px 20px"
    height: "52px"
  button-text:
    textColor: "{colors.amethyst-zone}"
    rounded: "{rounded.control}"
    padding: "10px 12px"
    height: "48px"
  button-call:
    backgroundColor: "{colors.danger-fill}"
    textColor: "{colors.on-zone}"
    typography: "{typography.label-large}"
    rounded: "{rounded.control}"
    padding: "14px 20px"
    height: "52px"
  button-mark-safe:
    backgroundColor: "{colors.safe-wash}"
    textColor: "{colors.safe-ink}"
    typography: "{typography.label-large}"
    rounded: "{rounded.control}"
    padding: "14px 20px"
    height: "52px"
  plate:
    backgroundColor: "{colors.enamel-plate}"
    rounded: "{rounded.plate}"
    padding: "16px"
  status-door-fall:
    backgroundColor: "{colors.danger-wash}"
    textColor: "{colors.danger-ink}"
    typography: "{typography.headline-status}"
    rounded: "{rounded.plate}"
    padding: "22px 20px 20px"
  input-field:
    backgroundColor: "{colors.enamel-plate}"
    textColor: "{colors.ink}"
    typography: "{typography.body-large}"
    rounded: "{rounded.control}"
    padding: "16px"
  navigation-bar:
    backgroundColor: "{colors.enamel-plate}"
    textColor: "{colors.ink-soft}"
    typography: "{typography.label-medium}"
    height: "72px"
  navigation-indicator:
    backgroundColor: "{colors.amethyst-lens}"
    textColor: "{colors.on-lens}"
    rounded: "{rounded.pill}"
  segmented-selected:
    backgroundColor: "{colors.amethyst-lens}"
    textColor: "{colors.on-lens}"
    rounded: "{rounded.pill}"
    height: "48px"
  segmented-unselected:
    backgroundColor: "{colors.enamel-plate}"
    textColor: "{colors.ink-soft}"
    rounded: "{rounded.pill}"
    height: "48px"
  top-bar:
    backgroundColor: "{colors.amethyst-band}"
    textColor: "{colors.on-band}"
    typography: "{typography.title-bar}"
    height: "64px"
  top-bar-night:
    backgroundColor: "{colors.night-amethyst-band}"
    textColor: "{colors.night-on-lens}"
    typography: "{typography.title-bar}"
    height: "64px"
  ward-band-stripe:
    backgroundColor: "{colors.amethyst-band}"
    height: "96px"
  zone-tab:
    backgroundColor: "{colors.amethyst-zone}"
    textColor: "{colors.on-zone}"
    size: "36px"
  section-header:
    textColor: "{colors.amethyst-zone}"
    typography: "{typography.title-small}"
    height: "32px"
  button-acknowledge:
    backgroundColor: "{colors.amethyst-lens}"
    textColor: "{colors.on-lens}"
    typography: "{typography.label-large}"
    rounded: "{rounded.control}"
    padding: "10px 18px"
    height: "44px"
  count-pill:
    backgroundColor: "{colors.sunk-well}"
    textColor: "{colors.ink}"
    rounded: "{rounded.pill}"
    padding: "2px 10px"
  dialog:
    backgroundColor: "{colors.enamel-plate}"
    textColor: "{colors.ink}"
    typography: "{typography.headline-dialog}"
    rounded: "{rounded.dialog}"
  snackbar:
    backgroundColor: "{colors.ink}"
    textColor: "{colors.enamel-plate}"
    rounded: "{rounded.control}"
---

# Design System: MediWrist

## Overview

**Creative North Star: "The Call Light"**

The caregiver's phone is the call light over one person's door in a hospital ward. It stays unlit while all is well and lights only when something needs the caregiver. Every screen is made from matte enamel plates on a near-neutral wall, under a band in the ward's tone, like the signage stripe over a ward entrance. By day the band is a pale ward tone with deep ward ink; by night the wall becomes a night corridor and the band a deep ward tone. In both, the band is a quiet tone step, never a block of full-strength color. A small set of milky lens lamps (green, amber, red) carries every status signal in the app, and the ward color (amethyst by default) only shows the way. It paints the ward band (status bar, top bar and a stripe behind the first plate), section headers, the navigation lens and primary actions. It never reports status.

The system is quiet on purpose. A normal glance shows an unlit dome with "All clear", two readings on their drawn safe ranges, and nothing moving. Density is moderate: one 16px gutter, 12px between plates, 28px between groups. Readings are set in a monospaced cut of the same hyperlegible family, so digits keep their width when values change. During a fall, the status plate takes over as the emergency: red wash, a breathing red dome, and two full-width responses stacked within thumb reach.

The build rejects the category default of pastel metric tiles, glass cards and gradient-violet chrome. Surfaces are opaque and flat-colored. Depth comes from steps on one hue-tinted neutral ramp, plus a faint ink-tinted shadow in light mode only.

**Key Characteristics:**
- One hue-tinted neutral ramp paints every surface and text tone (wall, plate, sunk well, hairline; ink, ink-soft, ink-faint).
- The ward band heads every tab: status bar, top bar and a 96px stripe that the first plate overlaps.
- The ward color orients and never signals. Lamps signal and never decorate.
- Lamp colors are identical across all four ward colors, so an alert never changes meaning with the theme.
- Atkinson Hyperlegible Next for text, Atkinson Hyperlegible Mono for every live figure, countdown, timestamp and chart axis.
- Light and dark are separate treatments of one ramp: shadowed plates by day, tone-stepped plates by night.
- Motion belongs to the lamps. Everything else is still, a short cross-fade, or a loading outline breathing on the lamp's cycle. The two brand moments are the exceptions: the sign-in trace draws in once, and the launch sequence builds the logo. All of it honors Android's "Remove animations".

## Colors

A hue-tinted neutral ramp with one wayfinding hue, carried at region scale by the ward band, and three status lamps that never change.

### Primary
- **Amethyst Zone** (amethyst-zone): the ward color of the default Purple theme, at full strength. It fills the zone tab (the brand tile in the top bar) by day, and colors section headers and alert group titles, primary filled buttons, the focused-field outline, switch tracks when on, text buttons, progress indicators and the text cursor. It is not used for status, charts or decoration.
- **Amethyst Deep** (amethyst-deep): the pressed/tertiary step of the zone. Use it rarely.
- **Amethyst Lens** (amethyst-lens) with **On Lens** (on-lens): the tonal container used for the navigation indicator, the selected segment of a segmented button and a selected theme choice. In dark mode the zone lifts to a pale tint (night-amethyst-zone) with dark text on it (night-on-zone), so it still reads as the brand.
- **Amethyst Band** (amethyst-band) with **On Band** (on-band): the band by day, a pale ward tone with deep ward ink for the title, icons and status-bar icons. It replaced a full-strength zone band, which turned the top of every tab into a block of saturated color: the stock app-template look.
- **Night Amethyst Band** (night-amethyst-band): the band in dark mode. It is a deep ward tone rather than the lifted zone, so the night corridor stays calm, and its title and icons use night-on-lens.

### Secondary
- **Ward alternatives**: Clinic blue (clinic-blue-zone), Scrubs teal (scrubs-teal-zone) and Graphite (graphite-zone). Each is a full ward, meaning its own neutral ramp plus zone, lens, band and ink steps, in light and dark (see `lib/theme_palette.dart`). The caregiver picks one in Profile, Appearance. They fill exactly the roles Amethyst fills and nothing else. In light mode each band is a pale ward tone with the ward's deep ink on it. In dark mode it is a deep ward tone with the ward's on-lens. The picker order is Purple, Clinic blue, Scrubs teal, Graphite. Retired ids map sky to blue, haiti to graphite, and ruby or unknown to purple.

### Tertiary (status lamps)
- **Safe Lamp** (safe-lamp): a reading in its range. Used for the lit lamp, the safe band stroke on range scales, and the presence light inside an unlit dome. **Safe Ink** (safe-ink) is the text beside it ("In safe range"). **Safe Wash** (safe-wash) fills the safe band on range scales and the "Mark as safe" button.
- **Warn Lamp** (warn-lamp): a reading out of its range. It is too pale to stand alone on white, so a warn lamp always carries a 1px warn-ink ring and warn-ink text beside it.
- **Danger Lamp** (danger-lamp): a fall, and only a fall. Used for the lit dome, the Alerts badge, the countdown ring, step lamps and error borders. **Danger Ink** (danger-ink) is for headlines and text. **Danger Wash** (danger-wash) is the emergency plate ground and the countdown track. **Danger Fill** (danger-fill) is the "Call patient" / "Call now" button and error snackbars, always with white text.
- Dark mode uses the night-* lamp steps, which are lifted so they read as lit rather than muddy.

### Neutral
- **Amethyst Wall** (amethyst-wall / night-wall): the scaffold ground under every screen, below the ward band. Walls are near-neutral in both modes, carrying only a whisper of the ward's hue. The band carries the ward, not the wall.
- **Enamel Plate** (enamel-plate / night-plate): cards, the navigation bar, dialogs, input fills, unselected segments.
- **Sunk Well** (sunk-well / night-sunk): recessed tracks for range scales, off switches, disabled button fills.
- **Hairline** (hairline / night-hairline): plate edges, dividers, the navigation bar's top rule. It is decorative and never the only boundary of a control.
- **Control Edge** (control-edge / night-edge): the outline of anything you can type into or toggle. It clears 3:1 against plate and sunk well.
- **Lens Milk** (lens-milk / night-lens-milk): the milky acrylic of an unlit lamp and of the dome's rim.
- **Ink / Ink Soft / Ink Faint**: primary text, secondary text and icons, and tertiary text (captions, axis labels, units).

### Named Rules
**The One Cause Rule.** Each color has one cause. The ward color orients. Green means in range, amber means out of range, and red means a fall. Nothing else is red or green. A red brand theme (Ruby) was retired because it sat too close to the danger lamp.

**The Constant Lamp Rule.** Lamp, wash, ink and fill values depend only on brightness, never on the ward color. `test/theme_contrast_test.dart` enforces this.

**The Signage Rule.** The ward band and section headers are the ward color at region scale: orientation, never status. The band never changes color, depth or motion because of a reading or a fall. The lamps and the status door carry that. `test/theme_contrast_test.dart` pins on-band contrast for every ward in both modes, and that the band stays a visible step from the wall and the plates.

**The Ramp Rule.** Every surface and text tone is a step of the ward's own tinted neutral. Retune values against the contrast test (WCAG AA: 4.5:1 text, 3:1 graphics and control outlines), not by eye.

## Typography

**Display Font:** Atkinson Hyperlegible Next (bundled in `assets/fonts`, weights 400 to 800)
**Body Font:** Atkinson Hyperlegible Next
**Label/Mono Font:** Atkinson Hyperlegible Mono (bundled, weights 400 to 700), for measurements only

**Character:** One family designed for low-vision readers, with distinct Il1, O0 and rn/m, set heavy for headings and plain for prose. Its monospaced cut gives readings the steady look of an instrument readout.

### Hierarchy
- **Headline, status** (800, 28px/34px, -0.4px): the status-door state ("All clear", "Fall detected"), colored ink, warn-ink or danger-ink by state.
- **Headline, dialog** (800, 24px/30px, -0.3px): dialog titles and the countdown's "Fall detected".
- **Title, bar** (700, 20px/26px, -0.2px): the page title in the top bar, in on-band.
- **Title medium / small** (700, 17px/23px and 15px/20px): plate titles, motion values, section headers and alert group titles (small, in the ward zone, sentence case), open-alert headlines (medium).
- **Body large / medium / small** (400, 16/24, 15/22, 13.5/19): list-tile titles (large at 600), explanations (medium, ink-soft), captions and range notes (small, ink-faint).
- **Label large / medium / small** (700, 16/20, 13/16, 12/16 at +0.2px): button text, status words beside lamps and nav labels (medium; nav selected is 800, unselected 600), and countdown step labels (small).
- **Figures** (Mono, tabular): hero readings at 44px/600, countdown seconds at 52px/700, battery at 28px, trend stats at 22px, alert readings at 17px/600 (digits only, as the unit stays in Next), the alert count at 14px/600, and bare clock times (the Vitals "Updated" time, set after the word in the text face) and chart axes at 11 to 15px/500. A time written with words ("Today, 9:14 PM" on Alerts and Device) is set in the text face. Tracking tightens by -0.035em at 28px and above, and is 0 below that.

### Named Rules
**The Role Rule.** Screens pick a role from `careTextTheme`. They don't pick a size by hand. Any number that a device measured, and any bare clock time, is set with `Care.figure`; everything else, including times written with words, uses Next.

**The Sentence Case Rule.** Every heading, label and group header is sentence case, at normal or tight tracking. The system has no uppercase labels.

## Layout

Single column, phone first, Android only. Every tab body scrolls inside `Care.page`: 16px gutters, 8px top, 32px bottom. Behind it, `WardBackdrop` continues the band as a 96px stripe. With only 8px of top padding, the first plate of every tab overlaps the band's lower edge, and the wall shows below it. The stripe shrinks by the tab's own vertical scroll offset and returns to full depth on a tab change. It sits behind the tab switcher, so tabs cross-fade over a steady band. Plates in a stack are 12px apart, and groups under a section header are 28px apart. Section headers sit 8px above their plate, with a 32px minimum height. The rhythm is built on 4px, and 2px, 6px and 10px steps appear inside plates.

The two readout plates (heart rate, blood oxygen) sit side by side only while the available width divided by the text scale is at least 300. Otherwise they stack rather than shrink. Segmented controls never break a label across lines: their icons drop first when space is tight, and past that Profile's light/dark choice becomes a list and Trends' metric switch stacks vertically. The theme grid switches from two columns to one below 280 by the same scale-aware test, and `test/caregiver_layout_test.dart` checks that every choice label stays on one line. Figures inside fixed instruments (readouts, the countdown ring) scale down with `FittedBox` rather than clip. The countdown dialog is capped at 420px wide, and its two actions are pinned below a scrollable body so they never scroll out of reach. `test/caregiver_layout_test.dart` pins no-overflow for every tab and for the countdown dialog, on phones down to 320dp and at large font scales.

The top bar is 64px tall and the docked navigation bar is 72px. All touch targets are at least 48px, and filled and outlined buttons are 52px.

## Elevation & Depth

Plates are flat and opaque. They are lifted by tone first and by shadow only in light mode. Light mode gives each plate a short contact shadow plus a soft ambient one, both tinted from ink at 5% alpha, so the lift reads as shade rather than smudge. Dark mode uses no plate shadow: plates sit one tone step above the night wall and are edged by the hairline. Material's tonal surface tint is disabled everywhere. The top bar is the head of the ward band. At rest it runs flush into the stripe below as one continuous band, and it gains a shade only when plates scroll under it. Dialogs are the only raised layer.

### Shadow Vocabulary
- **Plate lift, light only** (`0 1px 2px rgba(ink,0.05), 0 6px 16px rgba(ink,0.05)`): every plate and the status door. In dark mode the value is `none`.
- **Scrolled-under bar** (Material elevation 2, black at 30% in light and 60% in dark): the top bar only, and only while content is beneath it.
- **Dialog** (Material elevation 6, black at 25% in light and 60% in dark): dialogs, including the fall countdown.

### Named Rules
**The Lit-From-Within Rule.** A lit lamp carries its light inside the lens: an inner radial brightening and a white glint. No halo, glow or blur spills onto the plate or wall. Breathing brightens and dims the core.

**The Opaque Plate Rule.** No blur, no translucency, no glass. Depth is a tone step on the ramp.

## Shapes

Softened rectangles in three sizes plus pills. Plates use an 18px radius, controls (buttons, fields, snackbars, list-tile ink) use 14px, and dialogs use 26px. Segmented buttons and the navigation indicator are stadium pills. The zone tab's radius is 28% of its size (36px tile). Lamps are perfect circles, and range scales are 8px tracks with fully rounded ends. The status dome is a half-ellipse (46% as tall as it is wide) on a rounded fitting bar. Plates never nest. A multi-row plate (Device status, Profile details) divides its rows with hairlines instead of holding inner cards.

## Components

### Buttons
Plain and definite: flat fills, no elevation, no glow.
- **Shape:** gently rounded (14px), 52px tall, 20px by 14px padding, label-large text.
- **Primary:** amethyst zone fill with white text ("Refresh status", sign-in). Pressed overlay is on-zone at 12%, and focus or hover at 8%.
- **Disabled:** sunk-well fill with ink-faint text.
- **Outlined:** ink text on a control-edge outline, which becomes hairline when disabled.
- **Text:** zone-colored at 15px, 48px minimum height.
- **Emergency pair:** "Call patient" / "Call now" uses the danger fill with white text and a phone icon. "Mark as safe" uses the safe wash with safe-ink text, a safe-lamp outline at 70% and a check-circle icon. They are always stacked full width with 10px between them, and each shows its own inline spinner ("Calling…", "Clearing…") while busy.

### Chips
- **Connection chip:** a plate-colored, softly rounded box (14px control radius, hairline edge, 12px by 8px padding) holding a 9px safe lamp and label-medium ink text. Its text, "Connected to Device", is fixed at the caregiver's request.

### Cards / Containers
- **Corner Style:** 18px (plate).
- **Background:** enamel plate. The status door switches to danger wash during a fall, with a danger edge at 45%, and animates over 240ms.
- **Shadow Strategy:** plate lift in light mode, none in dark (see Elevation & Depth).
- **Border:** 1px hairline.
- **Internal Padding:** 16px by default, 20 to 22px on the status door, 24 to 28px on empty notices.
- **Loading notice:** a plate holding a sunk-well outline of what is coming (lamp-and-line rows for alerts, the wristband and the profile; caption, plot and three figures for trends). The outline breathes between 45% and full opacity on the lamp's 1.6s cycle and holds still with animations removed. It is never a spinner, which reads as something stuck, and never an empty notice, so a slow connection doesn't read as "no alerts". It sits on a plate so it reads the same over the band as on the wall. Between sign-in and the first tab, the holding screen shows the brand tile, "Opening MediWrist…" and a slim zone progress bar.

### Inputs / Fields
- **Style:** plate fill, 1px control-edge outline, 14px radius, 16px padding, body-medium label.
- **Focus:** a 2px zone outline, with the floating label turning zone at weight 700.
- **Error / Disabled:** a danger outline (2px when focused) with danger-ink helper text at body-small. Disabled uses a hairline outline.

### Navigation
- **Top bar:** painted in the band, with the title, icons and status-bar icons in on-band (status icons follow the band's lightness: dark by day, light by night). The zone tab is a 36px tile inside a 48px target: the solid ward-color brand tile with an on-zone mark by day, and inverted to an on-band tile with the mark in the band color by night. It opens Profile. It is followed by the page title (title-bar, cross-fading over 200ms) and a log-out icon button. The tab body never repeats the page title.
- **Ward band stripe:** the band continued as a 96px stripe behind the first plate (see Layout).
- **Navigation bar:** a docked Material bar on a plate with a hairline top rule, 72px tall, five destinations (Vitals, Trends, Alerts, Device, Profile). Labels always show. The selected item uses a stadium indicator in amethyst lens, on-lens icon and ink label at 800, and unselected items use ink-soft at 600. Selected tabs switch to filled icons.
- **Alerts lamp:** a 10px danger badge on the Alerts icon lights during a fall from any tab, with a semantic label.
- **Tab change:** Material fade-through, 300ms in with emphasized decelerate from 0.98 scale, 120ms out. Only the visible tab is built.

### Sign in with Google
- **Placement:** below "Sign in", on the sign-in form only, never on "Create account", because Google can't create a MediWrist account. An "or" rule separates the two: the word in body-small, between hairlines.
- **Button:** Google's neutral style. It's a 52px outlined control in plate fill with the control edge, the official four-color "G" at 20px (`GoogleLogo`, drawn from Google's path data, never recolored) and "Sign in with Google" in Roboto Medium, as Google's branding guidelines ask. While working, the label reads "Signing in…".
- **Turned away:** an unregistered Google account comes back to this screen with an explanation in an error snackbar. It never sees any of the app.

### Brand moments (sign-in and launch only)
These two moments sit outside the caregiver's working screens, and nothing like them appears inside the app.
- **Sign-in wall** (`LoginWall`, `LoginPulseHeader` in `lib/care_brand.dart`), a quiet two-channel bedside monitor:
  - **Heart channel:** a heartbeat trace (P wave, QRS spike, T wave) runs the full width of the wall through the brand tile, as if the pulse in the mark carries on across the room.
  - **Oxygen channel:** a blood-oxygen pulse wave (steep rise, rounded crest, dicrotic notch, slow run-off) runs through the free wall below the form. Each oxygen pulse rises 14px after its heartbeat's R spike, the pulse-transit delay a real monitor shows.
  - **Writing in:** each channel writes itself in once, left to right, with a small writing point at its head: the heart over 1.4s, the oxygen a beat later.
  - **Tones:** both are engraved in the wall's own ramp (control edge at 45–70%), never the ward color, which only orients.
  - **Space:** `LoginWall` lays out the form itself and draws the oxygen channel only where free wall holds it, centered there. On a short screen, or with the keyboard up, it steps aside rather than run behind a link.
- **Launch sequence** (`CareLaunchSequence`), played between sign-in and the first screen while the account's role is checked:
  - **Drawing (1.1s):** the mark alone, 88px in the ward zone on the wall. The ring draws clockwise from twelve o'clock, then the pulse traces through it. There's no tile and no wordmark.
  - **Waiting:** if the check is still running, the pulse dims and a bright stretch sweeps along it like a bedside monitor.
  - **Hand-off:** the app is built beneath the mark as soon as the role is known, so its first build, streams and saved theme all land while it's hidden. The mark then lifts toward the viewer (scale to 1.14, fading after a short hold) and reveals the app, which settles from 0.97, over 650ms. Only cached layers move, so the hand-off stays smooth. The covered app takes no taps and is hidden from screen readers until it's revealed, and the mark keeps the palette it started in.
  - **Timing:** the app never arrives mid-drawing. With animations removed, the finished mark holds and hands over the moment the app is ready.
  - **Easing:** the launch uses the settle curve, cubic-bezier(0.32, 0.72, 0, 1). The sign-in channels use a writing curve, cubic-bezier(0.45, 0.05, 0.25, 1).

### Status Dome (signature)
The call light. It is an unlit milky acrylic half-dome (plate-to-lens-milk radial) with a specular glint and a fitting bar. A small green presence light shows when readings are in range. It lights amber when a reading is out of range. During a fall it lights red and breathes on a 1.6s cycle. It sits at 132px on the status door, 104px in the countdown dialog and 84px in empty notices, where it stays unlit.

### Lamp and Lamp Bank
A small circular lens (9 to 18px). Unlit it is lens-milk with a hairline ring. Lit it is a solid lamp color with a white glint (55% alpha in light, 35% in dark), and a warn lamp adds a warn-ink ring. Lamps change color over 240ms (ease-out). Only a danger lamp may breathe. It sits beside every reading's title and in the motion and signal rows. The battery gauge is five 18px lamps, one per fifth of charge.

### Range Scale
A reading placed on its scale: an 8px sunk-well track, the safe range as a safe-wash band with a safe-lamp stroke, and the reading as a 7px lamp marker with a plate collar. Band position, band width and marker position are all data, and the semantic label speaks the reading and its range. On Trends the same grammar becomes a safe-wash band behind an ink line, with out-of-range points as warn lamps.

### Alerts
Read like a nurse-call log: one plate per group, rows divided by hairlines.
- **Order:** a live-fall plate comes first when a fall is active. It has a danger wash, a breathing 14px danger lamp, "Fall detected" in title-large danger ink, the line "The wristband detected a possible fall." and the emergency pair. Then come "Needs attention" and "Acknowledged". When nothing is open but history exists, a "Nothing needs your attention" plate leads.
- **Group header:** sits inside the plate, with the title in title-small zone. Open alerts add a count pill (Mono 14px/600 on sunk well).
- **Open row:** a 12px lamp (danger or warn by alert type) and a title-medium headline from `AlertSummary` ("Heart rate high"). Below it, the reading (digits in the figure face, unit in body text) is joined by a dot to its range ("safe range 50–120"), then the time in body-small. A right-aligned Acknowledge button (lens fill, on-lens text, check icon, 44px tall) closes the row, all inside 16px row padding.
- **Clearing the history:** the Acknowledged group's header carries a quiet "Clear" text button (ink-soft, a sweep icon), never red, because red means a fall. It asks first ("Clear acknowledged alerts?"), removes every acknowledged alert from the log in one write and never touches alerts that still need attention. It shows "Clearing…" while working and "Cleared N alerts" when done, and each clear is written to the audit log.
- **Acknowledged row:** an ink-faint check-circle icon and one line in ink-soft at 600 ("Heart rate high · 139 bpm"), with the time below.

### Fall Countdown
A non-dismissible dialog: the dome, "Fall detected" in danger ink, and a three-step track (Detected, Countdown, Calling). In the track, finished steps are checked, the current step is a breathing danger lamp, and later steps are unlit. Below that sits a countdown ring (8px danger stroke on a danger-wash track, draining linearly each second around a 52px Mono figure), the explanation, and the pinned emergency pair.

## Do's and Don'ts

### Do:
- **Do** read every color off the `AppPalette` from `AppThemeScope`. Never hardcode a hex in a caregiver screen. White is allowed only as text on danger fill and as a lamp glint.
- **Do** keep the ward color to wayfinding: the ward band (status bar, top bar, 96px stripe), section headers and group titles, the zone tab, the navigation lens, primary actions, focus and selection.
- **Do** pair every lamp with words ("In safe range", "Fall detected", "Battery level is good"), so status is never carried by color alone.
- **Do** set every reading, countdown, timestamp and axis in Atkinson Hyperlegible Mono with tabular figures, and crossfade changing values (`FigureSwitcher`, 220ms).
- **Do** build screens from plates on the wall under the ward band, with the first plate overlapping the band. Use a 16px gutter, 12px between plates and 28px between groups, with a sentence-case section header above each group.
- **Do** run `test/theme_contrast_test.dart` after touching any tone and `test/caregiver_layout_test.dart` after touching any layout.
- **Do** make every animation collapse to a steady state under Android's "Remove animations" (`Care.reduceMotion`).

### Don't:
- **Don't** put gradient fills, blur, translucency, glass or glow halos on surfaces. The only gradients in the system are inside a lamp lens (the dome's acrylic and its lit core).
- **Don't** carry the sign-in wall's monitor traces into the app. The caregiver's working screens stay plain plates on the wall.
- **Don't** use red, amber or green for anything but a fall, an out-of-range reading and an in-range reading. Don't add a ward color that sits near any of them.
- **Don't** nest plates inside plates. Divide a multi-row plate with hairlines.
- **Don't** give dark mode plate shadows or invert light mode's treatment. Separate night plates by tone.
- **Don't** hide navigation labels or repeat the page title inside a tab body.
- **Don't** tie the ward band to status. It stays the ward color through a fall, and the alert lives in the lamps and the status door.
- **Don't** animate anything except lamps, the countdown ring, tab fade-through, figure crossfades, the loading outline, the two brand moments (the sign-in trace and the launch sequence) and, in the admin console, the page-title roll and the light/dark reveal.
- **Don't** give the admin console a look of its own. Since 2026-09-24 it runs on this same system (`lib/Admin section/admin_kit.dart`): the ward band names the page, plates sit on the wall, lamps carry status, and wide screens add a plate-colored sidebar that holds the account and log out. Its one difference is its color: a fixed #004F94 (`AdminPalettes`), lifted to a pale tint by night, and a top-bar button that flips it between light and dark on each press, the new look spreading out from the button.

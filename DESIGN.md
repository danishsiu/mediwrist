---
name: MediWrist
description: Caregiver app for a fall-detecting wristband, drawn as the wristband's home base station, a moulded appliance where raised keys are pressed and recessed windows are read.
colors:
  porcelain-body: "#EBEBE8"
  window: "#DBDCDB"
  shade: "#BDBFBE"
  glint: "#F8F8F7"
  face: "#FBFBFA"
  lip: "#C1C2C0"
  groove: "#CDCECD"
  hairline: "#C9CAC9"
  edge: "#747776"
  ink: "#1A1C1D"
  ink-soft: "#45484A"
  ink-faint: "#585B5D"
  graphite-key: "#2A2D2F"
  graphite-key-lip: "#101213"
  on-key: "#FFFFFF"
  steel-accent: "#455468"
  steel-wash: "#CFD5DC"
  on-steel-wash: "#26303C"
  charcoal-body: "#171818"
  night-window: "#080909"
  night-shade: "#000000"
  night-glint: "#292A2A"
  night-face: "#2A2B2B"
  night-lip: "#0B0B0B"
  night-groove: "#2D2E2E"
  night-hairline: "#303131"
  night-edge: "#7A7C7D"
  night-ink: "#EAEBEB"
  night-ink-soft: "#B7B9BA"
  night-ink-faint: "#989B9C"
  night-graphite-key: "#DDDFDF"
  night-graphite-key-lip: "#8A8D8E"
  night-on-key: "#151617"
  night-steel-accent: "#AEBDCC"
  night-steel-wash: "#2B323A"
  night-on-steel-wash: "#D8E0E8"
  indigo-body: "#E9EAF3"
  indigo-key: "#2F314E"
  indigo-accent: "#3A3D72"
  indigo-wash: "#DDDEF0"
  night-indigo-body: "#15162A"
  night-indigo-key: "#C9CBEB"
  night-indigo-accent: "#B5B8E6"
  night-indigo-wash: "#2A2C4B"
  teal-body: "#E3EDEF"
  teal-key: "#2E5A63"
  teal-accent: "#2B616D"
  teal-wash: "#D3E6EA"
  night-teal-body: "#0F1C1F"
  night-teal-key: "#BEDCE2"
  night-teal-accent: "#8FC7D2"
  night-teal-wash: "#1A3940"
  rose-body: "#F1E8EC"
  rose-key: "#7C3050"
  rose-accent: "#873457"
  rose-wash: "#F1DBE4"
  night-rose-body: "#1F1418"
  night-rose-key: "#EDC6D6"
  night-rose-accent: "#EBA3C1"
  night-rose-wash: "#4A2234"
  safe: "#238551"
  safe-ink: "#17643A"
  safe-wash: "#D9EFE1"
  safe-lip: "#8CC4A2"
  warn: "#E3A02F"
  warn-ink: "#85500F"
  warn-wash: "#F8ECD3"
  danger: "#C42B22"
  danger-ink: "#A0221B"
  danger-wash: "#F9E1DE"
  danger-key: "#C42B22"
  danger-lip: "#7E170F"
  night-safe: "#5AC486"
  night-safe-ink: "#8FDCAE"
  night-safe-wash: "#13291C"
  night-warn: "#EFB24B"
  night-warn-ink: "#F0CC83"
  night-warn-wash: "#2E220E"
  night-danger: "#EF675D"
  night-danger-ink: "#FBB2AB"
  night-danger-wash: "#3B1917"
  night-danger-key: "#C73A30"
  night-danger-lip: "#6A1812"
typography:
  reading-figure:
    fontFamily: "Rubik"
    fontSize: "56px"
    fontWeight: 500
    lineHeight: 1.05
    letterSpacing: "-0.84px"
    fontFeature: "\"tnum\""
  headline:
    fontFamily: "Rubik"
    fontSize: "28px"
    fontWeight: 600
    lineHeight: 1.21
    letterSpacing: "0"
  headline-critical:
    fontFamily: "Rubik"
    fontSize: "28px"
    fontWeight: 700
    lineHeight: 1.21
    letterSpacing: "0"
  page-title:
    fontFamily: "Rubik"
    fontSize: "24px"
    fontWeight: 600
    lineHeight: 1.25
    letterSpacing: "0"
  headline-small:
    fontFamily: "Rubik"
    fontSize: "22px"
    fontWeight: 600
    lineHeight: 1.27
    letterSpacing: "0"
  window-legend:
    fontFamily: "Rubik"
    fontSize: "16px"
    fontWeight: 500
    lineHeight: 1.31
    letterSpacing: "0"
  value:
    fontFamily: "PublicSans"
    fontSize: "16px"
    fontWeight: 500
    lineHeight: 1.375
    letterSpacing: "0"
  body-large:
    fontFamily: "PublicSans"
    fontSize: "16px"
    fontWeight: 400
    lineHeight: 1.5
    letterSpacing: "0"
  body:
    fontFamily: "PublicSans"
    fontSize: "15px"
    fontWeight: 400
    lineHeight: 1.4
    letterSpacing: "0"
  caption:
    fontFamily: "PublicSans"
    fontSize: "13px"
    fontWeight: 400
    lineHeight: 1.38
    letterSpacing: "0"
  key-legend:
    fontFamily: "Rubik"
    fontSize: "16px"
    fontWeight: 500
    lineHeight: 1.25
    letterSpacing: "0"
  section-legend:
    fontFamily: "Rubik"
    fontSize: "14px"
    fontWeight: 500
    lineHeight: 1.29
    letterSpacing: "0"
  small-print:
    fontFamily: "PublicSans"
    fontSize: "12px"
    fontWeight: 500
    lineHeight: 1.33
    letterSpacing: "0"
  unit:
    fontFamily: "PublicSans"
    fontSize: "15px"
    fontWeight: 500
    lineHeight: 1.2
    letterSpacing: "0"
rounded:
  chip: "14px"
  well: "16px"
  window: "22px"
  panel: "28px"
  stadium: "9999px"
spacing:
  space-1: "4px"
  space-2: "8px"
  space-3: "12px"
  space-4: "16px"
  space-5: "20px"
  space-6: "24px"
  space-8: "32px"
  space-12: "48px"
components:
  key-primary:
    backgroundColor: "{colors.graphite-key}"
    textColor: "{colors.on-key}"
    typography: "{typography.key-legend}"
    rounded: "{rounded.stadium}"
    padding: "12px 22px"
    height: "52px"
  key-face:
    backgroundColor: "{colors.face}"
    textColor: "{colors.ink}"
    typography: "{typography.key-legend}"
    rounded: "{rounded.stadium}"
    padding: "12px 22px"
    height: "52px"
  key-latch:
    backgroundColor: "{colors.steel-wash}"
    textColor: "{colors.on-steel-wash}"
    typography: "{typography.key-legend}"
    rounded: "{rounded.stadium}"
    padding: "10px 18px"
    height: "48px"
  key-danger:
    backgroundColor: "{colors.danger-key}"
    textColor: "{colors.on-key}"
    typography: "{typography.key-legend}"
    rounded: "{rounded.stadium}"
    padding: "12px 22px"
    height: "52px"
  key-safe:
    backgroundColor: "{colors.safe-wash}"
    textColor: "{colors.safe-ink}"
    typography: "{typography.key-legend}"
    rounded: "{rounded.stadium}"
    padding: "12px 22px"
    height: "52px"
  key-outlined-danger:
    backgroundColor: "{colors.porcelain-body}"
    textColor: "{colors.danger-ink}"
    typography: "{typography.key-legend}"
    rounded: "{rounded.stadium}"
    padding: "12px 22px"
    height: "52px"
  key-text:
    textColor: "{colors.steel-accent}"
    typography: "{typography.key-legend}"
    rounded: "{rounded.stadium}"
    padding: "10px 12px"
    height: "48px"
  call-key:
    backgroundColor: "{colors.danger-key}"
    textColor: "{colors.on-key}"
    typography: "{typography.key-legend}"
    rounded: "{rounded.stadium}"
    size: "148px"
  window:
    backgroundColor: "{colors.window}"
    textColor: "{colors.ink}"
    rounded: "{rounded.window}"
    padding: "16px"
  status-panel-check:
    backgroundColor: "{colors.warn-wash}"
    textColor: "{colors.warn-ink}"
    rounded: "{rounded.window}"
    padding: "24px 16px"
  status-panel-fall:
    backgroundColor: "{colors.danger-wash}"
    textColor: "{colors.danger-ink}"
    rounded: "{rounded.window}"
    padding: "24px 16px"
  text-field:
    backgroundColor: "{colors.window}"
    textColor: "{colors.ink}"
    typography: "{typography.body-large}"
    rounded: "{rounded.well}"
    padding: "17px 16px"
  choice-latched:
    backgroundColor: "{colors.steel-wash}"
    textColor: "{colors.on-steel-wash}"
    typography: "{typography.value}"
    rounded: "{rounded.well}"
    height: "52px"
  choice-raised:
    backgroundColor: "{colors.face}"
    textColor: "{colors.ink}"
    typography: "{typography.value}"
    rounded: "{rounded.well}"
    height: "52px"
  nav-bar:
    backgroundColor: "{colors.porcelain-body}"
    textColor: "{colors.ink-soft}"
    typography: "{typography.small-print}"
    height: "76px"
  nav-indicator:
    backgroundColor: "{colors.steel-wash}"
    textColor: "{colors.on-steel-wash}"
    rounded: "{rounded.stadium}"
  top-bar:
    backgroundColor: "{colors.porcelain-body}"
    textColor: "{colors.ink}"
    typography: "{typography.page-title}"
    height: "64px"
  dialog:
    backgroundColor: "{colors.face}"
    textColor: "{colors.ink}"
    typography: "{typography.headline-small}"
    rounded: "{rounded.panel}"
  snackbar:
    backgroundColor: "{colors.ink}"
    textColor: "{colors.face}"
    typography: "{typography.body}"
    rounded: "{rounded.chip}"
---

# Design System: MediWrist

This file describes the caregiver side only. Sizes are Android dp, and type sizes are sp; the frontmatter writes both as `px`. The source of truth is `lib/theme/` (`palette.dart`, `tokens.dart`, `typography.dart`, `molding.dart`, `theme_data.dart`, `components/`). If this file and the code disagree, the code wins.

## Overview

**Creative North Star: "The Base Station"**

The phone is drawn as the wristband's home unit, the kind of moulded appliance that sits on a hall table in a home-care alarm kit. It is matte polymer: porcelain by day, soft-touch charcoal by night. A small set of physical rules carries all the meaning. What you press stands up off the body as a key with a moulded lip, and sinks when held. What you read is recessed into the body as a window with a shaded top edge. What is selected is latched down into a well. There is one red key, and it calls the wearer.

The system is calm and dense enough to read in one glance. A caregiver opens Vitals, sees the status ring whole and green, reads "All clear" and two large figures in their windows, and leaves. When something is wrong the unit changes its shape as well as its colour: the ring notches for a reading out of range and breaks for a fall. During a fall the ring's place is taken by the round Call key, with "Mark as safe" beneath it. Depth comes only from light falling across the moulding. There are no drop shadows, no gradients, no glass and no cards floating on the page.

Four colourways share one body of rules. **Teal is the default and the main colour** (the owner's choice, 2026-10-06; a logo-blue colourway was tried that day and dropped). Graphite is untinted. Teal, Indigo and Rose tint the body in their own hue, but what the caregiver reads (windows, faces, text) and what the status says never change with the theme. (Some tokens below name Graphite as the default; `lib/theme/palette.dart` is the source of truth.)

**Key Characteristics:**
- Raised means press, recessed means read, latched means selected.
- Depth is light across the moulding (a lip under keys, a shade inside windows), never a cast shadow.
- Status is said by a mark, words and colour together, and its colours are the same in every colourway.
- Rubik for everything moulded into the unit (titles, legends, figures); Public Sans for everything written.
- Motion is mechanical and short: keys sink, digits roll, marks redraw, and nothing loops.

## Colors

Matte neutrals carry almost everything. The colourway lives on the body and the keys, and green, amber and red are kept for status alone.

### Primary
- **Graphite Key** (graphite-key): the colourway's primary key by day, used for Sign in, Save, Refresh, the selected switch track and the brand plaque. By night the keys turn pale (night-graphite-key) with dark legends, so they still read as the thing to press on a charcoal body. Indigo, Teal and Rose each supply their own key in the same roles.
- **Steel Legend** (steel-accent by day, night-steel-accent by night): the default colourway's accent. It colours links and text keys, the Trend key's legend, the focus outline, the floating field label, the cursor and progress. It is deliberately low in chroma so that it never reads as a stock Material blue, and it sits more than 60° in hue from every status colour.
- **Steel Wash** (steel-wash with on-steel-wash): the latched well. It fills the current tab's indicator, the chosen segment and theme, and the Acknowledge key.

### Secondary
- **Colourway bodies** (indigo-body, teal-body, rose-body and their night twins): when the caregiver picks a colourway, the body (the page, top bar and nav bar) takes an even tint of its hue. Each colourway also supplies its key, key lip, accent and wash. Nothing else it supplies is read against.

### Tertiary (status)
- **Safe Green** (safe, safe-ink, safe-wash): a reading in range, the connection indicator, and the "Mark as safe" key.
- **Caution Amber** (warn, warn-ink, warn-wash): a reading out of range. Amber is too pale to read on a light window, so any amber that must be read, including the notched ring, the headline and the indicator's bezel, is drawn in warn-ink.
- **Alarm Red** (danger, danger-ink, danger-wash, danger-key, danger-lip): a fall. The red key face is used only for calling the wearer and for deleting the account, and error snackbars share it.

### Neutral
- **Porcelain Body** (porcelain-body) / **Charcoal Body** (charcoal-body): the moulded face every screen is set in, and Graphite's untinted body.
- **Window** (window / night-window): a recess, a step darker than the body. Readings, lists, inputs and the status panel sit in it.
- **Face** (face / night-face) and **Lip** (lip / night-lip): a raised light key and its moulded underside. Dialogs use the face tone too.
- **Shade** and **Glint**: the light across the moulding. Shade is the top edge inside a recess and the dark side of an engraved line. Glint is the catch-light below.
- **Groove** (groove): channels cut into a window, such as the range groove, the ring's track, an off switch and loading outlines.
- **Hairline** (hairline): rules between rows and a dialog's edge. It is decorative and never the only edge of a control.
- **Edge** (edge): the outline of anything typed into or toggled. It clears 3:1 on the body, a window and a face.
- **Ink ramp** (ink, ink-soft, ink-faint): text, supporting lines, captions and units.

### Named Rules
**The Shared Ramp Rule.** A colourway tints the body and supplies the keys and accent. It never tints a window, a face, a lip, a groove or a text tone. Those form one neutral ramp, shared by all four colourways in each brightness, so a reading always sits on the same ground.

**The One Cause Rule.** Each status colour has one cause: green in range, amber out of range, red a fall. They are identical in every colourway. Nothing the caregiver can press uses a status colour, except the two emergency keys whose colour is their meaning.

**The Steel Legend Rule.** The default accent is a low-chroma steel, kept more than 60° in hue from every status colour. It must never drift toward a stock Material blue or toward the safe green.

## Typography

**Display Font:** Rubik (bundled in `assets/fonts`)
**Body Font:** Public Sans (bundled in `assets/fonts`)

**Character:** Rubik's softened corners read like lettering pressed into plastic, so it carries everything moulded into the unit. Public Sans was drawn for public-service forms and stays plain at small sizes, so it carries everything written.

### Hierarchy
- **Reading figure** (Rubik 500, 56, line 1.05, tracking -1.5%, tabular figures): a live reading in its window, and the largest figure in the app. Smaller figures (trend summaries, the countdown, alert readings, counts) use the same figure style at their own size. Under 32 they drop the tracking and open the line height to 1.2.
- **Headline** (Rubik 600, 28/34): the status headline, such as "All clear" or "Heart rate high".
- **Critical headline** (Rubik 700, 28/34): "Fall detected", and the only 700 in the app.
- **Page title** (Rubik 600, 24/30): the tab name in the top bar.
- **Headline small** (Rubik 600, 22/28): dialog titles, the product name on sign-in and the patient's name.
- **Window legend** (Rubik 500, 16/21): a window's name, such as "Heart rate", "Battery" or an open alert.
- **Value** (Public Sans 500, 16/22): written values in profile fields, settings rows and choices.
- **Body large** (Public Sans 400, 16/24): what the caregiver types.
- **Body** (Public Sans 400, 15/21, ink-soft): explanations and supporting lines.
- **Caption** (Public Sans 400, 13/18, ink-faint): ranges, timestamps and field help.
- **Key legend** (Rubik 500, 16/20): the words on keys.
- **Section legend** (Rubik 500, 14/18, ink-soft): the sentence-case legend above a group, and the status words under a reading.
- **Small print** (Public Sans 500, 12/16): chart axes and countdown steps. Nav labels use this size in Rubik, at 600 when selected and 500 otherwise.
- **Unit** (Public Sans 500, 15, ink-faint): "bpm" or "%" on the figure's baseline, as a quiet note.

### Named Rules
**The Moulded and Written Rule.** Rubik is for what the unit says: titles, legends, key legends and figures. Public Sans is for what a person writes or reads at length. Don't swap them.

**The One Heavy Headline Rule.** Weights are 400 to read, 500 for legends, values and figures, and 600 for titles. Only the fall headline is 700. Screens pick a role from the theme; a `copyWith` on a role changes its colour only.

## Layout

Every screen is set on a 16 gutter, with page padding of 8 above and 32 below. Windows stack 12 apart (`stackGap`), and each group sits 24 below the last (`sectionGap`) under its own section legend. Spacing is one 4-step scale (4, 8, 12, 16, 20, 24, 32, 48). Every touch target is at least 48 tall, and filled keys are 52.

The top bar (64 tall) holds the brand plaque and the page title (Log out is in Profile only), above an engraved seam that deepens from 2 to 3 once content scrolls under it. During a fall, tabs that don't lead with the fall panel say "Fall detected" in the bar instead of the page name. The nav bar (76 tall) is docked under a matching seam: five labelled destinations, with labels always visible and the current one latched: the whole destination sits in a steel-wash well with the lamp bar under its label (hand-built, not Material's NavigationBar).

Vitals is the status panel, then heart rate and blood oxygen as two windows side by side (while width ÷ text scale ≥ 300; stacked below that), then motion in a full-width window. Each tab has its own structure: Trends is one chart window, Alerts has one compact window per open alert (headline and reading on one line, the range and Acknowledge on the last) with an acknowledged history below, Device reads battery (with Updated and Refresh in its footer) and signal, and Profile is a profile summary: a "Profile Summary" header with Edit, an identity window (96dp photo in a well with a round camera key, name, age, the phone as a copy chip), then windows titled inside for Emergency Contact, Appearance, Privacy and Account. Every header is Title Case.

Controls reflow rather than truncate. Segmented choices drop their icons below 320 and stack below 240 (both in width ÷ text scale). The colour picker goes to one column below 310. A section legend's key drops under its words at large text. Figures scale down rather than clip. `test/caregiver_layout_test.dart` renders every screen at 320, 360 and 412 wide, at 1.0×, 1.3× and 2.0× text, light and dark, and fails on overflow.

## Elevation & Depth

Nothing casts a shadow. Material elevation, shadow colour and surface tint are zeroed throughout the theme. Depth is the light falling across two moulded shapes. A raised key shows its darker underside: a 2 band in the key's own lip colour, following its curve, below the face. A recessed window shows a shaded top edge 2.5 deep, softened by a hair of blur and following the corners down, with a 1 glint along its lower edge. Engraved rules and traces are a cut line with a glint line 1 below it.

### Shadow Vocabulary
- **Key lip** (a solid band of the key's `lip`/`keyLip`/`dangerLip` colour, 2 deep, under the face): every key at rest. Kept shallow so the moulding reads as texture, not depth. When held, the face sinks 1.5 and leaves 0.5 of lip showing, while the box the key occupies stays put.
- **Window recess** (`shade` inset along the top edge, 2.5 deep with a 1.25 blur, plus a 1 `glint` along the bottom): windows, the latched well, text fields, glyph wells and the count pill. The range groove and holding bar use a shallower 1.5.
- **Engraving** (a `shade` or `hairline` cut with a `glint` line offset 1 below): the top-bar and nav seams, the rule above the status footer, and the sign-in traces.

### Named Rules
**The Raised-Means-Press Rule.** Only what can be pressed stands up. Only what is read or selected is recessed. A window that opens something still reads as a window, and promises its action with a raised key inside it (the Trend key).

**The Lips Belong to Keys Rule.** Dialogs are plain face panels with a hairline edge over a scrim. They have no lip and no shadow, because they aren't keys.

## Shapes

Corners are generous and moulded. Windows are 22, dialogs (panels) 28, wells, text fields and latched choices 16, and snackbars and tooltips 14. Keys, the nav indicator, text keys and the count pill are stadiums. The Call key and glyph wells are round. Brand tiles round in proportion to their size (28% of the side), so a small plaque and a large one read as one shape. Windows never nest. A window with several parts divides them with hairlines that start where the row's words start.

## Components

### Keys
Every button is a key: a raised face with its lip showing, which sinks when held.
- **Shape:** stadium, 52 tall (48 for the latch key), padded 12 × 22.
- **Primary:** the colourway key with its on-key legend: Sign in, Save, Refresh, and confirm in dialogs.
- **Face:** the light face key with an ink legend, the everyday secondary action. Stock outlined and elevated buttons both render as this.
- **Latch:** the steel wash with a lip in the accent at 35%, used for Acknowledge.
- **Safe:** the safe wash with a safe-ink legend and a green edge, used only for "Mark as safe".
- **Danger:** the red key face with a white legend, for calling the wearer and confirming account deletion.
- **Outlined danger:** the body colour with a red edge and danger-ink legend, for Delete account, so the destructive action never looks like the default.
- **Text key:** a legend printed on the body in the accent, with no moulding. Used for Cancel, Edit, Clear and links.
- **Press / Focus:** the face sinks 1.5 onto its lip over 90ms. Pressing overlays the legend colour at 8%, and focus or hover at 6%.

### Status ring and panel (signature)
The status panel is a window holding the ring, a headline and one supporting line, all centred like the face of the unit.
- **Ring:** the MediWrist mark's own ring (148), lit in a moulded groove channel, with the mark's pulse inside. Its mark changes with the state. Clear is a whole green ring. Check is a ring notched at the top, in warn-ink. Fall is six broken arcs in red. Waiting is a ring of fine dots in the edge tone, with a flat line where the pulse was.
- **Tint:** check tints the window amber with a warn edge, and fall tints it red with a danger edge. Waiting and clear keep the plain recess.
- **Footer:** on Vitals, an engraved rule sets off the connection indicator ("Connected to Device", or "Wristband not connected" / "Waiting for the wristband" when real data says so) and "Updated 9:36 AM". The Device battery window uses the same footer for its last report and the Refresh text key.
- **Change:** a new state redraws its mark once, clockwise from the top, over 320ms, and the headline cross-fades. Nothing loops, even during a fall.

### Call key (signature)
The base station's help button: a round red key the size of the ring (148), with a phone glyph and "Call patient". During a fall on Vitals and Alerts it stands where the ring was, so the thing that is wrong and the thing to do about it are the same object. It grows with the caregiver's text size, up to 1.3×, so its legend is never the smallest words on it. "Mark as safe" sits full width beneath it. Where there is no round key (the fall countdown), the red Call key and the green Mark as safe key stack full width.

### Reading window
Each live reading has its own window:
- A legend row: a 22 outlined glyph, and a raised **Trend** key (a face key with a steel legend) when the window opens a trend.
- The window legend, then the figure at 56 with its unit on the baseline. Before the first reading the figure is "--" in ink-faint, with no unit.
- A range groove: a channel cut into the window, 8 tall, with the safe span lit faintly green. The reading sits in it as a raised bead with a status lens, and slides to a new value over 320ms.
- An indicator with the status words in the section legend style, coloured by status, then the range as a caption.

### Figures
Only the digits that change roll. The old digit leaves upward as the new one arrives from below, over 220ms. Digits are matched from the right, so 99 becoming 100 brings in the hundreds on its own. A value never counts through numbers that weren't measured.

### Indicators
A flat lens in the status colour inside a 1 bezel (shade, or warn-ink for amber, or the edge tone when off). It always sits beside words that say the same thing, crossfades over 320ms, and never blinks.

### Windows and rows
- **Corner Style:** 22.
- **Background:** the window tone, or a status wash when tinted.
- **Shadow Strategy:** the recess only (see Elevation & Depth).
- **Border:** none, except a status edge on tinted panels.
- **Internal Padding:** 16.
- **Rows:** a list inside one window, divided by hairlines indented to the words.

### Inputs / Fields
- **Style:** a 16-cornered recess filled with the window tone, with the shaded top edge under a 1 edge outline. Padded 17 × 16.
- **Focus:** a 2 outline in the accent, and the floating label turns accent at 500.
- **Error / Disabled:** a danger outline (2 when focused) with a danger-ink message; a hairline outline when disabled.
- **Switches:** the track is the key colour when on and a groove with an edge outline when off, and the thumb carries a check when on.

### Choices and segments
One option in a set is latched down into a 16 well in the steel wash, with an on-wash legend and a lamp: an 18×3 bar in the legend colour under it, which takes no width. The others are raised face keys 52 tall. Theme swatches add a tick on the chosen option. Segments put their icons first and drop them when room runs short, then stack rather than break a label.

### Navigation
- **Top bar:** described in Layout. The page title is in the page-title role.
- **Nav bar:** the body colour. Destinations are an outlined glyph and a Rubik label, ink-soft at rest. The current tab is latched into a stadium well in the steel wash, with its filled glyph in on-wash and its label in ink at 600. During a fall a red dot on Alerts shows the emergency from every tab.
- **Tabs:** slide along a shared axis in the direction of travel (300ms in, 160ms out). Tapping a reading's Trend key opens Trends on that reading with the same slide. Only the visible tab is built.

### Section legends
A group's name printed on the body above its window, in the section legend style: small, muted and sentence case, one target tall, with an optional key or count pill beside it.

### Feedback
- **Glyph well:** a glyph pressed into a small round well of the body (40). It leads empty notices, alert rows and settings rows. It names a thing in ink-soft, or takes a status wash and ink when it says one.
- **Empty notice:** a window with a glyph well, a window legend and one line saying what will fill the space. No illustration.
- **Loading:** an outline of the coming rows or chart in the groove tone, breathing between 45% and 100% opacity on a 1.6s cycle. Never a spinner, and it holds still under Remove animations.
- **Holding screen:** the brand plaque, "Opening MediWrist…" and a slim bar running in a groove.
- **Snackbar:** a floating ink strip with face text, 14 corners. Errors use the red key colour with white text.
- **Dialogs:** face panels, 28 corners, a hairline edge, and a headline-small title. Actions are a text key (Cancel) and a primary key.

### Brand moments
The logo is the owner's artwork (`MediWristLogo`), shown on its own with no plaque wherever the app shows its mark. The sign-in screen is the owner's "Refined, in one panel" sign-in (2026-10-06): the logo at 64dp, "MediWrist" in Rubik (`headlineMedium`), "Sign in to your caregiver account", then one recessed `MwWindow` holding the two fields (labels above, merged for screen readers; wells in the key face), Forgot password and Sign in; then "or" (engraved rules either side meeting at a small recessed pill), Google and Create account. No heartbeat traces; "Forgot password?" at the smaller legend size (`labelMedium`). By night the panel is a deep teal pane (window blended 60% toward `accentWash`) with darker teal wells and the logo's cyan (`AppPalettes.logoGlow`) as a lit rim along its top edge (`_GlassRim`), the owner's "teal glass edge"; the "or" pill takes the same teal. By day it stays the ordinary window. 48dp fields and keys, 360dp wide. The logo and words rise in once and hold. (Before that it engraved a heartbeat trace through the logo across the body, and a blood-oxygen pulse wave in the free body below the form.) Each writes itself in once and then holds. Between sign-in and the app, the logo writes itself in from left to right and lifts away. Both honour Remove animations. The Google sign-in key sets its label in Roboto 500, as Google's branding requires; it is the only Roboto in the app.

## Do's and Don'ts

### Do:
- **Do** read every colour off the `AppPalette` (`AppThemeScope.of(context)`), and let Material components take theirs from `buildMediWristTheme()`.
- **Do** make anything pressable a key (`MwKeys`, or a stock button that inherits them), and put anything read in an `MwWindow`.
- **Do** say status with a mark and words as well as colour: the ring's shape, the headline, the status words beside an indicator.
- **Do** draw readable amber in warn-ink, never in the amber itself.
- **Do** take every measurement from `Mw` and every text style from a theme role or `MwType.figure`/`MwType.unit`.
- **Do** keep the default accent more than 60° from every status hue, and run `test/theme_contrast_test.dart` after retuning any tone or adding a colourway. Text must clear 4.5:1 and outlines 3:1 on the surface they are actually painted on.
- **Do** pass every duration through `Mw.motion(context, …)`, so under Remove animations each motion becomes an instant cut and a still frame.
- **Do** add new screens and states to `test/caregiver_layout_test.dart`, and keep `test/care_status_test.dart` passing (each state has its own mark and colour, only a fall is red and 700, and a pressed key sinks without changing its box).

### Don't:
- **Don't** cast a shadow, use a gradient, blur or glass, or lay a card on the page. Depth is a lip or a recess.
- **Don't** give a dialog, snackbar or window a lip. Lips belong to keys.
- **Don't** let a colourway tint a window, face or text tone, or change a status colour.
- **Don't** use the red key face for anything but calling the wearer and deleting the account.
- **Don't** loop, pulse or blink anything in the status panel, even during a fall. Loading outlines are the only thing that repeats.
- **Don't** let a figure count through values that weren't measured, or animate a digit that didn't change.
- **Don't** use a spinner for loading content, or an illustration in an empty state.
- **Don't** nest one window inside another.
- **Don't** write a `TextStyle(` outside `lib/theme/`, or set a weight above 700.
- **Don't** apply any of this to the admin console. It runs on the older Call Light system in its own fixed blue (#004F94, `AdminPalettes`), with that system's theme kept admin-only in `lib/Admin section/call_light/`. See AGENTS.md.

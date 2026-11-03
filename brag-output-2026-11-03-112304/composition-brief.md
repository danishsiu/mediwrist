# Hyperframes Composition Brief: MediWrist

## Objective
Create a 30-second seamless loop for MediWrist that plays non-stop on a
screen (the owner's brief), from the brag plan in `brag-plan.md`.

## Output
- Composition directory: `composition/`
- Rendered video: `brag.mp4` (sound replaced by the loop-mastered mix, below)
- Format: landscape — 1920x1080, 30 fps
- Duration: 30.000 s (owner's brief; frame 899 must lead into frame 0)

## Source Material
- Project root: the MediWrist repo (Flutter app + Firebase)
- Primary files read: README.md, PRODUCT.md, DESIGN.md, AGENTS.md,
  lib/home_screen.dart, lib/caregiver/*, lib/background_service.dart,
  lib/notification_service.dart, lib/care_brand.dart, lib/theme/*,
  the test/_render PNGs (.impeccable/review/render/), video/ (style only)
- Product name: MediWrist
- Tagline / strongest claim: "Peace of mind, wherever you are." /
  a 15-second countdown, then an automatic call to the patient's phone
- Key UI to show: Live Vitals "All Clear"; the "Fall Detected" countdown
  dialog running (Call now / Mark as safe, "Calling the patient now.");
  Live Vitals during a fall with the Mark as safe key
- Copy that must appear verbatim:
  - Ask us for a demo: mediwristfyp@gmail.com
  - Wristband in development. App shown with demo data.
  - Peace of mind, wherever you are.

## Creative Direction
- Tone preset: polished
- Creative direction: calm, warm, trustworthy premium health-tech; a loop
- Interpretation: long holds, soft moves, one hard cut into the fall
- Angle, hook, outro: see brag-plan.md
- Avoid: generic SaaS language; abstract filler; a person falling; any
  claim the app doesn't make; half-sentences on their own

## Visual Identity
- Background: `#014052` dark, `#BFDDE4` light
- Text: `#E3EDEF` on dark, `#014052` on light
- Accent: `#08778B`; alarm `#EF675D`
- Display font: Rubik (600), from `assets/fonts`
- Body font: Public Sans (500), from `assets/fonts`
- Visual references: the app's rendered screens (3x, demo data); the
  earlier film's rooms, drawn by their React code (`assets/js/rooms.js`);
  the logo `assets/brand/mediwrist_logo.png`, on its own

## Storyboard
Use the storyboard in `brag-plan.md` as the creative contract.

1. The worry — 4.5 s — "Are they okay?", the two rooms
2. The wristband, the app — 4.5 s — "They wear the wristband.", "You keep the app.", All Clear
3. When it matters — 12.5 s — the real countdown, rings, siren, cutaway, Calling, the parent answers, Mark as safe
4. Calm, end card, back to the start — 8.5 s — tagline, logo, call to action, small print, the rooms again

## Audio
- Audio role: warm bed, ducked under the fall
- Audio arc: bed → steps back 6 dB on the hard cut (siren once, about 2 LU
  over it) → returns with Mark as safe → full under the end card → loops
- Music: `assets/music/mediwrist-loop.wav` (made by `work/music/make-music-loop.py`
  from `happy-beats-business-moves-vol-12-by-ende-dot-app.mp3`)
- Music treatment: data-volume 0.32, volume lane ducking 9.0–19.7 s; no fades
- Music cue guidance: bundled preset; strong beats at 9.00 s and 23.99 s
  (`work/music/beats.json`)
- Audio-reactive treatment: subtle; `#warmth` light opacity follows bass
  (`assets/js/audio-data.js`, from media-use `extract-audio-data.py`)
- Audio-coupled moments:
  - 9.00 s hard cut — `impact/impactSoft_medium_000.ogg` (0.6) + the app's siren
  - 13.5–14.5 s cutaway — phone buzz on her desk
  - 18.0–19.0 s parent's phone — softer buzz
  - 19.97 s tap on Mark as safe — `interface/click_002.ogg` (0.6)
  - 23.99 s the name lands — `interface/bong_001.ogg` (0.5)
- SFX analysis guidance: brag `assets/sfx/sfx-analysis.md`; all three are low HF risk
- Delivery: the same tracks mixed exactly as written, then mastered as a
  loop to −14 LUFS, −1 dBTP (`work/mix/master-loop.py`), replace the
  render's sound (video stream copied)

## Hyperframes Instructions
Hyperframes contract (`hyperframes`, `references/format.md`, `motion.md`,
`look.md`), `hyperframes-cli` check/render, `media-use` for the audio and
the audio data. No storyline step, SPEC.md, usage, history or REVIEW.md
(brag's own workflow). `check` is the gate. Local assets only (GSAP is
bundled in `assets/js/`, so the render needs no network).

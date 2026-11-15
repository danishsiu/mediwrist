# Brag Plan: MediWrist

Run: `/brag --full --format landscape --duration 30 --tone polished`, the full
workflow, 2026-11-03 11:23 UTC. The owner's brief overrides two of /brag's
defaults: the length (30 s, not 15–25 s) and the poster (exported as brag.jpg
but **not** baked into frame 0, because frame 0 must be the loop's opening).
The video loops non-stop on a screen.

## What is this app?
A wristband that watches an older parent's heart rate, blood oxygen and
falls, and an Android app that tells the caregiver at once, and calls the
parent's phone itself if a fall goes unanswered.

## The angle
The worry every caregiver at work knows, answered in under half a minute,
then back to the worry, because the screen never stops: "Are they okay?"
→ All Clear → the moment it matters → calm. The fall is told through the
phone and the band, never a person falling.

## Hook (first 2-3 seconds)
The two rooms side by side, the parent with tea at home, the caregiver at
her desk, and "Are they okay?" already readable at frame 0.

## Key moments (the middle)
- The parent's wristband lights; the phone rises to **All Clear**.
- The hard cut: the **Fall Detected** countdown dialog running for real
  (15, 14, 13…), red rings, the phone shaking, the siren once.
- The automatic call: "Calling the patient now.", the parent answering.
- The tap on **Mark as safe**, and All Clear again.

## Outro / punchline
"Peace of mind, wherever you are." The logo writes in; "Ask us for a demo:
mediwristfyp@gmail.com". (The small print "Wristband in development. App
shown with demo data." was removed at the owner's request, 2026-11-03.)
Then the rooms return and it begins again.

## User flow worth showing
Fall alert → the countdown runs → no answer, so MediWrist calls the
patient's phone → the caregiver marks them safe → All Clear. (From
`lib/caregiver/fall_countdown_dialog.dart`, `background_service.dart`,
`monitor_view.dart`.)

## Tone
- Preset: polished
- Creative direction: calm, warm and trustworthy, a premium health-tech film
  that loops on a screen (owner's words)
- Interpretation: few words, long holds, soft moves; one hard cut, into the
  fall; nothing flashy except the alarm itself.

## Format: landscape — 1920x1080
## Duration: 30 s (owner's brief), 900 frames at 30 fps

## Visual identity (from the project)
- Background: `#014052` (the logo's ground) for the worry and the fall;
  `#BFDDE4` (light Teal) for All Clear and the ending (DESIGN.md Teal).
- Accent: `#08778B` (the logo's band); alarm red `#EF675D`.
- Text: `#E3EDEF` on dark, `#014052` on light.
- Display font: Rubik 600. Body font: Public Sans 500 (bundled `assets/fonts`).
- Strongest visual element: the app's own Vitals and countdown screens, and
  the earlier film's two rooms (`video/src/film/illustration`).

## Share copy (draft)
If the wristband senses a possible fall, MediWrist sounds an alarm on your
phone, gives you 15 seconds to respond, then calls their phone for you.

## Audio direction
- Role: warm bed, ducked to let the fall feel sudden.
- Music: /brag's bundled track for polished, "Happy Beats / Business Moves
  Vol. 12" (Sascha Ende, ende.app, CC BY 4.0).
- Music treatment: no fade at either end. Cut to exactly 14 bars, the
  stretch whose next bar best matches its first (61.64–92.18 s of the
  track), stretched 1.8 % to 30.000 s, the following music crossfaded into
  the head (0.35 s), so it loops on the bar. Ducked by 6 dB from the hard
  cut to Mark as safe.
- Music cue guidance: preset `cues/happy-beats-business-moves-vol-12-by-ende-dot-app.music-cues.json`
  (109.96 bpm, 112 bpm after the stretch). Loop rotated so strong beats land
  on **9.00 s** (the hard cut) and **23.99 s** (the name on the end card).
- Audio-reactive treatment: subtle; a faint light over the ground follows
  the bed's bass (media-use `extract-audio-data.py`). No visualiser.
- SFX posture: sparse, motion-matched (polished: 2–3 brag cues): a soft
  impact on the hard cut, a click on the Mark as safe tap, a soft bong as the
  name lands. Plus the app's own siren (once, 1.6 s, about 2 LU above the
  music under it) and the phone buzzing in the cutaway and the parent's room.
- Restraint rule: no effect without a visible cause; the siren never
  drones; nothing under the end card but the music and the one bong.

## Storyboard

### Scene 1 — The worry — 4.5 s (0.0–4.5)
Dark. The two rooms in recessed panes; "Are they okay?" (settled at frame 0).
Sequential/interaction: none (idle life in the rooms: breathing, steam, typing).
Audio intent: the bed, unhurried.
Transition mood: soft (camera moves in) → Scene 2

### Scene 2 — The wristband, the app — 4.5 s (4.5–9.0)
In on the parent's wrist; the band's cyan signal leaves it; "They wear the
wristband." The phone rises: Live Vitals, **All Clear**, close; the ground
floods to light Teal; "You keep the app."
Sequential/interaction: signal rings leave the band one after another.
Audio intent: warmth.
Transition mood: hard (on the beat at 9.00 s) → Scene 3

### Scene 3 — When it matters — 12.5 s (9.0–21.5)
Dark. The real countdown dialog, close: "Fall detected.", red rings, shake,
siren; "You have 15 seconds to respond." Cutaway (13.5–15.0): the caregiver
picks up her buzzing phone (hides the countdown's jump). Back on the dialog:
2, 1, "Calling the patient now."; "No answer? MediWrist calls their phone."
The parent's phone rings; they lift it. The caregiver's phone: Fall Detected;
a tap on **Mark as safe**; All Clear; the ground floods light; "They're fine.
Mark as safe."
Sequential/interaction: the countdown counting down; a simulated tap.
Audio intent: the bed steps back; the siren once; a click on the tap.
Transition mood: soft → Scene 4

### Scene 4 — Calm, the end card, back to the start — 8.5 s (21.5–30.0)
The caregiver calm at her desk; "Peace of mind, wherever you are." carries
across into the end card: logo, MediWrist, call to action
(held 3.3 s). Then the card steps back, the ground darkens, the rooms
return, "Are they okay?" settles by 29.4 s and runs into frame 0.
Sequential/interaction: logo writes in, then name, then the call to action.
Audio intent: the bed full again; one soft bong as the name lands.
Transition mood: soft → (loop) Scene 1

**Music mood for this video:** warm, steady, upbeat-but-restrained
**Audio summary:** a steady bed that steps back for the alarm and the call,
returns with Mark as safe, and never stops at the join.

## Honesty and privacy
Readings are the app's render-fixture demo data; no patient name appears.
No medical claims, statistics, testimonials, prices or "available now". The
only contact shown is the owner's own address, at their request.

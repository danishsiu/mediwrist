# MediWrist: a 30-second loop (brag plan)

Run: `/brag --format landscape --duration 30 --tone polished`, on Opus 5.5 so
the brag-slim workflow, built and rendered with Hyperframes (owner's brief,
2026-11-03). 1920×1080, 30 fps, 900 frames, made to play non-stop on a screen.

## The answers

- **What it is:** a wristband that watches an older parent's heart rate,
  blood oxygen and falls, and an Android app that tells the caregiver at once.
- **Who for:** the son or daughter at work who can't be with their parent
  every minute.
- **What sets it apart:** when the band senses a possible fall the phone
  sounds an alarm and counts down 15 seconds; if nobody answers, MediWrist
  calls the parent's own phone by itself, even with the app closed.
- **Most striking claim (true, from the code):** "15 seconds to respond",
  then the automatic call (`kFallCountdown`, `mediwrist_caller`).
- **Visual hook:** the two rooms side by side, parent and caregiver, with
  "Are they okay?" over them, readable from frame 0.
- **Real UI shown:** Live Vitals "All Clear", "Fall Detected" with Call
  patient / Mark as safe, and the Fall Detected countdown dialog running
  for real (the app's widgets rendered by `test/_render`, demo data).
- **Tone:** polished: calm, warm, trustworthy; long holds, soft moves, one
  hard cut (into the fall).
- **Share caption:** see share-copy.txt.

## Angle

Worry, then reassurance, then the moment it matters, then calm again, and
straight back to the worry, so the loop never ends on a black frame. The
fall is told through the phone and the band's signal, never a person falling.

## Look

- Ground `#014052` (the logo's own ground) for the worry and the fall; light
  Teal `#BFDDE4` for All Clear, the release and the end card.
- Rubik 600 for headlines and the call to action (the app's bundled
  `assets/fonts`). Ink on dark `#E3EDEF`, ink on light `#0E2A31`.
- The rooms are the earlier film's own illustrations (video/src/film/
  illustration), drawn by their React code, in recessed panes; the phone is
  a flat dark body round the app's real screens. No shadows, cards or glass.
- Status colour only as the app uses it: green All Clear, red fall
  (`#C62828` family in the app; the alarm rings use the film's `#EF675D`).
- Logo: `assets/images/mediwrist_logo.png`, on its own.

## Storyboard (seconds; music 80 BPM: a beat is 0.75 s, a bar 3 s)

| # | Time | Shot | On screen (whole sentences only) | Sound |
|---|---|---|---|---|
| 1 | 0.00–4.50 | Dark. The two rooms side by side: the parent with tea at home, the caregiver typing at work. | **Are they okay?** (settled at frame 0) | Quiet pad, sparse piano (the loop's head) |
| 2 | 4.50–6.00 | Push in on the parent's wrist; the band's edge lights; its signal runs off to the right. | **They wear the wristband.** | Warmth enters |
| 3 | 6.00–9.00 | The phone rises; Live Vitals, close: **All Clear**, "Readings in range, no fall detected". Ground lifts to light Teal. | **You keep the app.** | Major chord, gentle pulse |
| 4 | 9.00–10.50 | Hard cut, dark. The phone shows Fall Detected; red rings pulse out from it; it shakes. | **Fall detected.** | Music drops to a low heartbeat; the app's siren once (1.6 s), just above the music |
| 5 | 10.50–13.50 | The countdown dialog, close, running 15 → 12. | **You have 15 seconds to respond.** | Heartbeat, rising strings |
| 6 | 13.50–15.00 | Cutaway: the caregiver at her desk, her phone buzzing with red rings; she picks it up. (Hides the countdown's jump.) | (none) | Phone buzz on the beats |
| 7 | 15.00–18.00 | Back on the countdown, 2 → 1 → Calling the patient now. | **No answer? MediWrist calls their phone.** (15.0–19.5) | Held note |
| 8 | 18.00–19.50 | The parent's room: their phone rings on the chair arm; they lift it to their ear. | (same line) | Soft buzz |
| 9 | 19.50–21.75 | The caregiver's phone: Fall Detected; a tap on Mark as safe; All Clear. Ground floods to light Teal. | **They're fine. Mark as safe.** | Key tick, then the resolution chord |
| 10 | 21.75–23.25 | Light. The caregiver calm at her desk again, typing. | **Peace of mind, wherever you are.** | Warm progression |
| 11 | 23.25–27.75 | End card: the logo writes in, MediWrist, the tagline, the call to action. (The small print "Wristband in development. App shown with demo data." was removed at the owner's request, 2026-11-03.) | **Ask us for a demo: mediwristfyp@gmail.com** | Melody resolves |
| 12 | 27.75–30.00 | The card steps back, the ground darkens to `#014052`, the rooms return, "Are they okay?" settles by 29.6 s: frame 899 leads into frame 0. | **Are they okay?** | Harmony returns to the opening chord, no fade |

Scenes sum to 30.00 s.

## Loop rules (owner's brief)

- Frame 0 is the opening shot, not a poster. Frame 899 is the same layout
  one frame earlier: the rooms' idle motion (breathing, steam, typing, the
  clock) runs on a clock that reaches frame 0's value exactly at the loop.
- No fade to or from black. brag.jpg is exported separately, not baked in.
- Music: an original score written to this edit, 10 bars of 3 s at 80 BPM,
  rendered three times over so its reverb tail flows into its head, and the
  middle pass kept: it loops on the bar with no fade.
- Mix mastered to −14 LUFS integrated, −1 dBTP true peak, on the loop as it
  repeats (so the limiter is continuous across the join).

## Honesty

- Readings are demo data from the app's render fixtures; the patient's name
  never appears. The wristband is in development (end card says so).
- No medical claims, statistics, testimonials, prices or "available now".
- The call goes to the parent's own phone, as the app does. Android only and
  "a force-stopped app gets no alerts" are in share-copy.txt.
- The only contact shown is the owner's own address, at their request.

## Music cue guidance

Original score, 80 BPM, cut points on beats: 4.50 (beat 6), 6.00 (bar 3),
9.00 (bar 4, the hard cut), 10.50, 13.50, 15.00 (bar 6), 18.00 (bar 7), 19.50,
21.75, 23.25, 27.75; the resolution chord on 20.25, the loop on 30.00 (bar 11
= bar 1).

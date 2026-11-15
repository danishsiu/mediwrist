# MediWrist promo video (Remotion)

## The film (current; revised 2026-11-03): `MediWristPromo` and `MediWristPromoVertical`

A narrated, illustrated film that introduces MediWrist to caregivers: 1920x1080 and 1080x1920, 30 fps, 69.8 seconds (2095 frames; never more than 70). Remotion 4.0.532. One thread runs through it: the wristband's signal line carries the readings to the phone, turns red for the fall, and leads into the logo at the end. Its music is its own score, written to this edit (`scripts/make-score.mjs`). The ground follows a colour arc: the logo's dark `#014052` for the worry and the fall, a lighter Teal (`#BFDDE4`) for "All clear" and the ending.

1. **The hook (0:00):** the parent at home and the caregiver at work, on screen from the first frame, with "Are they okay?" as a headline under them within half a second. The caregiver looks toward the phone on her desk. Then "You can't be with them every minute."
2. **The logo, then Meet MediWrist (0:07):** the rooms dim and the logo writes itself in over them (as the app's launch does), "MediWrist" under it, around 0:07 to 0:10; both lift away. Then the band lights, the caregiver's phone rises, and the readings travel along the line.
3. **One look (0:16):** the ground brightens to light Teal; the room steps away and the camera pushes in slowly on the status panel and both readings.
4. **When it matters (0:24), in hard cuts:**
   - the parent's wrist on the dark ground, the band already red, red rings pulsing out of it;
   - the phone alone with the countdown dialog at 15. The phone's alert sounds once; after it the alarm is shown, not captioned or repeated: red rings leave the phone, it shakes on every second, and the score's heartbeat keeps the countdown's time. The camera pushes in on the countdown ring under the headline "You have fifteen seconds to respond.";
   - a cutaway to the caregiver at her desk: her phone buzzes beside her hand (heard, on the same seconds) and she picks it up. The countdown runs on unseen, so no number is ever seen to jump;
   - back on her screen at 3, 2, 1, "Calling…"; the camera pulls back to two phones, app open and app closed (its lock screen showing "Calling Mika"), under "Even with the app closed.";
   - the parent's phone rings and they answer, calm;
   - close in on the fall status panel: "Mark as safe", the ring redraws green, and the ground brightens back to light Teal.
5. **More reassurance (0:47):** Trends, then Alerts with a slow push-in on the alert card, then Device.
6. **Make it yours (0:55):** the same screen in every colourway, light then dark: Teal, Graphite, Indigo and lastly Rose (`LOOKS_SEQUENCE` and `LOOK_TIMING` in `constants.ts`).
7. **The ending (1:00):** the two rooms again on the light ground, calm, the caregiver back at work, with "Peace of mind, wherever you are." where the question was. It glides up into the end card: the logo, "MediWrist", and, lower down toward the bottom of the frame, a large "Ask us for a demo." with any contact details and QR code. The finished card holds at least 4 s (about 4.4 s today) while the score's last chord rings out.

Words on screen: every line is shown whole, never built up word by word, so no part of a sentence is ever on screen alone. Key lines are headlines (Rubik 600, 90 to 108 px at 1080p); the rest are captions (Public Sans 500, 54 px, 60 px beside close-ups). In wide shots captions run along the bottom; in close-ups they sit in the column beside the phone (above it in the vertical cut), so words never sit over the app.

- Preview: `npx remotion studio`, then the **Film** folder. Each scene also has its own composition, landscape under Film-scenes and vertical under Film-scenes-vertical.
- Render, then master the sound (needs ffmpeg on the PATH, or `FFMPEG` set to it). The score is already in `public/score/`; rebuild it with `node scripts/make-score.mjs` only if it changes (see **Score** below):
  1. `npx remotion render src/index.ts MediWristPromo out/film-picture.mp4 --codec h264 --crf 18 --muted`
  2. `npx remotion render src/index.ts MediWristPromo out/film-mix.wav --codec wav`
  3. `node scripts/master-film.mjs out/film-picture.mp4 out/film-mix.wav out/MediWrist-Film.mp4`
  The same with `MediWristPromoVertical` for the vertical cut. Step 3 limits the mix's peaks, brings it to -14 LUFS with one constant gain, encodes AAC and measures the result with ffmpeg's `ebur128` filter (target: -14 LUFS integrated, true peak at most -1 dBTP).

**Code** (`src/film/`):
- `constants.ts`: the script (one line per sentence, and whether it shows as a caption, a headline or not at all), pauses, scene minimums, the logo and fall beats, the colourways scene 6 passes through, the end card's words (`END_CARD`: tagline, call to action, `email`, `website`, `qr`, small print; empty fields are left out, and `qr` draws a QR code for that link), the score's stems and the film's length (`SCORE`), and **every volume** (`MIX`).
- `timeline.ts`: turns the voiceover's measured durations into scene lengths, line cues, what shows on screen when, and each scene's named beats. The end scene stretches so the film ends where the score does (`SCORE.length`).
- `theme.ts`: every colour (a port of `../lib/theme/palette.dart`, plus the logo's own colours, the illustration kit's tones and the colour arc, `ARC`), the fonts and the easings.
- `layout.ts`: where everything stands, in landscape and vertical, including the words' placements and the phone close-ups (`shots`: the point of the screen that matters, its scale and where it comes to rest).
- `scenes/`: one file per scene. `Film.tsx` puts them in a `<Series>` with the soundtrack (`Soundtrack.tsx`).
- `app/`: the caregiver screens rebuilt as components (Vitals, the fall countdown dialog, Trends, Alerts, Device, the launch, the lock screen and its fall notification, the call), from `../lib/theme/` and `../lib/caregiver/`, with the app's exact strings (the dialog's keys say "Call now", "Calling…" and "Mark as safe", as `fall_countdown_dialog.dart` does). `Film-ScreenCheck` renders any of them at the size of `../.impeccable/review/render/` for side-by-side checks.
- `illustration/`: the rooms, people, phone and the band's signal, drawn as SVG from one kit (`kit.tsx`), and the alarm's rings (`Rings.tsx`). Raised things show a lip like the app's keys, openings are recessed like its windows, and people have no faces.
- `components/`: the ground, captions and headlines (`Caption.tsx`), the camera on the phone (`Camera.ts`), recessed panes with a camera (`RoomPane`), the logo write-in, the QR code, the signal route and the motion helpers.

**Voiceover:** one file per sentence in `public/voiceover/`. **The files there now are silent placeholders** of the planned lengths: nobody has recorded the script yet. To add the real voice:
1. Record each line below and save it under the same name.
2. `calculateMetadata` measures each file (with mediabunny), and the scenes, beats and captions follow the voice.
3. Set `VOICEOVER_RECORDED = true` in `constants.ts`, so the score dips under the voice. Until then it holds a steady level, since nobody is speaking.
4. If the film then runs past the score's 69.8 s, a warning is printed. Shorten the script in `constants.ts`, not the pauses. If the scenes move, the score's cues move with them only at its three stems; update `CUE` in `scripts/make-score.mjs` from `timeline.ts` and run it again.

Read each line calmly and warmly, as to a worried friend. Recording list:

| File | Line |
|---|---|
| `scene-01a.mp3` | Are they okay? |
| `scene-01b.mp3` | You can't be with them every minute. |
| `scene-02a.mp3` | Meet MediWrist. |
| `scene-02b.mp3` | They wear the wristband. |
| `scene-02c.mp3` | You keep the app. |
| `scene-02d.mp3` | Their readings come straight to your phone. |
| `scene-03a.mp3` | One look tells you. |
| `scene-03b.mp3` | Heart rate and blood oxygen, both in their safe range. |
| `scene-03c.mp3` | All clear. |
| `scene-04a.mp3` | If the wristband senses a possible fall, your phone sounds an alarm. |
| `scene-04b.mp3` | You have fifteen seconds to respond. |
| `scene-04c.mp3` | If you can't, MediWrist calls their phone for you. |
| `scene-04d.mp3` | Even with the app closed. |
| `scene-04e.mp3` | Once you know they're fine, mark them as safe. |
| `scene-05a.mp3` | See how their readings have been. |
| `scene-05b.mp3` | Get an alert if one leaves its safe range. |
| `scene-06.mp3` | Light or dark, in the colour you like. |
| `scene-07.mp3` | Peace of mind, wherever you are. |

**Score** (2026-11-03): the film's own music, written to this edit and rendered with real instrument samples (FluidSynth and the FluidR3 General MIDI soundfont, MIT licence), so it needs no licence or credit. `node scripts/make-score.mjs` writes it as three stems in `public/score/`, and `Soundtrack.tsx` places each on its cue:
1. **0:00 to the fall's hard cut** (`score-1.mp3`, 72.7 bpm, a bar every 3.3 s): solo piano asks the question in B minor ("Are they okay?"); a celesta shimmer sweeps up as the logo writes in; strings open into D major as the band, the phone and the readings arrive; the theme, warm, as All Clear brightens. The hard cut cuts it mid-chord.
2. **The fall, to "Mark as safe"** (`score-2.mp3`): a low hit and tremolo strings for the wrist; they step back for the phone's alert; a heartbeat on every second of the countdown (the shake and the desk buzz fall on the same seconds), with a tick on the last three; at zero the pulse stops and holds its breath (A sus 4) while the call goes out; it opens to A major as the parent answers, and the piano rises toward the press.
3. **"Mark as safe" to the end** (`score-3.mp3`, 90 bpm): D major blooms on the press; broken chords and a light shaker under Trends, Alerts and Device; each colourway lands on a beat with a celesta note; the opening question comes back answered in major over the calm rooms; the logo's celesta shimmer returns as it writes in on the card, and the last chord falls on the finished card and rings out to the final frame.

The cue times are at the top of `make-score.mjs`, from `timeline.ts` at today's voice lengths. Needs `fluidsynth` and a General MIDI soundfont (`SOUNDFONT`, default `/usr/share/sounds/sf2/FluidR3_GM.sf2`; on Ubuntu `apt-get install fluidsynth fluid-soundfont-gm`). The previous track, "A Kind Of Hope" by Scott Buckley (CC BY 4.0), is still at `public/music.mp3` but the film no longer uses it, so it needs no credit.

**The mix** (`MIX` in `constants.ts`, all 0..1), set from measurements of the rendered soundtrack before mastering:
- `scoreNoVoice` (1.0): the score's steady level until real recordings exist; `scoreBed` and `scoreUnderVoice` for once the voice is in.
- The score's shape (pre-master, LUFS): the hook -29, the logo and meet -29, All Clear -27, the wrist -24, the countdown -27 to -23, the held breath -32, the resolution and ending -27 to -29. The fall stem is rendered 2.5 dB under the others so its tension sits 3 to 4 LU above the calm sections. Loudness range 7.4 LU.
- `siren` (0.1): the phone's alert, once, for 2.4 s (`sirenLength`): about -23.8 LUFS, level with the strings' swell just before it and about 4 LU above the score under it. (Its file is mono and plays in both channels, which counts 3 dB louder than the file alone measures.)
- `buzz` (0.17): the desk phone in the cutaway, about -26 LUFS while it buzzes, level with the heartbeat.
- `keyPress` (0.9): the click stays audible under the word "safe".

Mastering (`scripts/master-film.mjs`) then lifts the whole mix to -14 LUFS, so these set the balance, not the final loudness.

**Sound effects:**
- **The phone's alert:** the app's own fall siren (`public/sfx/fall_alarm.wav`, from `../android/app/src/main/res/raw/fall_alarm.ogg`), once, for 2.4 s from the moment the phone alarms, dry, ending with a short fade. It used to run the whole 11 s of the alarm, which sounded repetitive and echoing against the score; the score's heartbeat now carries the countdown.
- **Phone buzz:** a vibration motor's half-second rattle (`public/sfx/phone_buzz.wav`, made by `make-score.mjs`), on the shake's bursts that fall in the cutaway, where the caregiver's phone is seen buzzing on her desk.
- **Key press:** a soft click (`public/sfx/key_press.wav`, the synthesised `tap.wav`) plays when Mark as safe is pressed.

**The film's day:** Thursday 24 September, the demo data's own day. The lock screen, Alerts ("Today, 9:31 AM") and Device ("Updated Today, 9:36 AM") therefore agree with Vitals ("Updated 9:36 AM"), following the app's own date rules (`care_format.dart`).

**Honesty:**
- The wristband is in development and every reading is demo data. The end card's line saying so was put back and then removed again at the owner's request (2026-11-03), so say it wherever the video is posted.
- The call goes to the patient's own phone; the Emergency Contact is never called or shown.
- Nobody is shown falling.
- The countdown is never seen to skip: we see it from 15 in real seconds, cut away to the caregiver picking up her phone while it runs on, and come back at its last seconds.

## The screenshot promo (earlier on 2026-10-07): `MediWristPromoScreens` and `MediWristPromoScreensVertical`

Renamed from `MediWristPromo` / `MediWristPromoVertical` so the film above could take those names; nothing else changed. A 60-second film for caregivers (1920x1080 and 1080x1920, 30 fps, 1800 frames each), built only from **real screens of the app**, in Teal on the logo's `#014052` ground. Code is in `src/promo/`:
- one file per scene in `scenes/`;
- the scene lengths in `timing.ts` (edit there, and the composition length follows);
- colours, fonts and easings in `theme.ts`;
- screen regions and the layout for each orientation in `layout.ts`.

- Preview: `npx remotion studio` (Promo-screens folder)
- Render: `npx remotion render src/index.ts MediWristPromoScreens out/MediWrist-Promo.mp4 --codec h264 --crf 18` and the same with `MediWristPromoScreensVertical` and `out/MediWrist-Promo-Vertical.mp4`

**Assets** (`public/promo/`):
- `screens/`: renders from the app itself, made by `../test/_render/promo_render_test.dart` at 3x. Re-run it from the repo root if the UI changes: `flutter test test/_render/promo_render_test.dart`.
- `device/`: real Android captures from the Pixel 9a emulator running the app: the fall notification with its timer, the calling screen, and the home screen. The patient phone was set to the demo number while they were taken.
- `logo.png`: the app's logo. `audio/fall_alarm.wav`: the app's own siren.
- The UI sounds in `public/audio` are synthesised by `scripts/make-audio.mjs`.

**Sound:**
- **Music:** "Heartwarming" by Kevin MacLeod (incompetech.com), licensed CC BY 4.0, at `public/promo/audio/heartwarming.mp3`. The licence requires a credit. It's no longer on the end card (the owner's choice, 2026-10-07), so put it in the description wherever the video is posted: `MUSIC.credit` in `src/promo/sound.ts`. It dips under the siren (`musicVolume`).
- **No narration** (the owner's choice, 2026-10-07): music, the siren and soft UI sounds only.

**End card:** the tagline, the call to action and an empty `CONTACT` line are constants at the top of `scenes/EndCard.tsx`. The "Wristband in development" line was removed at the owner's request (2026-10-07).

## The light ad on the latest app (2026-10-08): `MediWristAdLight`

The owner's request: the v2 ad (`MediWrist-Ad (2).mp4`, the light cut with the illustrated people) again, the same shot for shot, but on the latest app in its main theme, with a new slogan. Output: `out/MediWrist-Ad-v2-latest.mp4` (1920x1080, 30 fps, 1800 frames, 60 s).

- **Source:** v2's code had been overwritten by v3. It was rebuilt into `src/adlight/` by replaying the session that made it, and checked frame by frame against the uploaded MP4.
- **What changed from v2:**
  - Every app screen is the latest app in **Teal by night**. Vitals, Trends, the countdown dialog, the launch and the fall notification are thin wrappers (`components/LatestApp.tsx`) around the film's port of the app (`src/film/app`). The call screen is the phone's own dialer, redrawn dark.
  - The rooms, people and studio stay in v2's light look (the owner's choice).
  - The logo is the owner's artwork, written in from left to right as the app's launch does. It is engraved on the wristband pod too. The old drawn mark and tile are gone.
  - The countdown is **15 seconds**, as in the app (`kFallCountdown`). The dialog shows 15, 14, 13, then skips quickly to 0, and the scene's words say 15.
  - The slogan is **"Peace of mind, wherever you are."**
- **Voice:** lines 5 ("…and initiates a call within fifteen seconds.") and 8 (the slogan) were re-voiced in the same Edge neural voice and mastered with the same chain. They are `public/vo/adlight-05.wav` and `adlight-08.wav`, and line 8 is matched to the old line's level. Every other line, the score and the sound effects are v2's own.
- **Render:** `npx remotion render src/index.ts MediWristAdLight out/MediWrist-Ad-v2-latest.mp4 --codec h264 --crf 18`

## Older cuts


A 60-second, 1920×1080 promotional video for the MediWrist FYP, built in code with Remotion. The current cut (v3, `out/MediWrist-Ad-v3.mp4`) is a dark product film: a 3D wristband (`src/components/Band3D.tsx`, Three.js), the app in dark mode, a four-colourway showcase, burned-in captions (`src/components/Captions.tsx`), film grain and a vignette.

- `npm run dev`: open Remotion Studio for a live preview (http://localhost:3000)
- `npx remotion render MediWristAd out/MediWrist-Ad-v3.mp4`: render the final MP4
- `node scripts/make-audio.mjs`: regenerate the score and sound effects (synthesised, no licensed audio)

**App screens are replicas of the real caregiver app.** `src/components/App.tsx` redraws Vitals, Trends, the fall countdown dialog, the top bar and the nav bar from `lib/theme/` and `lib/caregiver/`: every colourway in light and dark (`palette()` in `src/theme.ts`, chosen per screen with `PaletteScope`), the app's bundled Rubik and Public Sans (copied into `public/fonts`), the window and key moulding, and the app's exact strings. It shows only what the app does: heart rate, blood oxygen and fall detection. The `UICheck` composition sets the replicas side by side for comparison with `.impeccable/review/render/`. If the app's UI changes, update `App.tsx` to match.

**Voiceover:** `public/vo/*.wav`, made with Microsoft Edge's neural TTS (voice "en-US-AndrewMultilingualNeural", via the `edge-tts` Python package). Each line has its own pacing and is mastered with ffmpeg (EQ, compression, loudness). Line 3 was changed from the brief so it doesn't mention blood pressure. Start frames are in `src/timeline.ts`, and the score is written to the same seconds.

Scenes (`src/scenes/`): S1 a heartbeat trace and the question → S2 the 3D band reveal, the name, the app → S3 real-time monitoring and Trends → S4 the band detects the impact, and the alert reaches the caregiver's phone → S5 the 30-second countdown and the automatic call → S6 the four colour themes in light and dark, then the logo. The illustrated people and rooms from v1 and v2 (`Person.tsx`, `Home.tsx`, `Wristband.tsx`) are no longer used by v3; `src/adlight/` has its own copies.

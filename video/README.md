# MediWrist promo video (Remotion)

## The film (current, rebuilt 2026-10-07): `MediWristPromo` and `MediWristPromoVertical`

A narrated, illustrated film that introduces MediWrist to caregivers: 1920x1080 and 1080x1920, 30 fps, 68.3 seconds with the planned voice lengths (never more than 70). Remotion 4.0.532. It opens on the logo, then seven scenes, one thread: the wristband's cyan signal line carries the readings to the phone, turns red for the fall, returns to cyan, and leads into the logo at the end.

0. **The logo:** it writes itself in from left to right, as the app's launch does; "MediWrist" rises under it; both lift away into the first scene.
1. **The worry:** the parent at home, the caregiver at work, the same clock in both.
2. **Meet MediWrist:** the band lights; the phone rises; the readings travel along the line into the phone.
3. **One look:** Live Vitals, All Clear, readings moving gently inside their safe ranges.
4. **When it matters:**
   - the band turns red and the phone wakes with the countdown dialog (siren, no narration);
   - 15 seconds count down (a visible dissolve skips to the last 3 seconds), with the locked phone ("App closed") beside it showing the same timer;
   - the call goes out to the patient's own phone, and the parent answers;
   - "Mark as safe" brings back All Clear.
5. **More reassurance:** Trends, Alerts, Device.
6. **Make it yours:** the same screen in every colourway, light then dark: Teal, Graphite, Indigo and lastly Rose (`LOOKS_SEQUENCE` and `LOOK_TIMING` in `constants.ts`).
7. **End card:** logo, "MediWrist", "Peace of mind, wherever you are." and "Ask us for a demo."

- Preview: `npx remotion studio`, then the **Film** folder. Each scene also has its own composition, landscape under Film-scenes and vertical under Film-scenes-vertical.
- Render:
  - `npx remotion render src/index.ts MediWristPromo out/MediWrist-Film.mp4 --codec h264 --crf 18`
  - `npx remotion render src/index.ts MediWristPromoVertical out/MediWrist-Film-Vertical.mp4 --codec h264 --crf 18`
- The first cut of this film (before the rebuild) is kept as `out/MediWrist-Film-v1.mp4` and `out/MediWrist-Film-Vertical-v1.mp4`.

**Code** (`src/film/`):
- `constants.ts`: the voiceover script and its caption chunks, pauses, scene minimums, the meet and fall beats, the colourways scene 6 passes through, the end card's words, and **every volume** (`MIX`). Change timing, words or the mix here.
- `timeline.ts`: turns the voiceover's measured durations into scene lengths, line cues, caption timings and each scene's named beats. Scenes never hard-code a moment the voice decides.
- `theme.ts`: every colour (a port of `../lib/theme/palette.dart`, plus the logo's own colours and the illustration kit's tones), the fonts and the easings.
- `layout.ts`: where everything stands, in landscape and vertical.
- `scenes/`: one file per scene. `Film.tsx` puts them in a `<Series>` with the soundtrack (`Soundtrack.tsx`).
- `app/`: the caregiver screens rebuilt as components (Vitals, the fall countdown dialog, Trends, Alerts, Device, the launch, the lock screen and its fall notification, the call), from `../lib/theme/` and `../lib/caregiver/`, with the app's exact strings. `Film-ScreenCheck` renders any of them at the size of `../.impeccable/review/render/` for side-by-side checks.
- `illustration/`: the rooms, people, phone and the band's signal, drawn as SVG from one kit (`kit.tsx`). Raised things show a lip like the app's keys, openings are recessed like its windows, and people have no faces.
- `components/`: the ground, recessed panes with a camera (`RoomPane`), the logo write-in, captions, the signal route and the motion helpers.

**Voiceover:** one file per line in `public/voiceover/`. **The files there now are silent placeholders** of the planned lengths: nobody has recorded the script yet. To add the real voice:
1. Record each line below and save it under the same name.
2. `calculateMetadata` measures each file (with mediabunny), and the scenes, beats and captions follow the voice.
3. Set `VOICEOVER_RECORDED = true` in `constants.ts`, so the music dips under the voice. Until then it holds a steady level, since nobody is speaking.
4. If the total passes 70 s, a warning is printed. Shorten the script in `constants.ts`, not the pauses.

Read each line calmly and warmly, as to a worried friend, and leave a breath at each full stop. Recording list:

| File | Line |
|---|---|
| `scene-01.mp3` | You can't be with them every minute. But you still wonder: are they okay? |
| `scene-02.mp3` | Meet MediWrist. They wear the wristband, you keep the app, and their readings come straight to your phone. |
| `scene-03.mp3` | One look tells you. Heart rate and blood oxygen, both in their safe range. All clear. |
| `scene-04a.mp3` | If the wristband senses a possible fall, your phone sounds an alarm. |
| `scene-04b.mp3` | You have fifteen seconds to respond. If you can't, MediWrist calls their phone for you, even with the app closed. |
| `scene-04c.mp3` | Once you know they're fine, mark them as safe. |
| `scene-05.mp3` | See how their readings have been. Get an alert if one leaves its safe range. |
| `scene-06.mp3` | Light or dark, in the colour you like. |
| `scene-07.mp3` | MediWrist. Peace of mind, wherever you are. |

The siren plays between `scene-04a` and `scene-04b`, with no narration over it.

**Music:** "A Kind Of Hope" by Scott Buckley, CC BY 4.0, at `public/music.mp3` (re-encoded at 192 kbps from the artist's download).
- **Credit:** the licence needs it wherever the video is posted, for example in the description: `'A Kind Of Hope' by Scott Buckley - released under CC-BY 4.0. www.scottbuckley.com.au` (`MUSIC.credit` in `constants.ts`).
- **Start point:** the film starts 6 seconds into the track (`MUSIC.startAt`), so the piano's first note lands about half a second in, inside the fade-in.
- **Fades:** in over the first second and out over the last two.

**The mix** (`MIX` in `constants.ts`, all 0..1), set from measurements of the rendered soundtrack:
- `musicNoVoice` (0.5): the steady level until real recordings exist; the music then measures about -27 LUFS.
- `musicUnderVoice` (0.35): music while the narrator speaks, about -30 LUFS, roughly 13 LU under a -16 LUFS voice. It sits above the usual 15–20% because the track itself is quiet.
- `musicBed` (0.55): music between lines.
- `musicUnderSiren` (0.05): music under the siren.
- `siren` (0.25): about -16 LUFS, level with the voice.
- `keyPress` (0.9): the click stays audible under the word "safe".

If the music is too loud, lower `musicBed` and `musicUnderVoice` together, keeping about 4–5 dB between them (and `musicNoVoice` until the voice is in). If it's too quiet, raise them. If the siren feels harsh, lower `siren`.

**Sound effects:**
- **Siren:** the app's own fall siren (`public/sfx/fall_alarm.wav`, from `../android/app/src/main/res/raw/fall_alarm.ogg`) plays for 2.5 s with no narration over it.
- **Key press:** a soft click (`public/sfx/key_press.wav`, the synthesised `tap.wav`) plays when Mark as safe is pressed.

**The film's day:** Thursday 24 September, the demo data's own day. The lock screen, Alerts ("Today, 9:31 AM") and Device ("Updated Today, 9:36 AM") therefore agree with Vitals ("Updated 9:36 AM"), following the app's own date rules (`care_format.dart`).

**Honesty:**
- The wristband is in development and every reading is demo data. The end card's small print saying so was removed at the owner's request (2026-10-08), so say it wherever the video is posted.
- The call goes to the patient's own phone; the Emergency Contact is never called or shown.
- Nobody is shown falling.
- The countdown's skip to its last seconds is a visible dissolve, so the film never pretends 15 seconds passed in 5.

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

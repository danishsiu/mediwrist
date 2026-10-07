# MediWrist promo video (Remotion)

## The promo (current, 2026-10-07): `MediWristPromo` and `MediWristPromoVertical`

A 60-second film for caregivers (1920x1080 and 1080x1920, 30 fps, 1800 frames each), built only from **real screens of the app**, in Teal on the logo's `#014052` ground. Code is in `src/promo/`:
- one file per scene in `scenes/`;
- the scene lengths in `timing.ts` (edit there, and the composition length follows);
- colours, fonts and easings in `theme.ts`;
- screen regions and the layout for each orientation in `layout.ts`.

- Preview: `npx remotion studio` (Promo folder)
- Render: `npx remotion render src/index.ts MediWristPromo out/MediWrist-Promo.mp4 --codec h264 --crf 18` and the same with `MediWristPromoVertical` and `out/MediWrist-Promo-Vertical.mp4`

**Assets** (`public/promo/`):
- `screens/`: renders from the app itself, made by `../test/_render/promo_render_test.dart` at 3x. Re-run it from the repo root if the UI changes: `flutter test test/_render/promo_render_test.dart`.
- `device/`: real Android captures from the Pixel 9a emulator running the app: the fall notification with its timer, the calling screen, and the home screen. The patient phone was set to the demo number while they were taken.
- `logo.png`: the app's logo. `audio/fall_alarm.wav`: the app's own siren.
- The UI sounds in `public/audio` are synthesised by `scripts/make-audio.mjs`.

**Sound:**
- **Music:** "Heartwarming" by Kevin MacLeod (incompetech.com), licensed CC BY 4.0, at `public/promo/audio/heartwarming.mp3`. The licence requires a credit. It's no longer on the end card (the owner's choice, 2026-10-07), so put it in the description wherever the video is posted: `MUSIC.credit` in `src/promo/sound.ts`. It dips under the siren (`musicVolume`).
- **No narration** (the owner's choice, 2026-10-07): music, the siren and soft UI sounds only.

**End card:** the tagline, the call to action and an empty `CONTACT` line are constants at the top of `scenes/EndCard.tsx`. The "Wristband in development" line was removed at the owner's request (2026-10-07).

## Older cuts


A 60-second, 1920×1080 promotional video for the MediWrist FYP, built in code with Remotion. The current cut (v3, `out/MediWrist-Ad-v3.mp4`) is a dark product film: a 3D wristband (`src/components/Band3D.tsx`, Three.js), the app in dark mode, a four-colourway showcase, burned-in captions (`src/components/Captions.tsx`), film grain and a vignette.

- `npm run dev`: open Remotion Studio for a live preview (http://localhost:3000)
- `npx remotion render MediWristAd out/MediWrist-Ad-v3.mp4`: render the final MP4
- `node scripts/make-audio.mjs`: regenerate the score and sound effects (synthesised, no licensed audio)

**App screens are replicas of the real caregiver app.** `src/components/App.tsx` redraws Vitals, Trends, the fall countdown dialog, the top bar and the nav bar from `lib/theme/` and `lib/caregiver/`: every colourway in light and dark (`palette()` in `src/theme.ts`, chosen per screen with `PaletteScope`), the app's bundled Rubik and Public Sans (copied into `public/fonts`), the window and key moulding, and the app's exact strings. It shows only what the app does: heart rate, blood oxygen and fall detection. The `UICheck` composition sets the replicas side by side for comparison with `.impeccable/review/render/`. If the app's UI changes, update `App.tsx` to match.

**Voiceover:** `public/vo/*.wav`, made with Microsoft Edge's neural TTS (voice "en-US-AndrewMultilingualNeural", via the `edge-tts` Python package). Each line has its own pacing and is mastered with ffmpeg (EQ, compression, loudness). Line 3 was changed from the brief so it doesn't mention blood pressure. Start frames are in `src/timeline.ts`, and the score is written to the same seconds.

Scenes (`src/scenes/`): S1 a heartbeat trace and the question → S2 the 3D band reveal, the name, the app → S3 real-time monitoring and Trends → S4 the band detects the impact, and the alert reaches the caregiver's phone → S5 the 30-second countdown and the automatic call → S6 the four colour themes in light and dark, then the logo. The illustrated people and rooms from v1 and v2 (`Person.tsx`, `Home.tsx`, `Wristband.tsx`) are no longer used.

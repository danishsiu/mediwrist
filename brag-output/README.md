# MediWrist: the 30-second loop

Made with `/brag --format landscape --duration 30 --tone polished` (the brag-slim
workflow, rendered with HyperFrames 0.9.8), 2026-11-03. The plan and storyboard
are in `brag-plan.md`.

| File | What it is |
|---|---|
| `brag.mp4` | The loop: 1920×1080, 30 fps, 30.000 s, H.264 + AAC, −14.0 LUFS, −1.9 dBTP. Its last frame leads into its first. |
| `brag.jpg` | The poster (the settled end card, 26.5 s). Not baked into the video, so the loop stays seamless. |
| `brag-loop-10min.mp4` | Twenty loops, 600.000 s, for players that can't loop (not in git: it's 143 MB; remake it below). |
| `brag-loop.html` | Plays `brag.mp4` full screen, muted, looping, for a browser on a display. Keep it next to `brag.mp4`. |
| `start-loop.bat` | Windows: opens `brag-loop.html` full screen in Edge, looping until Alt+F4 (for a whole-day exhibition). Press M for sound. |
| `share-copy.txt` | The caption, plus notes for posting. |
| `composition/` | The HyperFrames project (`index.html`). Preview: `cd composition && npx hyperframes@0.9.8 preview --background`. |
| `work/` | How the parts were made (below). |

## Rebuilding

From the repo root:

```bash
bash brag-output/work/rooms/build.sh          # the film's rooms -> composition/assets/js/rooms.js
node brag-output/work/score/make-loop.mjs     # score + siren + effects -> composition/assets/audio/mix.wav (-14 LUFS, -1 dBTP)
```

Then render from `brag-output/composition` (on this cloud machine Chrome-headless-shell
was used through `HYPERFRAMES_BROWSER_PATH`; any machine with Chrome works):

```bash
npx --yes hyperframes@0.9.8 check
npx --yes hyperframes@0.9.8 render --quality delivery --crf 12 -o ../brag.mp4
```

And from `brag-output`:

```bash
ffmpeg -y -ss 26.5 -i brag.mp4 -frames:v 1 -q:v 2 brag.jpg
ffmpeg -y -i brag.mp4 -map 0:v -c copy work/brag-video-only.mp4
ffmpeg -y -stream_loop 19 -i work/brag-video-only.mp4 -stream_loop 19 -i composition/assets/audio/mix.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a 256k -ar 48000 -t 600 -movflags +faststart brag-loop-10min.mp4
```

The 10-minute file copies the video stream; its sound is encoded once from the
master loop repeated. A plain `-stream_loop 19 -i brag.mp4 -c copy` repeats
AAC's end padding at every join (about 15 ms of silence each time, and the
file runs 600.30 s), because 30 s is not a whole number of AAC frames.

## Sources

- App screens: the app's own widgets rendered by `test/_render/howto_render_test.dart`
  (Live Vitals, Fall Detected and the countdown dialog running), demo data.
- Rooms: the earlier film's illustrations, `video/src/film/illustration` (unchanged).
- Logo: `assets/images/mediwrist_logo.png`. Fonts: Rubik and Public Sans from `assets/fonts`.
- Sound: an original score (`work/score/make-loop.mjs`, FluidSynth with the FluidR3 GM
  soundfont, MIT), the app's siren `android/app/src/main/res/raw/fall_alarm.ogg`,
  the film's phone buzz and key tick.

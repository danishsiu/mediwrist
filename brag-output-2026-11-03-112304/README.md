# MediWrist: the 30-second loop (full /brag run)

`/brag --full --format landscape --duration 30 --tone polished`, 2026-11-03,
rendered with HyperFrames 0.9.8. The plan is `brag-plan.md`, the handoff brief
`composition-brief.md`. Same story and visuals as the slim run in
`../brag-output/`; this one uses /brag's bundled music and effects.

| File | What it is |
|---|---|
| `brag.mp4` | The loop: 1920×1080, 30 fps, 30.000 s, −14.0 LUFS, −2.1 dBTP. The last frame leads into the first. |
| `brag.jpg` | Poster (the settled end card, 26.5 s), not baked into frame 0, so the loop stays seamless (owner's brief). |
| `brag-loop-10min.mp4` | Twenty loops, 600.000 s (git-ignored, 195 MB; remake below). |
| `brag-loop.html` | Plays `brag.mp4` full screen, muted, looping. Keep it next to `brag.mp4`. |
| `start-loop.bat` | Windows: opens `brag-loop.html` full screen in Edge, looping until Alt+F4 (for a whole-day exhibition). Press M for sound. |
| `share-copy.txt` | The caption, plus the music credit (CC BY 4.0) and notes. |
| `composition/` | The HyperFrames project: music, siren and effects as separate tracks. |

## Rebuilding (from this folder)

```bash
python3 work/music/make-music-loop.py      # vol-12 -> a seamless 14-bar, 30.000 s loop (composition/assets/music)
python3 ~/.claude/skills/media-use/audio/scripts/extract-audio-data.py composition/assets/music/mediwrist-loop.wav --fps 30 --bands 8 -o work/music/audio-data.json
#   then rewrite composition/assets/js/audio-data.js from it (see the run's notes in brag-plan.md)
(cd composition && npx --yes hyperframes@0.9.8 check && npx --yes hyperframes@0.9.8 render --quality delivery --crf 12 -o ../work/brag-hf.mp4)
python3 work/mix/master-loop.py            # the composition's own tracks, mixed and mastered as a loop
ffmpeg -y -i work/brag-hf.mp4 -i work/mix/mix-master.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a 256k -ar 48000 -t 30 -movflags +faststart brag.mp4
ffmpeg -y -ss 26.5 -i brag.mp4 -frames:v 1 -q:v 2 brag.jpg
ffmpeg -y -i brag.mp4 -map 0:v -c copy work/brag-video-only.mp4
ffmpeg -y -stream_loop 19 -i work/brag-video-only.mp4 -stream_loop 19 -i work/mix/mix-master.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a 256k -ar 48000 -t 600 -movflags +faststart brag-loop-10min.mp4
```

The render's own sound is the same mix (−24.0 LUFS, sample-aligned); it is
replaced by the loop-mastered one so the level and true peak are exact and
the limiter runs continuously across the join. The 10-minute file copies the
video stream and encodes its sound once from the repeated master, because a
plain `-stream_loop -c copy` leaves AAC's end padding (about 15 ms of
silence) at every join.

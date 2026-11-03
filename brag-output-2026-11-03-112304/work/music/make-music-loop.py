#!/usr/bin/env python3
"""The brag's music bed as a seamless 30-second loop.

/brag's bundled track for the polished tone, "Happy Beats / Business Moves
Vol. 12" by Sascha Ende (ende.app, CC BY 4.0), cut to exactly 14 bars (56
beats from the bundled cue preset), the stretch where the bar after the cut
sounds most like the bar it loops back to. Then:

- time-stretched (pitch kept, ffmpeg atempo) by under 2 % so the 14 bars
  last exactly 30.000 s;
- the music that would have followed the last bar crossfaded into the first
  bar (equal power, 0.35 s), so the join is the track's own continuation;
- rotated so beats of the strongest bar position land on 9.00 s (the hard
  cut into the fall) and 24.00 s (the logo).

Writes ../../composition/assets/music/mediwrist-loop.wav and beats.json
(the loop's beat grid on the video's clock).

    python3 make-music-loop.py
"""

import json
import os
import subprocess

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
SKILL = os.path.join(HERE, "..", "..", "..", ".claude", "skills", "brag", "assets", "music")
TRACK = os.path.join(SKILL, "happy-beats-business-moves-vol-12-by-ende-dot-app.mp3")
CUES = os.path.join(SKILL, "cues", "happy-beats-business-moves-vol-12-by-ende-dot-app.music-cues.json")
OUT = os.path.join(HERE, "..", "..", "composition", "assets", "music")
SR = 48000
LOOP = 30.0
BEATS = 56
FADE = 0.35
# Where the strongest beat of the bar lands on the video's clock.
LOCK = 9.0


def decode(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).copy()


def write(path, x):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "2", "-ar", str(SR), "-i", "-", "-c:a", "pcm_s24le", path], input=x.astype(np.float32).tobytes(), check=True)


def spectrum(x):
    """A coarse magnitude spectrum of a mono slice."""
    m = x.mean(axis=1)
    m = m * np.hanning(len(m))
    s = np.abs(np.fft.rfft(m))
    bands = np.array_split(s[: len(s) // 2], 64)
    return np.log1p(np.array([b.mean() for b in bands]))


audio = decode(TRACK)
cues = json.load(open(CUES))
beats = np.array([b["time"] for b in cues["beats"]])
intensity = np.array([b.get("intensity", 0.0) for b in cues["beats"]])
# The bar position with the most weight (from the preset's beat intensities).
strong_phase = int(np.argmax([intensity[p::4].mean() for p in range(4)]))

# The best 56-beat stretch in the steady part of the track: the bar after it
# should sound like the bar it loops back to.
best = None
window = int(1.0 * SR)
for i in range(len(beats) - BEATS):
    start, end = beats[i], beats[i + BEATS]
    if start < 30 or end > 100:
        continue
    a = spectrum(audio[int(start * SR): int(start * SR) + window])
    b = spectrum(audio[int(end * SR): int(end * SR) + window])
    score = float(np.corrcoef(a, b)[0, 1])
    if best is None or score > best[0]:
        best = (score, i)
score, first = best
start, end = beats[first], beats[first + BEATS]
length = end - start
ratio = length / LOOP
print(f"14 bars from {start:.3f} s to {end:.3f} s ({length:.3f} s), match {score:.3f}; tempo x{ratio:.5f}")

# Cut with the tail that follows, stretch, crossfade the tail into the head.
segment = audio[int(start * SR): int((end + FADE / ratio * 1.05 + 0.05) * SR)]
tmp_in = os.path.join(HERE, "segment.wav")
tmp_out = os.path.join(HERE, "segment-stretched.wav")
write(tmp_in, segment)
subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp_in, "-af", f"atempo={ratio:.6f}", "-c:a", "pcm_f32le", tmp_out], check=True)
stretched = decode(tmp_out)
n = int(round(LOOP * SR))
f = int(round(FADE * SR))
loop = stretched[:n].copy()
tail = stretched[n: n + f]
u = np.linspace(0, np.pi / 2, f)[:, None]
loop[:f] = loop[:f] * np.sin(u) + tail * np.cos(u)

# The loop's beats on its own clock; rotate so a strong-phase beat lands on LOCK.
grid = (beats[first: first + BEATS] - start) / ratio
strong = [j for j in range(BEATS) if (first + j) % 4 == strong_phase]
target = min(strong, key=lambda j: abs(grid[j] - LOCK))
shift = (LOCK - grid[target]) % LOOP
k = int(round(shift * SR))
loop = np.concatenate([loop[n - k:], loop[: n - k]])
video_beats = sorted(((grid + shift) % LOOP).round(3).tolist())
strong_times = sorted(((grid[strong] + shift) % LOOP).round(3).tolist())

os.makedirs(OUT, exist_ok=True)
write(os.path.join(OUT, "mediwrist-loop.wav"), loop)
json.dump(
    {
        "source": os.path.basename(TRACK),
        "sourceStart": round(float(start), 3),
        "sourceEnd": round(float(end), 3),
        "tempoRatio": round(ratio, 6),
        "bpm": round(60 * BEATS / LOOP, 3),
        "rotation": round(shift, 3),
        "beats": video_beats,
        "strongPhaseBeats": strong_times,
    },
    open(os.path.join(HERE, "beats.json"), "w"),
    indent=1,
)
os.remove(tmp_in)
os.remove(tmp_out)
seam = np.abs(loop[0] - loop[-1]).max()
print(f"rotation {shift:.3f} s; strong beats at {[t for t in strong_times if 8 < t < 25]}; seam jump {seam:.4f}")

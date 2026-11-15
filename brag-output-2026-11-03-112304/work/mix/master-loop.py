#!/usr/bin/env python3
"""The delivered sound: the composition's own audio tracks, mixed exactly as
its <audio> elements say (start, length, volume, fades, volume envelope),
then mastered as a loop to -14 LUFS integrated, true peak at most -1 dBTP.

The limiter runs over three copies of the 30 s mix and the middle one is
kept, so it is continuous across the join; one constant gain then sets the
loudness. Also reports the siren against the music under it.

    python3 master-loop.py            # writes mix-master.wav beside this file
"""

import html
import json
import os
import re
import subprocess

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
COMP = os.path.join(HERE, "..", "..", "composition")
SR = 48000
LOOP = 30.0
N = int(LOOP * SR)
TARGET = -14.0
MAX_TP = -1.0


def decode(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).copy()


def write(path, x, codec="pcm_f32le"):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "2", "-ar", str(SR), "-i", "-", "-c:a", codec, path], input=x.astype(np.float32).tobytes(), check=True)


def loudness(path, extra=()):
    log = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", *extra, "-i", path, "-af", "ebur128=peak=true", "-f", "null", "-"], capture_output=True, text=True).stderr
    summary = log[log.rfind("Summary:"):]
    get = lambda label: float(re.search(label + r":\s+(-?[\d.]+|-inf)", summary).group(1))
    return {"I": get("I"), "LRA": get("LRA"), "TP": get("Peak")}


def clips():
    page = open(os.path.join(COMP, "index.html")).read()
    for tag in re.findall(r"<audio\b(.*?)>", page, re.S):
        attr = {k: html.unescape(v) for k, v in re.findall(r'([\w-]+)=["\']((?:(?!["\']\s|["\']$).)*?)["\'](?=\s|$)', tag.strip(), re.S)}
        yield attr


def envelope(points, length):
    t = np.arange(length) / SR
    ts = np.array([p["t"] for p in points])
    vs = np.array([p["v"] for p in points])
    return np.interp(t, ts, vs)


def place(attr):
    src = decode(os.path.join(COMP, attr["src"]))
    start = float(attr["data-start"])
    length = int(round(float(attr.get("data-duration", len(src) / SR)) * SR))
    x = np.zeros((length, 2), np.float32)
    x[: min(length, len(src))] = src[:length]
    gain = np.full(length, float(attr.get("data-volume", 1)))
    if "data-automation" in attr:
        lanes = json.loads(attr["data-automation"])["lanes"]
        for lane in lanes:
            if lane["target"] == "volume":
                gain *= envelope(lane["points"], length)
    fi, fo = float(attr.get("data-fade-in", 0)), float(attr.get("data-fade-out", 0))
    if fi:
        gain[: int(fi * SR)] *= np.linspace(0, 1, int(fi * SR))
    if fo:
        gain[length - int(fo * SR):] *= np.linspace(1, 0, int(fo * SR))
    out = np.zeros((N, 2), np.float32)
    s = int(round(start * SR))
    out[s: s + length] += (x * gain[:, None])[: N - s]
    return out


stems = {a["id"]: place(a) for a in clips()}
mix = sum(stems.values())
print("tracks:", ", ".join(stems))

# The siren against the music under it.
tmp = os.path.join(HERE, "tmp.wav")
w0, w1 = int(9.02 * SR), int(10.62 * SR)
write(tmp, stems["siren"][w0:w1])
siren = loudness(tmp)["I"]
write(tmp, stems["music"][w0:w1])
music = loudness(tmp)["I"]
print(f"siren {siren:.1f} LUFS over the music under it {music:.1f} LUFS: {siren - music:+.1f} LU")

# Master as a loop.
x3 = np.concatenate([mix, mix, mix])
x3_path = os.path.join(HERE, "x3.wav")
write(x3_path, x3)
write(tmp, mix)
before = loudness(tmp)
ceiling = -2.2
for attempt in range(6):
    gain = TARGET - before["I"]
    for _ in range(2):
        limit = min(1.0, 10 ** ((ceiling - gain) / 20))
        limited_path = os.path.join(HERE, "limited-x3.wav")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", x3_path, "-af", f"alimiter=limit={limit:.5f}:attack=5:release=60:level=false:latency=true", "-c:a", "pcm_f32le", limited_path], check=True)
        middle = decode(limited_path)[N: 2 * N]
        write(tmp, middle)
        gain = TARGET - loudness(tmp)["I"]
    master = middle * (10 ** (gain / 20))
    out = os.path.join(HERE, "mix-master.wav")
    write(out, master, "pcm_s24le")
    result = loudness(out)
    print(f"attempt {attempt + 1}: ceiling {ceiling:.1f} dBFS, gain {gain:+.2f} dB -> {result['I']:.1f} LUFS, true peak {result['TP']:.1f} dBTP, LRA {result['LRA']:.1f} LU")
    if result["TP"] <= MAX_TP - 0.3 and abs(result["I"] - TARGET) <= 0.3:
        break
    ceiling -= 0.5
for f in ("tmp.wav", "x3.wav", "limited-x3.wav"):
    os.remove(os.path.join(HERE, f))
seam = np.abs(master[0] - master[-1]).max()
step = np.median(np.abs(np.diff(master, axis=0)).max(axis=1))
print(f"mix before mastering {before['I']:.1f} LUFS; seam jump {seam:.4f} (median sample step {step:.4f})")

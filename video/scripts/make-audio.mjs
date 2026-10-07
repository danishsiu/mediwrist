// Synthesises the score and the sound effects into public/audio, so the video
// needs no licensed or downloaded audio. Run: node scripts/make-audio.mjs
//
// The score follows the edit (times in seconds, see src/timeline.ts):
//   0–8     intro: felt piano and pad, A minor, a swell into the reveal
//   8–26    MediWrist: impact, then pluck arpeggio, bass and drums, C major
//   26–29   "beyond monitoring": the beat drops out, suspense
//   29–41   the fall: D minor pulse, heartbeat, a riser into the countdown
//   41–45.5 countdown: a clock tick for every second shown on screen
//   45.5–54 the call goes through: resolves to F, full beat returns
//   54.5–60 the logo: impact, C major, piano, ring out
import {mkdirSync, writeFileSync} from 'node:fs';

const SR = 44100;
const OUT = new URL('../public/audio/', import.meta.url);
mkdirSync(OUT, {recursive: true});

const DUR = 60;
const N = DUR * SR;
const midi = (n) => 440 * Math.pow(2, (n - 69) / 12);
const clamp = (x, a, b) => Math.max(a, Math.min(b, x));
const smooth = (t) => t * t * (3 - 2 * t);
let seed = 7;
const rand = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296) * 2 - 1;

const stereo = (n = N) => [new Float32Array(n), new Float32Array(n)];

// ---------- building blocks ----------
class Biquad {
  constructor(type, f, q = 0.707) {
    this.type = type;
    this.x1 = this.x2 = this.y1 = this.y2 = 0;
    this.set(f, q);
  }
  set(f, q = this.q) {
    this.q = q;
    const w = (2 * Math.PI * clamp(f, 20, SR * 0.45)) / SR;
    const c = Math.cos(w);
    const a = Math.sin(w) / (2 * q);
    let b0, b1, b2;
    if (this.type === 'lp') [b0, b1, b2] = [(1 - c) / 2, 1 - c, (1 - c) / 2];
    else if (this.type === 'hp') [b0, b1, b2] = [(1 + c) / 2, -(1 + c), (1 + c) / 2];
    else [b0, b1, b2] = [a, 0, -a];
    const a0 = 1 + a;
    this.b0 = b0 / a0;
    this.b1 = b1 / a0;
    this.b2 = b2 / a0;
    this.a1 = (-2 * c) / a0;
    this.a2 = (1 - a) / a0;
  }
  run(x) {
    const y = this.b0 * x + this.b1 * this.x1 + this.b2 * this.x2 - this.a1 * this.y1 - this.a2 * this.y2;
    this.x2 = this.x1;
    this.x1 = x;
    this.y2 = this.y1;
    this.y1 = y;
    return y;
  }
}

// Band-limited saw tables, one per octave, so high notes don't alias.
const TABLE = 4096;
const sawTables = new Map();
const sawTable = (f) => {
  const oct = Math.max(0, Math.ceil(Math.log2(f / 40)));
  if (!sawTables.has(oct)) {
    const top = 40 * Math.pow(2, oct);
    const H = Math.max(1, Math.floor(17000 / top));
    const t = new Float32Array(TABLE);
    for (let h = 1; h <= H; h++) for (let i = 0; i < TABLE; i++) t[i] += Math.sin((2 * Math.PI * h * i) / TABLE) / h;
    for (let i = 0; i < TABLE; i++) t[i] *= 0.55;
    sawTables.set(oct, t);
  }
  return sawTables.get(oct);
};
const read = (t, ph) => t[(ph * TABLE) & (TABLE - 1)];

const add = (buf, i, l, r) => {
  if (i >= 0 && i < N) {
    buf[0][i] += l;
    buf[1][i] += r;
  }
};

// ---------- instruments ----------
// Warm pad: three detuned saws per note through a slowly moving low-pass.
const pad = (bus, notes, t0, t1, {level = 0.05, cutoff = 1400, att = 0.8, rel = 1.4, cutoffEnd} = {}) => {
  notes.forEach((n, k) => {
    const pan = 0.5 + ((k / Math.max(1, notes.length - 1)) - 0.5) * 0.7;
    [-7, 0, 7].forEach((cents, d) => {
      const f = midi(n) * Math.pow(2, cents / 1200);
      const tab = sawTable(f);
      const lp = new Biquad('lp', cutoff, 0.8);
      let ph = (k * 0.37 + d * 0.21) % 1;
      const i0 = Math.floor(t0 * SR);
      const i1 = Math.min(N, Math.floor((t1 + rel) * SR));
      const p = clamp(pan + (d - 1) * 0.15, 0, 1);
      for (let i = i0; i < i1; i++) {
        const t = i / SR;
        if ((i - i0) % 64 === 0) {
          const u = clamp((t - t0) / Math.max(0.01, t1 - t0), 0, 1);
          lp.set((cutoffEnd ? cutoff + (cutoffEnd - cutoff) * u : cutoff) * (1 + 0.08 * Math.sin(t * 0.7 + k)));
        }
        const env = smooth(clamp((t - t0) / att, 0, 1)) * (t > t1 ? Math.exp(-(t - t1) / (rel / 3)) : 1);
        ph += f / SR;
        const v = lp.run(read(tab, ph)) * env * level;
        add(bus, i, v * (1 - p) * 1.4, v * p * 1.4);
      }
    });
  });
};

// Felt piano: inharmonic partials, the higher ones dying first, a soft hammer.
const piano = (bus, n, t0, vel = 0.6, {len = 3.2, pan = 0.5, bright = 1} = {}) => {
  const f = midi(n);
  const i0 = Math.floor(t0 * SR);
  const L = Math.floor(len * SR);
  const lp = new Biquad('lp', 2600 * bright + vel * 1800, 0.7);
  for (let j = 0; j < L; j++) {
    const t = j / SR;
    let v = 0;
    for (let h = 1; h <= 7; h++) {
      const fh = f * h * Math.sqrt(1 + 0.00035 * h * h);
      if (fh > 16000) break;
      v += (Math.sin(2 * Math.PI * fh * t + h) / (h * 1.25)) * Math.exp(-t * (0.9 + h * 0.75));
    }
    const hammer = j < 400 ? rand() * Math.exp(-j / 60) * 0.25 : 0;
    const env = Math.min(1, t / 0.004);
    const y = lp.run((v + hammer) * env * vel * 0.16);
    add(bus, i0 + j, y * (1.15 - pan), y * (0.15 + pan));
  }
};

// Synth pluck: a saw with a snapping filter envelope.
const pluck = (bus, n, t0, vel = 0.5, pan = 0.5) => {
  const f = midi(n);
  const tab = sawTable(f);
  const lp = new Biquad('lp', 4000, 1.4);
  const i0 = Math.floor(t0 * SR);
  const L = Math.floor(0.9 * SR);
  let ph = 0;
  for (let j = 0; j < L; j++) {
    const t = j / SR;
    if (j % 32 === 0) lp.set(500 + 5200 * Math.exp(-t * 14) * vel);
    ph += f / SR;
    const y = lp.run(read(tab, ph)) * Math.min(1, t / 0.002) * Math.exp(-t * 5.5) * vel * 0.2;
    add(bus, i0 + j, y * (1 - pan) * 1.4, y * pan * 1.4);
  }
};

// Bass: a sine with a filtered saw on top, short and round.
const bass = (bus, n, t0, dur, vel = 0.7) => {
  const f = midi(n);
  const tab = sawTable(f);
  const lp = new Biquad('lp', 420, 0.9);
  const i0 = Math.floor(t0 * SR);
  const L = Math.floor((dur + 0.08) * SR);
  let ph = 0;
  for (let j = 0; j < L; j++) {
    const t = j / SR;
    ph += f / SR;
    const env = Math.min(1, t / 0.006) * (t > dur ? Math.exp(-(t - dur) / 0.02) : 1) * (0.75 + 0.25 * Math.exp(-t * 8));
    const y = (Math.sin(2 * Math.PI * ph) * 0.8 + lp.run(read(tab, ph)) * 0.5) * env * vel * 0.15;
    add(bus, i0 + j, y, y);
  }
};

const kick = (bus, t0, vel = 1) => {
  const i0 = Math.floor(t0 * SR);
  let ph = 0;
  for (let j = 0; j < 0.45 * SR; j++) {
    const t = j / SR;
    ph += (48 + 110 * Math.exp(-t * 32)) / SR;
    const y = (Math.sin(2 * Math.PI * ph) * Math.exp(-t * 7.5) + (j < 200 ? rand() * Math.exp(-j / 30) * 0.3 : 0)) * vel * 0.55;
    add(bus, i0 + j, y, y);
  }
};
const clap = (bus, t0, vel = 1) => {
  const i0 = Math.floor(t0 * SR);
  const bp = new Biquad('bp', 1500, 0.9);
  for (let j = 0; j < 0.3 * SR; j++) {
    const t = j / SR;
    const bursts = [0, 0.011, 0.022].reduce((s, o) => s + (t >= o ? Math.exp(-(t - o) * (o === 0.022 ? 18 : 140)) : 0), 0);
    const y = bp.run(rand()) * bursts * vel * 0.4;
    add(bus, i0 + j, y * 0.9, y * 1.1);
  }
};
const hat = (bus, t0, vel = 1, open = false, pan = 0.6) => {
  const i0 = Math.floor(t0 * SR);
  const hp = new Biquad('hp', 7500, 0.7);
  const L = (open ? 0.25 : 0.06) * SR;
  for (let j = 0; j < L; j++) {
    const y = hp.run(rand()) * Math.exp(-(j / SR) * (open ? 14 : 70)) * vel * 0.16;
    add(bus, i0 + j, y * (1 - pan) * 2, y * pan * 2);
  }
};
const shaker = (bus, t0, vel = 1) => {
  const i0 = Math.floor(t0 * SR);
  const bp = new Biquad('bp', 6000, 1.2);
  for (let j = 0; j < 0.09 * SR; j++) {
    const t = j / SR;
    const y = bp.run(rand()) * Math.sin(Math.PI * clamp(t / 0.09, 0, 1)) * vel * 0.18;
    add(bus, i0 + j, y * 1.2, y * 0.8);
  }
};
// Rising noise swell, opening up as it climbs.
const riser = (bus, t0, t1, vel = 1) => {
  const bp = new Biquad('bp', 300, 2);
  const i0 = Math.floor(t0 * SR);
  const i1 = Math.floor(t1 * SR);
  for (let i = i0; i < i1; i++) {
    const u = (i - i0) / (i1 - i0);
    if ((i - i0) % 64 === 0) bp.set(300 + 7000 * u * u, 1.5);
    const y = bp.run(rand()) * u * u * vel * 0.35;
    add(bus, i, y * (1 - u * 0.3), y * (0.7 + u * 0.3));
  }
};
// Cinematic hit: sub drop, a body thump and a long noise tail.
const impact = (bus, t0, vel = 1) => {
  const i0 = Math.floor(t0 * SR);
  const lp = new Biquad('lp', 2500, 0.7);
  let ph = 0;
  for (let j = 0; j < 3 * SR; j++) {
    const t = j / SR;
    ph += (32 + 60 * Math.exp(-t * 6)) / SR;
    if (j % 64 === 0) lp.set(300 + 3000 * Math.exp(-t * 3));
    const y = (Math.sin(2 * Math.PI * ph) * Math.exp(-t * 1.6) * 0.9 + lp.run(rand()) * Math.exp(-t * 2.2) * 0.35) * vel * 0.6;
    add(bus, i0 + j, y, y);
  }
};
const tick = (bus, t0, vel = 1) => {
  const i0 = Math.floor(t0 * SR);
  const bp = new Biquad('bp', 3200, 4);
  for (let j = 0; j < 0.05 * SR; j++) {
    const y = bp.run(rand()) * Math.exp(-(j / SR) * 120) * vel * 0.9 + Math.sin(2 * Math.PI * 1800 * (j / SR)) * Math.exp(-(j / SR) * 200) * vel * 0.15;
    add(bus, i0 + j, y, y);
  }
};
const heartbeat = (bus, t0, vel = 1) => {
  for (const [o, v] of [[0, 1], [0.2, 0.7]]) {
    const i0 = Math.floor((t0 + o) * SR);
    let ph = 0;
    for (let j = 0; j < 0.25 * SR; j++) {
      const t = j / SR;
      ph += (40 + 30 * Math.exp(-t * 25)) / SR;
      const y = Math.sin(2 * Math.PI * ph) * Math.exp(-t * 16) * v * vel * 0.5;
      add(bus, i0 + j, y, y);
    }
  }
};

// Freeverb: eight damped combs and four all-passes per side.
const freeverb = ([inL, inR], room = 0.84, damp = 0.25) => {
  const combs = [1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617];
  const aps = [556, 441, 341, 225];
  const side = (input, spread) => {
    const out = new Float32Array(N);
    for (const len0 of combs) {
      const len = len0 + spread;
      const buf = new Float32Array(len);
      let idx = 0;
      let store = 0;
      for (let i = 0; i < N; i++) {
        const y = buf[idx];
        store = y * (1 - damp) + store * damp;
        buf[idx] = input[i] * 0.015 + store * room;
        idx = idx + 1 === len ? 0 : idx + 1;
        out[i] += y;
      }
    }
    for (const len0 of aps) {
      const len = len0 + spread;
      const buf = new Float32Array(len);
      let idx = 0;
      for (let i = 0; i < N; i++) {
        const b = buf[idx];
        const y = -out[i] + b;
        buf[idx] = out[i] + b * 0.5;
        idx = idx + 1 === len ? 0 : idx + 1;
        out[i] = y;
      }
    }
    return out;
  };
  return [side(inL, 0), side(inR, 23)];
};

// ---------- the score ----------
const music = stereo(); // pads, piano, plucks, bass: ducked by the kick
const drums = stereo();
const fx = stereo(); // risers, impacts, ticks
const kicks = [];
const K = (t, v = 1) => {
  kick(drums, t, v);
  kicks.push(t);
};

const CH = {
  Am: [57, 60, 64, 69],
  F: [53, 57, 60, 65],
  C: [55, 60, 64, 67],
  G: [55, 59, 62, 67],
  Dm: [57, 62, 65, 69],
  Bb: [58, 62, 65, 70],
  Gm: [55, 58, 62, 67],
  A: [57, 61, 64, 69],
  Cadd9: [55, 60, 62, 64, 67],
};
const ROOT = {Am: 45, F: 41, C: 48, G: 43, Dm: 38, Bb: 46, Gm: 43, A: 45, Cadd9: 36};

// 0–8: intro
[
  ['Am', 0],
  ['F', 2],
  ['C', 4],
  ['G', 6],
].forEach(([c, t]) => {
  pad(music, CH[c], t, t + 2, {level: 0.03, cutoff: 900, att: t === 0 ? 2 : 0.6, rel: 1});
  const notes = CH[c].map((n) => n + 12);
  [0, 1, 2, 1, 3, 2].forEach((k, j) => piano(music, notes[k], t + 0.15 + j * 0.31, 0.38 + (j === 0 ? 0.12 : 0), {pan: 0.3 + 0.1 * k}));
  piano(music, ROOT[c] + 12, t + 0.15, 0.45, {len: 2.5, pan: 0.45});
});
riser(fx, 6.4, 8.0, 0.9);

// 8–26.2: MediWrist, C G Am F at 100 bpm
const BEAT = 0.6;
const BAR = BEAT * 4;
impact(fx, 8.0, 1);
const prog = ['C', 'G', 'Am', 'F'];
for (let b = 0; b < 8; b++) {
  const t = 8.0 + b * BAR;
  if (t >= 26.2) break;
  const c = prog[b % 4];
  const end = Math.min(t + BAR, 26.2);
  pad(music, CH[c], t, end, {level: 0.032, cutoff: b < 3 ? 1200 + b * 300 : 2200, att: 0.25, rel: 0.6});
  for (let s = 0; s < 8; s++) {
    const ts = t + s * (BEAT / 2);
    if (ts >= 26.2) break;
    bass(music, ROOT[c] + (s % 2 ? 12 : 0), ts, BEAT / 2 - 0.04, s % 2 ? 0.45 : 0.75);
    const tones = CH[c].map((n) => n + 12);
    const pattern = [0, 2, 1, 3, 2, 1, 3, 2];
    pluck(music, tones[pattern[s]], ts, b === 0 ? 0.3 + s * 0.04 : 0.55, s % 2 ? 0.3 : 0.7);
  }
  for (let q = 0; q < 4; q++) {
    const tq = t + q * BEAT;
    if (tq >= 26.2) break;
    if (b < 3 ? q % 2 === 0 : true) K(tq, q === 0 ? 1 : 0.85);
    if (b >= 3 && q % 2 === 1) clap(drums, tq, 0.8);
    shaker(drums, tq + BEAT / 2, 0.8);
    if (b >= 3) hat(drums, tq + BEAT / 2, 0.8, q === 3);
  }
  // A piano line sings over the second half.
  if (b >= 4) [0, 1.2].forEach((o, j) => piano(music, CH[c][3] + 12 + (j ? -3 : 0), t + o, 0.42, {pan: 0.6, bright: 1.2}));
}
riser(fx, 14.9, 16.4, 0.5);

// 26.2–29: beyond monitoring
pad(music, CH.Dm, 26.2, 29, {level: 0.04, cutoff: 700, cutoffEnd: 1600, att: 0.3, rel: 0.8});
impact(fx, 26.2, 0.45);
riser(fx, 27.6, 29.0, 0.6);

// 29–41: the fall
[
  ['Dm', 29],
  ['Bb', 32],
  ['Gm', 35],
  ['A', 38],
].forEach(([c, t]) => {
  pad(music, CH[c], t, t + 3, {level: 0.036, cutoff: 900, cutoffEnd: 1500, att: 0.4, rel: 0.6});
  for (let s = 0; s < 10; s++) bass(music, ROOT[c] - (ROOT[c] > 44 ? 12 : 0) + 12, t + s * 0.3, 0.2, 0.55 + 0.1 * (s % 2));
});
for (let t = 31.6; t < 40.8; t += 0.85) heartbeat(drums, t, 0.55);
for (let t = 34.0; t < 41; t += 0.3) hat(drums, t, 0.45, false, 0.45);
riser(fx, 39.2, 41.0, 0.8);

// 41–45.5: countdown, one tick per number shown (30, 29, 28, then 27 → 0 fast)
pad(music, CH.A, 41, 45.5, {level: 0.03, cutoff: 800, cutoffEnd: 2400, att: 0.2, rel: 0.4});
for (let t = 41; t < 45.5; t += 0.3) bass(music, 45 - 12 + 12, t, 0.18, 0.5);
const ticks = [41, 42, 43, 44];
for (let n = 26; n >= 0; n--) ticks.push(44 + 1.5 * Math.sqrt(1 - n / 27));
ticks.forEach((t, i) => tick(fx, t, i < 4 ? 0.9 : 0.55));
riser(fx, 43.6, 45.5, 0.9);

// 45.5–54.5: the call connects, the music opens up
impact(fx, 45.5, 0.6);
const lift = [
  ['F', 45.5],
  ['C', 47.9],
  ['Am', 50.3],
  ['G', 52.7],
];
lift.forEach(([c, t], b) => {
  const end = b === 3 ? 54.5 : t + BAR;
  pad(music, CH[c], t, end, {level: 0.036, cutoff: 1800 + b * 300, att: 0.2, rel: 0.5});
  for (let s = 0; s * (BEAT / 2) < end - t - 0.01; s++) {
    const ts = t + s * (BEAT / 2);
    bass(music, ROOT[c] + (s % 2 ? 12 : 0), ts, BEAT / 2 - 0.04, s % 2 ? 0.45 : 0.75);
    const tones = CH[c].map((n) => n + 12);
    pluck(music, tones[[0, 2, 1, 3, 2, 1, 3, 2][s % 8]], ts, 0.5, s % 2 ? 0.3 : 0.7);
  }
  for (let q = 0; q * BEAT < end - t - 0.01; q++) {
    const tq = t + q * BEAT;
    if (b >= 1 || q % 2 === 0) K(tq, 0.9);
    if (b >= 1 && q % 2 === 1) clap(drums, tq, 0.85);
    hat(drums, tq + BEAT / 2, 0.8, q === 3);
    shaker(drums, tq + BEAT / 4, 0.5);
  }
  piano(music, CH[c][3] + 12, t, 0.45, {pan: 0.6, bright: 1.2});
  piano(music, CH[c][2] + 12, t + 1.2, 0.38, {pan: 0.4, bright: 1.2});
});
riser(fx, 53.2, 54.5, 0.9);

// 54.5–60: logo
impact(fx, 54.5, 1);
pad(music, CH.Cadd9, 54.5, 58.2, {level: 0.042, cutoff: 2200, cutoffEnd: 900, att: 0.05, rel: 1.8});
bass(music, 36, 54.5, 3.2, 0.7);
[76, 72, 74, 79, 76].forEach((n, j) => piano(music, n, 54.6 + j * 0.42, 0.45 - j * 0.03, {len: 4, pan: 0.4 + j * 0.05, bright: 1.1}));
piano(music, 60, 54.55, 0.5, {len: 5});
piano(music, 64, 54.55, 0.4, {len: 5});

// ---------- mix ----------
// Kick-driven sidechain on the musical bed: the pump that makes it move.
const duck = new Float32Array(N).fill(1);
for (const t of kicks) {
  const i0 = Math.floor(t * SR);
  for (let j = 0; j < 0.4 * SR && i0 + j < N; j++) duck[i0 + j] = Math.min(duck[i0 + j], 1 - 0.45 * Math.exp(-(j / SR) / 0.09));
}
for (let i = 0; i < N; i++) {
  music[0][i] *= duck[i];
  music[1][i] *= duck[i];
}
const send = [new Float32Array(N), new Float32Array(N)];
for (let c = 0; c < 2; c++) for (let i = 0; i < N; i++) send[c][i] = music[c][i] * 0.9 + fx[c][i] * 0.6 + drums[c][i] * 0.12;
const [rL, rR] = freeverb(send, 0.86, 0.3);

const L = new Float32Array(N);
const R = new Float32Array(N);
const hpL = new Biquad('hp', 28);
const hpR = new Biquad('hp', 28);
for (let i = 0; i < N; i++) {
  const t = i / SR;
  const g = smooth(clamp(t / 0.6, 0, 1)) * smooth(clamp((DUR - t) / 2.5, 0, 1));
  L[i] = hpL.run(music[0][i] + drums[0][i] * 0.9 + fx[0][i] + rL[i] * 0.55) * g;
  R[i] = hpR.run(music[1][i] + drums[1][i] * 0.9 + fx[1][i] + rR[i] * 0.55) * g;
}

// Normalise, then a soft limiter so peaks round off instead of clipping.
const master = (chs, drive = 1.5, ceiling = 0.9) => {
  let m = 0;
  for (const c of chs) for (const x of c) m = Math.max(m, Math.abs(x));
  return chs.map((c) => c.map((x) => (Math.tanh((x / m) * drive) / Math.tanh(drive)) * ceiling));
};

const writeWav = (name, Lc, Rc = Lc) => {
  const n = Lc.length;
  const buf = Buffer.alloc(44 + n * 4);
  buf.write('RIFF', 0);
  buf.writeUInt32LE(36 + n * 4, 4);
  buf.write('WAVEfmt ', 8);
  buf.writeUInt32LE(16, 16);
  buf.writeUInt16LE(1, 20);
  buf.writeUInt16LE(2, 22);
  buf.writeUInt32LE(SR, 24);
  buf.writeUInt32LE(SR * 4, 28);
  buf.writeUInt16LE(4, 32);
  buf.writeUInt16LE(16, 34);
  buf.write('data', 36);
  buf.writeUInt32LE(n * 4, 40);
  for (let i = 0; i < n; i++) {
    buf.writeInt16LE(Math.round(clamp(Lc[i], -1, 1) * 32767), 44 + i * 4);
    buf.writeInt16LE(Math.round(clamp(Rc[i], -1, 1) * 32767), 46 + i * 4);
  }
  writeFileSync(new URL(name, OUT), buf);
};
const [mL, mR] = master([L, R]);
writeWav('music.wav', mL, mR);

// ---------- sound effects ----------
const sfx = (seconds, fn) => {
  const out = new Float32Array(Math.floor(seconds * SR));
  for (let i = 0; i < out.length; i++) out[i] = fn(i / SR, i);
  return out;
};
const bell = (t, f, at = 0, decay = 4.5) => {
  const x = t - at;
  if (x < 0) return 0;
  return Math.min(1, x / 0.003) * Math.exp(-x * decay) * (Math.sin(2 * Math.PI * f * x) + 0.3 * Math.sin(2 * Math.PI * f * 2.76 * x) * Math.exp(-x * 8));
};
const saveFx = (name, mono, peak = 0.8) => {
  let m = 0;
  for (const x of mono) m = Math.max(m, Math.abs(x));
  const s = mono.map((x) => (x / m) * peak);
  writeWav(name, s, s);
};
// A phone notification: two bright notes, rising.
saveFx('notify.wav', sfx(1.4, (t) => bell(t, midi(83), 0, 6) + bell(t, midi(88), 0.11, 5) * 0.9), 0.7);
// A soft UI data blip.
saveFx('blip.wav', sfx(0.5, (t) => bell(t, 1568, 0, 9) * 0.7 + bell(t, 2093, 0.05, 9) * 0.5), 0.5);
// The fall alarm: urgent but not shrill, three two-tone pulses.
saveFx('alert.wav', sfx(2.0, (t) => [0, 0.5, 1.0].reduce((s, o) => s + bell(t, midi(84), o, 7) + bell(t, midi(79), o + 0.14, 7) * 0.85, 0)), 0.75);
// A body landing on a rug, kept soft.
saveFx('thud.wav', sfx(0.7, (t, i) => Math.sin(2 * Math.PI * (68 - 30 * t) * t) * Math.exp(-t * 10) + rand() * Math.exp(-t * 45) * 0.25), 0.7);
// Air past the camera.
{
  const bp = new Biquad('bp', 400, 0.8);
  saveFx('whoosh.wav', sfx(0.9, (t) => {
    const u = clamp(t / 0.8, 0, 1);
    bp.set(300 + 2500 * Math.sin(Math.PI * u), 0.8);
    return bp.run(rand()) * Math.sin(Math.PI * u) ** 2;
  }), 0.45);
}
// Ring-back tone the caller hears: 440 + 480 Hz, two seconds on.
saveFx('ringback.wav', sfx(2.2, (t) => (t < 2 ? Math.min(1, t / 0.02, (2 - t) / 0.02) : 0) * (Math.sin(2 * Math.PI * 440 * t) + Math.sin(2 * Math.PI * 480 * t))), 0.35);
// Call connected.
saveFx('connect.wav', sfx(1.0, (t) => bell(t, midi(76), 0, 6) * 0.8 + bell(t, midi(83), 0.09, 5)), 0.6);
// A key press on screen.
saveFx('tap.wav', sfx(0.08, (t) => rand() * Math.exp(-t * 160) * 0.6 + Math.sin(2 * Math.PI * 900 * t) * Math.exp(-t * 90)), 0.35);
console.log('audio written');

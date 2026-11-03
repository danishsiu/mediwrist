// The brag loop's sound: an original score written to the 30-second edit
// (brag-plan.md), the app's own fall siren, the phone's buzz and a key tick,
// mixed and mastered as a loop. Writes ../../composition/assets/audio/mix.wav.
//
//   node make-loop.mjs
//
// Needs FluidSynth with the FluidR3 GM soundfont (MIT licence; on Ubuntu
// `apt-get install fluidsynth fluid-soundfont-gm`) and ffmpeg.
//
// 60 bpm in 3/4: a beat is 1 s, a bar 3 s, and the 30 s loop is 10 bars, so
// the heartbeat under the fall lands on every second of the app's real
// countdown. The score is rendered three times over and the middle pass
// kept, so the reverb of bar 10 rings into bar 1 exactly as it will when the
// video loops; the limiter runs over the repeated mix too, so the join is
// seamless.

import {spawnSync} from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const OUT = path.join(HERE, '..', '..', 'composition', 'assets', 'audio');
const TMP = path.join(HERE, 'build');
const SOUNDFONT = process.env.SOUNDFONT || '/usr/share/sounds/sf2/FluidR3_GM.sf2';
const LOOP = 30;
const SR = 48000;
const TARGET_LUFS = -14;
const MAX_TRUE_PEAK = -1.0;

/** The edit's moments, in seconds (brag-plan.md). */
const CUE = {
  wrist: 4.5,
  allClear: 6.0,
  fall: 9.0,
  sirenLength: 1.6,
  cutaway: 13.5,
  back: 15.0,
  calling: 17.0,
  parent: 18.0,
  answered: 19.0,
  safe: 20.0,
  release: 21.5,
  card: 23.5,
  logo: 24.0,
  home: 28.0,
};

const N = {B0: 23, D1: 26, F$1: 30, G1: 31, A1: 33, B1: 35, C$2: 37, D2: 38, E2: 40, F$2: 42, G2: 43, A2: 45, B2: 47, C$3: 49, D3: 50, E3: 52, F$3: 54, G3: 55, A3: 57, B3: 59, C$4: 61, D4: 62, E4: 64, F$4: 66, G4: 67, A4: 69, B4: 71, C$5: 73, D5: 74, E5: 76, F$5: 78, G5: 79, A5: 81, B5: 83, C$6: 85, D6: 86, E6: 88, F$6: 90, A6: 93};

const PLAYERS = {
  piano: {ch: 0, program: 0, volume: 100, reverb: 56, pan: 64},
  strings: {ch: 1, program: 48, volume: 76, reverb: 74, pan: 70},
  pad: {ch: 2, program: 89, volume: 60, reverb: 76, pan: 58},
  celesta: {ch: 3, program: 8, volume: 80, reverb: 72, pan: 76},
  bass: {ch: 4, program: 43, volume: 84, reverb: 46, pan: 60},
  tremolo: {ch: 5, program: 44, volume: 80, reverb: 62, pan: 68},
  timpani: {ch: 6, program: 47, volume: 90, reverb: 52, pan: 64},
  drums: {ch: 9, program: 0, volume: 92, reverb: 20, pan: 64},
};

const events = [];
const note = (player, t, dur, pitch, vel) => {
  const {ch} = PLAYERS[player];
  events.push({t, kind: 'on', ch, a: pitch, b: Math.max(1, Math.min(127, Math.round(vel)))});
  events.push({t: t + dur, kind: 'off', ch, a: pitch, b: 0});
};
const chord = (player, t, dur, pitches, vel, roll = 0) => pitches.forEach((p, i) => note(player, t + i * roll, dur - i * roll, p, vel));
const swell = (player, t0, t1, from, to) => {
  const {ch} = PLAYERS[player];
  const steps = Math.max(1, Math.round((t1 - t0) / 0.05));
  for (let i = 0; i <= steps; i++) events.push({t: t0 + ((t1 - t0) * i) / steps, kind: 'cc', ch, a: 11, b: Math.round(from + ((to - from) * i) / steps)});
};
const bar = (b, beat = 0) => (b - 1) * 3 + beat;

// Bar 1, B minor: the question, "Are they okay?", left hanging. (Also the
// bar the loop comes back to.)
swell('strings', 0, 0.05, 100, 100);
swell('tremolo', 0, 0.05, 50, 50);
chord('piano', bar(1), 2.9, [N.B1, N.B2], 50);
note('piano', bar(1), 0.9, N.F$4, 62);
note('piano', bar(1, 1), 0.9, N.A4, 60);
note('piano', bar(1, 2), 1.4, N.B4, 66);
note('piano', bar(1, 1.5), 1.2, N.D4, 38);
chord('pad', bar(1), 3.05, [N.B2, N.F$3, N.D4], 36);
// Bar 2: G, leaning, then A on its last beat as the band lights.
chord('piano', bar(2), 1.9, [N.G1, N.G2], 48);
note('piano', bar(2), 0.9, N.G4, 52);
note('piano', bar(2, 1), 0.9, N.B4, 55);
chord('pad', bar(2), 2.05, [N.G2, N.D3, N.B3], 36);
chord('piano', bar(2, 2), 1.0, [N.A1, N.A2], 48);
note('piano', bar(2, 2), 0.9, N.C$5, 58);
chord('pad', bar(2, 2), 1.05, [N.A2, N.E3, N.C$4], 38);
note('celesta', CUE.wrist + 0.5, 1.2, N.A5, 44);

// Bar 3, D major: the phone, All Clear. A celesta shimmer, the strings open.
[N.D5, N.F$5, N.A5, N.D6].forEach((p, i) => note('celesta', CUE.allClear + 0.05 + i * 0.18, 1.5, p, 46 + i * 4));
chord('strings', bar(3), 3.0, [N.D3, N.F$3, N.A3, N.D4], 50);
chord('pad', bar(3), 3.0, [N.D3, N.A3, N.F$4], 34);
chord('piano', bar(3), 2.9, [N.D2, N.D3], 46);
note('piano', bar(3), 0.9, N.F$5, 58);
note('piano', bar(3, 1), 0.45, N.E5, 52);
note('piano', bar(3, 1.5), 0.45, N.D5, 52);
note('piano', bar(3, 2), 0.95, N.A4, 54);

// Bars 4 to 6, the fall. The hard cut: a low hit and tremolo strings on
// B minor (add 9); the strings step back for the siren, then grow.
note('timpani', CUE.fall, 2.2, N.B1, 100);
chord('piano', CUE.fall, 2.4, [N.B0, N.F$1, N.B1], 66);
note('bass', CUE.fall, CUE.calling - CUE.fall, N.B1, 64);
swell('tremolo', CUE.fall, CUE.fall + 0.05, 46, 46);
chord('tremolo', CUE.fall, CUE.calling - CUE.fall, [N.B2, N.D3, N.F$3, N.C$4], 64);
swell('tremolo', CUE.fall + CUE.sirenLength, CUE.calling, 46, 84);
note('pad', CUE.fall + 1, CUE.calling - CUE.fall - 1, N.B4, 24);
// A heartbeat on every second of the countdown (its numbers change on the
// beat), softer under the siren; a tick on the last two numbers.
for (let t = CUE.fall + 1; t < CUE.calling - 0.01; t += 1) {
  const last = t >= CUE.back - 0.01;
  note('drums', t, 0.2, 36, last ? 96 : 78);
  note('drums', t + 0.24, 0.2, 35, last ? 72 : 56);
  if (last) note('celesta', t, 0.5, N.B5, 60);
}

// Bar 6, beat 3: "Calling…": the pulse stops; a held breath (A sus 4).
chord('pad', CUE.calling, CUE.answered - CUE.calling + 0.2, [N.A2, N.D3, N.E3, N.A3], 50);
chord('strings', CUE.calling + 0.05, CUE.answered - CUE.calling + 0.1, [N.A2, N.D3, N.E3], 42);
// Bar 7: the parent's phone rings, a hesitant step; they answer: A major.
note('piano', CUE.parent + 0.05, 0.8, N.E4, 36);
note('piano', CUE.parent + 0.55, 0.9, N.D4, 32);
chord('pad', CUE.answered, CUE.safe - CUE.answered, [N.A2, N.C$3, N.E3, N.A3], 44);
chord('strings', CUE.answered, CUE.safe - CUE.answered, [N.A2, N.C$3, N.E3, N.A3], 42);
chord('piano', CUE.answered + 0.03, 1.0, [N.A2, N.E3, N.C$4], 38, 0.04);
note('bass', CUE.answered, CUE.safe - CUE.answered, N.A1, 48);
// "Mark as safe": D major blooms on the press.
chord('piano', CUE.safe, 2.8, [N.D2, N.A2, N.D3], 58);
chord('piano', CUE.safe + 0.02, 2.6, [N.D4, N.F$4, N.A4, N.D5], 56, 0.035);
[N.F$5, N.A5, N.D6].forEach((p, i) => note('celesta', CUE.safe + i * 0.25, 1.3, p, 48 + i * 3));
chord('strings', CUE.safe, 4.0, [N.D3, N.F$3, N.A3, N.D4], 52);

// Bars 8 and 9: the release and the end card. The question of bar 1,
// answered in major.
chord('piano', bar(8), 1.9, [N.D2, N.D3], 42);
chord('piano', bar(8, 2), 0.95, [N.B1, N.B2], 40);
note('piano', bar(8), 0.9, N.B4, 48);
note('piano', bar(8, 1), 0.9, N.D5, 50);
note('piano', bar(8, 2), 1.4, N.F$5, 54);
chord('pad', bar(8), 3.0, [N.D3, N.A3, N.F$4], 34);
chord('strings', bar(8, 2), 1.05, [N.B2, N.D3, N.F$3], 44);
// The logo writes in: the celesta shimmer again.
[N.D5, N.F$5, N.A5, N.D6, N.F$6].forEach((p, i) => note('celesta', CUE.logo + 0.1 + i * 0.2, 1.6, p, 44 + i * 4));
chord('piano', bar(9), 1.9, [N.G1, N.G2], 42);
chord('piano', bar(9, 2), 0.95, [N.A1, N.A2], 42);
note('piano', bar(9, 0.5), 0.6, N.E5, 46);
note('piano', bar(9, 1), 0.9, N.D5, 48);
note('piano', bar(9, 2), 0.95, N.C$5, 50);
chord('strings', bar(9), 2.0, [N.G2, N.B2, N.D3, N.G3], 46);
chord('strings', bar(9, 2), 1.05, [N.A2, N.C$3, N.E3, N.A3], 46);
chord('pad', bar(9), 3.0, [N.D3, N.A3, N.E4], 32);
// Bar 10: home on D, then the harmony turns back toward B minor as the
// ground darkens, so bar 1 follows without a seam.
chord('piano', bar(10), 1.0, [N.D2, N.A2, N.D3], 44);
chord('piano', bar(10, 0.02), 0.95, [N.F$4, N.A4, N.D5], 44, 0.04);
chord('strings', bar(10), 1.1, [N.D3, N.F$3, N.A3, N.D4], 42);
chord('piano', bar(10, 1), 1.9, [N.F$1, N.F$2], 40);
note('piano', bar(10, 1), 0.9, N.C$5, 42);
note('piano', bar(10, 2), 0.95, N.A4, 40);
chord('pad', bar(10, 1), 2.05, [N.F$2, N.C$3, N.A3], 32);
chord('strings', bar(10, 1), 2.0, [N.F$2, N.A2, N.C$3, N.E3], 36);

// ---- MIDI ----------------------------------------------------------------

const vlq = (n) => {
  const bytes = [n & 0x7f];
  while ((n >>= 7)) bytes.unshift((n & 0x7f) | 0x80);
  return bytes;
};

/** A type 0 MIDI file at 120 bpm and 960 ticks a beat: 1920 ticks a second.
 * The loop's notes are written `copies` times, LOOP seconds apart. */
const midiFile = (copies) => {
  const TPS = 1920;
  const order = {setup: 0, cc: 1, off: 2, on: 3, end: 4};
  const setup = Object.values(PLAYERS).flatMap(({ch, program, volume, reverb, pan}) => [
    {t: 0, kind: 'setup', bytes: [0xc0 | ch, program]},
    {t: 0, kind: 'setup', bytes: [0xb0 | ch, 7, volume]},
    {t: 0, kind: 'setup', bytes: [0xb0 | ch, 91, reverb]},
    {t: 0, kind: 'setup', bytes: [0xb0 | ch, 93, 0]},
    {t: 0, kind: 'setup', bytes: [0xb0 | ch, 10, pan]},
    {t: 0, kind: 'setup', bytes: [0xb0 | ch, 11, 100]},
  ]);
  const repeated = [];
  for (let c = 0; c < copies; c++) for (const e of events) repeated.push({...e, t: e.t + c * LOOP});
  const all = [
    ...setup,
    ...repeated.map((e) => ({
      t: Math.max(0, e.t),
      kind: e.kind,
      bytes: e.kind === 'on' ? [0x90 | e.ch, e.a, e.b] : e.kind === 'off' ? [0x80 | e.ch, e.a, 0] : [0xb0 | e.ch, e.a, e.b],
    })),
    {t: copies * LOOP + 2, kind: 'end', bytes: [0xb0, 11, 100]},
  ].sort((a, b) => a.t - b.t || order[a.kind] - order[b.kind]);
  const track = [0x00, 0xff, 0x51, 0x03, 0x07, 0xa1, 0x20];
  let last = 0;
  for (const e of all) {
    const tick = Math.round(e.t * TPS);
    track.push(...vlq(tick - last), ...e.bytes);
    last = tick;
  }
  track.push(0x00, 0xff, 0x2f, 0x00);
  const header = [0x4d, 0x54, 0x68, 0x64, 0, 0, 0, 6, 0, 0, 0, 1, 0x03, 0xc0];
  const len = track.length;
  return Buffer.from([...header, 0x4d, 0x54, 0x72, 0x6b, (len >>> 24) & 0xff, (len >>> 16) & 0xff, (len >>> 8) & 0xff, len & 0xff, ...track]);
};

const run = (cmd, args) => {
  const result = spawnSync(cmd, args, {encoding: 'utf8', maxBuffer: 64 * 1024 * 1024});
  if (result.status !== 0) {
    console.error(result.stderr || result.stdout);
    throw new Error(`${cmd} failed`);
  }
  return result.stderr;
};
const ffmpeg = (args) => run('ffmpeg', ['-hide_banner', '-nostats', '-y', ...args]);

const measure = (file, extra = []) => {
  const log = ffmpeg([...extra, '-i', file, '-af', 'ebur128=peak=true', '-f', 'null', '-']);
  const summary = log.slice(log.lastIndexOf('Summary:'));
  const value = (label) => Number(summary.match(new RegExp(`${label}:\\s+(-?[\\d.]+|-inf)`))?.[1]);
  return {i: value('I'), lra: value('LRA'), tp: value('Peak')};
};

fs.mkdirSync(TMP, {recursive: true});
fs.mkdirSync(OUT, {recursive: true});

// 1. The score, three times over; the middle pass is the loop.
const COPIES = 3;
const mid = path.join(TMP, 'score.mid');
const raw = path.join(TMP, 'score-raw.wav');
fs.writeFileSync(mid, midiFile(COPIES));
run('fluidsynth', [
  '-ni', '-q', '-g', '1.6', '-r', String(SR), '-F', raw,
  '-o', 'synth.reverb.active=1', '-o', 'synth.reverb.room-size=0.6', '-o', 'synth.reverb.damp=0.35',
  '-o', 'synth.reverb.width=0.9', '-o', 'synth.reverb.level=0.6', '-o', 'synth.chorus.active=0',
  SOUNDFONT, mid,
]);
// The fall (bars 4 to 6) a little under the rest as rendered, so its
// tension sits a few LU above the calm, not far above it.
const score = path.join(TMP, 'score-loop.wav');
ffmpeg(['-i', raw, '-ss', String(LOOP), '-t', String(LOOP), '-af', `volume='if(between(t,${CUE.fall},${CUE.calling}),0.84,1)':eval=frame`, '-ar', String(SR), '-ac', '2', '-c:a', 'pcm_f32le', score]);

// 2. The effects, placed on the loop's clock.
const SFX = {
  siren: path.join(HERE, 'fall_alarm.ogg'),
  buzz: path.join(HERE, 'phone_buzz.wav'),
  key: path.join(HERE, 'key_press.wav'),
};
/** [file, start s, gain, length s, fade-out s] */
const PLACED = [
  // The app's own siren, once, as the phone alarms: just above the music.
  [SFX.siren, CUE.fall + 0.02, Number(process.env.SIREN_GAIN ?? 0.18), CUE.sirenLength, 0.25],
  // The caregiver's phone buzzing on the desk in the cutaway, on the beats.
  [SFX.buzz, CUE.cutaway + 0.03, 0.2, 0.5, 0.06],
  [SFX.buzz, CUE.cutaway + 0.53, 0.2, 0.5, 0.06],
  // The parent's phone buzzing on the arm of the chair.
  [SFX.buzz, CUE.parent + 0.03, 0.12, 0.5, 0.06],
  [SFX.buzz, CUE.parent + 0.53, 0.12, 0.5, 0.06],
  // "Mark as safe": the key's tick as its face meets its lip.
  [SFX.key, CUE.safe - 0.03, 0.8, 0.3, 0.05],
];
const inputs = ['-i', score];
const chains = [];
PLACED.forEach(([file, start, gain, length, fade], i) => {
  inputs.push('-i', file);
  chains.push(
    `[${i + 1}:a]atrim=0:${length},aresample=${SR},aformat=channel_layouts=stereo,afade=t=out:st=${(length - fade).toFixed(3)}:d=${fade},volume=${gain},adelay=${Math.round(start * 1000)}|${Math.round(start * 1000)},apad=whole_dur=${LOOP}[s${i}]`,
  );
});
const mixPath = path.join(TMP, 'mix-loop.wav');
ffmpeg([
  ...inputs,
  '-filter_complex',
  `${chains.join(';')};[0:a]${PLACED.map((_, i) => `[s${i}]`).join('')}amix=inputs=${PLACED.length + 1}:normalize=0:duration=first[m]`,
  '-map', '[m]', '-t', String(LOOP), '-c:a', 'pcm_f32le', mixPath,
]);

// 3. Master as a loop: three copies through the limiter, the middle kept,
// then one constant gain to the target.
const looped = path.join(TMP, 'mix-x3.wav');
ffmpeg(['-stream_loop', '2', '-i', mixPath, '-c:a', 'pcm_f32le', looped]);
const before = measure(mixPath);
let ceiling = -2.2;
let result;
const final = path.join(OUT, 'mix.wav');
for (let attempt = 0; attempt < 6; attempt++) {
  let gain = TARGET_LUFS - before.i;
  const limitedX3 = path.join(TMP, 'limited-x3.wav');
  const limited = path.join(TMP, 'limited.wav');
  for (let pass = 0; pass < 2; pass++) {
    const limit = Math.min(1, Math.pow(10, (ceiling - gain) / 20));
    ffmpeg(['-i', looped, '-af', `alimiter=limit=${limit.toFixed(5)}:attack=5:release=60:level=false:latency=true`, '-c:a', 'pcm_f32le', limitedX3]);
    ffmpeg(['-i', limitedX3, '-ss', String(LOOP), '-t', String(LOOP), '-c:a', 'pcm_f32le', limited]);
    gain = TARGET_LUFS - measure(limited).i;
  }
  ffmpeg(['-i', limited, '-af', `volume=${gain.toFixed(3)}dB`, '-c:a', 'pcm_s24le', '-ar', String(SR), final]);
  result = measure(final);
  console.log(`attempt ${attempt + 1}: ceiling ${ceiling.toFixed(1)} dBFS, gain ${gain.toFixed(2)} dB -> ${result.i.toFixed(1)} LUFS, true peak ${result.tp.toFixed(1)} dBTP`);
  if (result.tp <= MAX_TRUE_PEAK - 0.3 && Math.abs(result.i - TARGET_LUFS) <= 0.3) break;
  ceiling -= 0.5;
}
console.log(`mix before mastering: ${before.i.toFixed(1)} LUFS, LRA ${before.lra.toFixed(1)} LU`);
console.log(`${final}: ${result.i.toFixed(1)} LUFS, LRA ${result.lra.toFixed(1)} LU, true peak ${result.tp.toFixed(1)} dBTP`);

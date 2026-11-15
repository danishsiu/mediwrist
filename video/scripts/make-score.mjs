// The film's own score (2026-11-03), written to the edit of MediWristPromo
// and rendered with real instrument samples, plus the phone's buzz for the
// cutaway. Writes public/score/score-1.mp3, score-2.mp3, score-3.mp3 and
// public/sfx/phone_buzz.wav.
//
//   node scripts/make-score.mjs
//
// Needs FluidSynth and a General MIDI soundfont (FluidR3_GM, MIT licence:
// on Ubuntu `apt-get install fluidsynth fluid-soundfont-gm`), and ffmpeg.
// Set SOUNDFONT, FLUIDSYNTH or FFMPEG to point elsewhere.
//
// The score is three stems, each placed on a cue by Soundtrack.tsx, so a cut
// cuts the music too:
//   1. 0 to the fall's hard cut: piano, a question in B minor ("Are they
//      okay?"), the logo's celesta shimmer, then D major as the readings come
//      in and All Clear brightens. It is cut mid-chord by the hard cut.
//   2. the fall, to "Mark as safe": a low hit and tremolo strings; a heartbeat
//      on every second of the countdown (the phone's alert sounds once, on its
//      own, in Soundtrack.tsx); a tick on its last three seconds; a held
//      breath while the call goes out; it opens to A major as the parent
//      answers.
//   3. "Mark as safe" to the end: the resolution in D major at 90 bpm, with
//      the colourways falling on its beats, and a last chord on the finished
//      end card that rings out to the final frame.
//
// The cue times below are the film's beats at today's voice lengths (from
// src/film/timeline.ts). If the voice is recorded and the scenes move, read
// the new beats from timeline.ts, update CUE, and run this again.

import {spawnSync} from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import {fileURLToPath} from 'node:url';

const ROOT = path.join(path.dirname(fileURLToPath(import.meta.url)), '..');
const SOUNDFONT = process.env.SOUNDFONT || '/usr/share/sounds/sf2/FluidR3_GM.sf2';
const FLUIDSYNTH = process.env.FLUIDSYNTH || 'fluidsynth';
const FFMPEG = process.env.FFMPEG || 'ffmpeg';

/** Seconds, from the start of the film. */
const CUE = {
  total: 69.833,
  logo: 6.867,
  fall: 24.267,
  // Inside the fall, from its first frame.
  alarm: 2.2,
  push: 4.2,
  away: 7.833,
  back: 10.033,
  zero: 13.033,
  room: 16.567,
  ring: 16.833,
  answered: 18.333,
  app: 19.133,
  cleared: 22.0,
  // After "Mark as safe", from that moment.
  looks: 8.667,
  card: 17.5,
};

// ---- Notes -------------------------------------------------------------

const N = {B0: 23, D1: 26, F$1: 30, G1: 31, A1: 33, B1: 35, D2: 38, E2: 40, F$2: 42, G2: 43, A2: 45, B2: 47, C$3: 49, D3: 50, E3: 52, F$3: 54, G3: 55, A3: 57, B3: 59, C$4: 61, D4: 62, E4: 64, F$4: 66, G4: 67, A4: 69, B4: 71, C$5: 73, D5: 74, E5: 76, F$5: 78, G5: 79, A5: 81, B5: 83, C$6: 85, D6: 86, E6: 88, F$6: 90, A6: 93};

/** The band of players: a General MIDI program, a level, a reverb send and a pan each. */
const PLAYERS = {
  piano: {ch: 0, program: 0, volume: 100, reverb: 52, pan: 64},
  strings: {ch: 1, program: 48, volume: 78, reverb: 72, pan: 70},
  pad: {ch: 2, program: 89, volume: 62, reverb: 75, pan: 58},
  celesta: {ch: 3, program: 8, volume: 84, reverb: 70, pan: 76},
  bass: {ch: 4, program: 43, volume: 88, reverb: 45, pan: 60},
  tremolo: {ch: 5, program: 44, volume: 84, reverb: 60, pan: 68},
  timpani: {ch: 6, program: 47, volume: 92, reverb: 50, pan: 64},
  drums: {ch: 9, program: 0, volume: 96, reverb: 18, pan: 64},
};

/** A stem being written: notes and controller moves, in seconds. */
const stem = () => {
  const events = [];
  const note = (player, t, dur, pitch, vel) => {
    const {ch} = PLAYERS[player];
    events.push({t, kind: 'on', ch, a: pitch, b: Math.max(1, Math.min(127, Math.round(vel)))});
    events.push({t: t + dur, kind: 'off', ch, a: pitch, b: 0});
  };
  const chord = (player, t, dur, pitches, vel, roll = 0) => pitches.forEach((p, i) => note(player, t + i * roll, dur - i * roll, p, vel));
  /** An expression (CC 11) ramp on a player's channel. */
  const swell = (player, t0, t1, from, to) => {
    const {ch} = PLAYERS[player];
    const steps = Math.max(1, Math.round((t1 - t0) / 0.05));
    for (let i = 0; i <= steps; i++) events.push({t: t0 + ((t1 - t0) * i) / steps, kind: 'cc', ch, a: 11, b: Math.round(from + ((to - from) * i) / steps)});
  };
  return {events, note, chord, swell};
};

// ---- Stem 1: the worry, MediWrist, All Clear (cut by the fall) ----------

const one = stem();
{
  const {note, chord, swell} = one;
  // 72.7 bpm: a bar is 3.3 s, so bar 3 lands on the logo, bar 5 on the
  // readings and bar 6 on All Clear's brightening.
  const t0 = 0.15;
  const bar = 3.3;
  const beat = bar / 4;
  const at = (b, x = 0) => t0 + (b - 1) * bar + x * beat;
  swell('strings', 0, 0.1, 100, 100);

  // Bar 1, B minor: the question, "Are they okay?", left hanging.
  chord('piano', at(1), 3.2, [N.B1, N.B2], 54);
  note('piano', at(1), 0.8, N.F$4, 68);
  note('piano', at(1, 1), 0.45, N.A4, 65);
  note('piano', at(1, 1.5), 2.2, N.B4, 72);
  note('piano', at(1, 2), 1.6, N.D4, 42);
  chord('pad', at(1), 3.3, [N.B2, N.F$3, N.D4], 38);
  // Bar 2, G then A: it leans toward an answer.
  chord('piano', at(2), 1.6, [N.G1, N.G2], 52);
  chord('piano', at(2, 2), 1.6, [N.A1, N.A2], 52);
  note('piano', at(2), 0.7, N.G4, 54);
  note('piano', at(2, 0.5), 0.7, N.B4, 56);
  note('piano', at(2, 1), 0.9, N.D5, 62);
  note('piano', at(2, 2), 0.7, N.E4, 54);
  note('piano', at(2, 2.5), 0.7, N.A4, 56);
  note('piano', at(2, 3), 0.95, N.C$5, 62);
  chord('pad', at(2), 1.65, [N.G2, N.D3, N.B3], 38);
  chord('pad', at(2, 2), 1.65, [N.A2, N.E3, N.C$4], 38);

  // Bar 3, D major: the logo writes itself in under a celesta shimmer that
  // sweeps up as it does; the strings open; the piano answers.
  [N.D5, N.F$5, N.A5, N.D6, N.F$6].forEach((p, i) => note('celesta', CUE.logo + 0.1 + i * 0.2, 1.6, p, 50 + i * 4));
  chord('strings', at(3), 3.3, [N.D3, N.F$3, N.A3, N.D4], 46);
  chord('pad', at(3), 3.3, [N.D3, N.A3, N.F$4], 34);
  chord('piano', at(3), 3.1, [N.D2, N.D3], 46);
  note('piano', at(3, 1), 0.45, N.A4, 54);
  note('piano', at(3, 1.5), 0.45, N.B4, 56);
  note('piano', at(3, 2), 1.6, N.D5, 60);
  note('piano', at(3, 2), 1.6, N.F$4, 40);

  // Bars 4 and 5: the band, the phone, the readings. The piano moves in
  // broken chords; the celesta pings as the readings ride the line.
  const broken = (b, x, notes, vel) => notes.forEach((p, i) => note('piano', at(b, x + i * 0.5), 0.6, p, vel - (i % 2) * 5));
  chord('piano', at(4), 1.6, [N.B1, N.B2], 42);
  broken(4, 0, [N.F$4, N.B4, N.D5, N.B4], 48);
  chord('piano', at(4, 2), 1.6, [N.G1, N.G2], 42);
  broken(4, 2, [N.G4, N.B4, N.D5, N.B4], 48);
  chord('strings', at(4), 1.65, [N.B2, N.D3, N.F$3], 42);
  chord('strings', at(4, 2), 1.65, [N.G2, N.B2, N.D3], 42);
  chord('piano', at(5), 1.6, [N.F$1, N.F$2], 42);
  broken(5, 0, [N.F$4, N.A4, N.D5, N.A4], 50);
  chord('piano', at(5, 2), 1.6, [N.A1, N.A2], 42);
  broken(5, 2, [N.E4, N.A4, N.C$5, N.A4], 50);
  chord('strings', at(5), 1.65, [N.F$2, N.A2, N.D3], 44);
  chord('strings', at(5, 2), 1.65, [N.A2, N.C$3, N.E3], 44);
  note('celesta', at(5, 0.7), 1.2, N.A5, 42);
  note('celesta', at(5, 1.6), 1.2, N.D6, 44);

  // Bar 6, D major, All Clear: the theme, warm, the ground brightening.
  chord('piano', at(6), 3.2, [N.D2, N.A2, N.D3], 48);
  note('piano', at(6), 0.8, N.F$5, 62);
  note('piano', at(6, 1), 0.4, N.E5, 56);
  note('piano', at(6, 1.5), 0.4, N.D5, 56);
  note('piano', at(6, 2), 1.6, N.A4, 58);
  note('piano', at(6, 2), 1.6, N.F$4, 40);
  chord('strings', at(6), 3.3, [N.D3, N.F$3, N.A3, N.D4], 52);
  chord('pad', at(6), 3.3, [N.D3, N.A3, N.F$4], 36);
  // Bar 7, G then A: "both in their safe range".
  chord('piano', at(7), 1.6, [N.G1, N.G2], 46);
  chord('piano', at(7, 2), 1.6, [N.A1, N.A2], 46);
  note('piano', at(7), 0.8, N.B4, 56);
  note('piano', at(7, 1), 0.8, N.D5, 58);
  note('piano', at(7, 2), 0.8, N.C$5, 56);
  note('piano', at(7, 3), 0.8, N.E5, 58);
  chord('strings', at(7), 1.65, [N.G2, N.B2, N.D3, N.G3], 50);
  chord('strings', at(7, 2), 1.65, [N.A2, N.C$3, N.E3, N.A3], 50);
  // Bar 8, D: "All clear.", held, until the hard cut takes it away.
  chord('piano', at(8), 3.2, [N.D2, N.D3], 48);
  chord('piano', at(8), 3.0, [N.F$4, N.A4, N.D5], 54, 0.04);
  chord('strings', at(8), 3.3, [N.D3, N.F$3, N.A3, N.D4], 54);
  chord('pad', at(8), 3.3, [N.D3, N.A3, N.F$4], 38);
}

// ---- Stem 2: the fall, to "Mark as safe" --------------------------------

const two = stem();
{
  const {note, chord, swell} = two;
  // The hard cut: a low hit, and tremolo strings on B minor (add 9) that
  // grow until the phone alarms.
  note('timpani', 0, 2.4, N.B1, 104);
  chord('piano', 0, 2.6, [N.B0, N.F$1, N.B1], 70);
  note('bass', 0, CUE.zero, N.B1, 70);
  swell('tremolo', 0, 0.05, 54, 54);
  chord('tremolo', 0, CUE.zero, [N.B2, N.D3, N.F$3, N.C$4], 70);
  swell('tremolo', 0.1, CUE.alarm, 54, 92);
  // The phone's alert sounds on its own: the strings step back for it.
  swell('tremolo', CUE.alarm, CUE.alarm + 0.4, 92, 60);
  // A high, cold B over it while the countdown runs.
  note('pad', CUE.push, CUE.zero - CUE.push, N.B4, 26);
  swell('tremolo', CUE.push, CUE.away, 60, 82);

  // A heartbeat on every second of the countdown: the second the dialog
  // shows 15, 14 and on; through the cutaway; then on the last three
  // seconds, 3, 2, 1, each with a tick.
  const beats = [];
  for (let t = CUE.alarm; t < CUE.back - 0.3; t += 1) beats.push(t);
  for (let i = 0; i < 3; i++) beats.push(CUE.back + i);
  beats.forEach((t, i) => {
    const last = t >= CUE.back - 0.01;
    const soft = t < CUE.alarm + 2.3 ? 0.7 : 1;
    note('drums', t, 0.2, 36, (last ? 100 : 82) * soft);
    note('drums', t + 0.22, 0.2, 35, (last ? 76 : 58) * soft);
    if (last) note('celesta', t, 0.5, N.B5, 64 + i);
  });
  swell('tremolo', CUE.back, CUE.zero, 82, 104);

  // Zero, "Calling…": the pulse stops; a held breath (A sus 4) while the
  // call goes out and the two phones show it.
  chord('pad', CUE.zero, CUE.answered - CUE.zero + 0.2, [N.A2, N.D3, N.E3, N.A3], 54);
  chord('strings', CUE.zero + 0.1, CUE.answered - CUE.zero + 0.1, [N.A2, N.D3, N.E3], 44);
  // The parent's phone rings; a hesitant step in the piano.
  note('piano', CUE.ring + 0.1, 0.9, N.E4, 38);
  note('piano', CUE.ring + 0.75, 1.0, N.D4, 34);
  // They answer: it opens to A major.
  chord('pad', CUE.answered, CUE.cleared - CUE.answered, [N.A2, N.C$3, N.E3, N.A3], 46);
  chord('strings', CUE.answered, CUE.cleared - CUE.answered, [N.A2, N.C$3, N.E3, N.A3], 44);
  chord('piano', CUE.answered + 0.05, 2.6, [N.A2, N.E3, N.C$4], 40, 0.05);
  // "Once you know they're fine, mark them as safe.": the answer, rising.
  note('piano', CUE.app + 0.2, 0.6, N.A4, 46);
  note('piano', CUE.app + 0.8, 0.6, N.B4, 48);
  note('piano', CUE.app + 1.4, 1.3, N.C$5, 52);
  note('piano', CUE.app + 2.6, 0.8, N.E5, 48);
  note('bass', CUE.answered, CUE.cleared - CUE.answered, N.A1, 52);
}

// ---- Stem 3: "Mark as safe" to the end ----------------------------------

const three = stem();
{
  const {note, chord} = three;
  // 90 bpm from "Mark as safe": every colourway lands on a beat (beat 13 is
  // the first), and beat 28 is the finished end card.
  const beat = 60 / 90;
  const at = (b) => b * beat;
  // Each four-beat bar's chord: D, Bm, G, A, D, G, A, then D to the end.
  const BARS = [
    {root: [N.D2, N.D3], triad: [N.F$4, N.A4, N.D5], strings: [N.D3, N.F$3, N.A3, N.D4]},
    {root: [N.B1, N.B2], triad: [N.F$4, N.B4, N.D5], strings: [N.B2, N.D3, N.F$3, N.B3]},
    {root: [N.G1, N.G2], triad: [N.G4, N.B4, N.D5], strings: [N.G2, N.B2, N.D3, N.G3]},
    {root: [N.A1, N.A2], triad: [N.E4, N.A4, N.C$5], strings: [N.A2, N.C$3, N.E3, N.A3]},
    {root: [N.D2, N.D3], triad: [N.F$4, N.A4, N.D5], strings: [N.D3, N.F$3, N.A3, N.D4]},
    {root: [N.G1, N.G2], triad: [N.G4, N.B4, N.D5], strings: [N.G2, N.B2, N.D3, N.G3]},
    {root: [N.A1, N.A2], triad: [N.E4, N.A4, N.C$5], strings: [N.A2, N.D3, N.E3, N.A3]},
  ];

  // The resolution, on the press: D major blooms.
  chord('piano', 0, 2.6, [N.D2, N.A2, N.D3], 62);
  chord('piano', 0.02, 2.4, [N.D4, N.F$4, N.A4, N.D5], 60, 0.035);
  [N.F$5, N.A5, N.D6].forEach((p, i) => note('celesta', at(i * 0.5), 1.4, p, 50 + i * 3));

  BARS.forEach((bar, i) => {
    const b0 = i * 4;
    // The calm rooms (from beat 21): the motion settles to whole chords.
    const settling = b0 >= 20;
    chord('piano', at(b0), at(1.9), bar.root, settling ? 40 : 44);
    chord('piano', at(b0 + 2), at(1.9), [bar.root[0] + 7, bar.root[1]], settling ? 36 : 40);
    chord('strings', at(b0), at(4) + 0.05, bar.strings, i === 0 ? 58 : settling ? 46 : 48);
    if (!settling && i > 0) {
      // Broken chords in eighths while the app's other tabs go by.
      for (let k = 0; k < 8; k++) {
        const p = bar.triad[[0, 1, 2, 1, 0, 1, 2, 1][k]];
        note('piano', at(b0 + k * 0.5), at(0.6), p, k % 2 ? 38 : 44);
      }
    }
  });
  // A light shaker on the off-beats through Trends, Alerts and Device.
  for (let b = 2; b < 13; b++) note('drums', at(b + 0.5), 0.1, 70, b % 2 ? 30 : 24);

  // The colourways, one on each beat from beat 13: a celesta note in the
  // chord of the moment.
  [N.A5, N.C$6, N.E6, N.D6, N.F$6, N.A5, N.D6, N.B5].forEach((p, i) => note('celesta', at(13 + i), 1.3, p, 52 + (i % 2) * 6));

  // The calm rooms and the tagline: the question, now answered in major.
  note('piano', at(20), at(1), N.B4, 50);
  note('piano', at(21), at(1), N.D5, 52);
  note('piano', at(22), at(1.5), N.F$5, 58);
  note('piano', at(23.5), at(0.5), N.E5, 50);
  note('piano', at(24), at(1), N.D5, 52);
  note('piano', at(25), at(1), N.E5, 54);
  note('piano', at(26), at(2), N.C$5, 54);
  // The logo writes itself in on the card: the same celesta shimmer as at
  // the start, sweeping up into the last chord.
  [N.D5, N.F$5, N.A5, N.D6, N.F$6].forEach((p, i) => note('celesta', CUE.card + 0.15 + i * 0.22, 1.8, p, 48 + i * 4));

  // Beat 28, the finished card: D major, held, ringing out to the last frame.
  const end = CUE.total - CUE.cleared;
  const last = at(28);
  chord('piano', last, end - last - 0.4, [N.D2, N.A2, N.D3], 58);
  chord('piano', last + 0.02, end - last - 0.5, [N.F$3, N.A3, N.D4, N.F$4, N.D5], 52, 0.05);
  chord('strings', last, end - last - 1.2, [N.D3, N.F$3, N.A3, N.D4], 50);
  chord('pad', last, end - last - 1.0, [N.D3, N.A3, N.F$4], 40);
  note('bass', last, end - last - 1.4, N.D2, 46);
  note('celesta', last + 0.05, 2.5, N.A6, 40);
}

// ---- MIDI, rendering --------------------------------------------------

const vlq = (n) => {
  const bytes = [n & 0x7f];
  while ((n >>= 7)) bytes.unshift((n & 0x7f) | 0x80);
  return bytes;
};

/** A type 0 MIDI file at 120 bpm and 960 ticks a beat: 1920 ticks a second. */
const midiFile = (events, length) => {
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
  const all = [
    ...setup,
    ...events.map((e) => ({
      t: Math.max(0, e.t),
      kind: e.kind,
      bytes: e.kind === 'on' ? [0x90 | e.ch, e.a, e.b] : e.kind === 'off' ? [0x80 | e.ch, e.a, 0] : [0xb0 | e.ch, e.a, e.b],
    })),
    // A last, silent event a little past the end, so the reverb tail renders.
    {t: length + 1.5, kind: 'end', bytes: [0xb0, 11, 100]},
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
};

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'mediwrist-score-'));
const scoreDir = path.join(ROOT, 'public', 'score');
fs.mkdirSync(scoreDir, {recursive: true});

// The fall is 2.5 dB under the others as rendered, so its tension sits about
// 3 to 4 LU above the calm sections rather than 6 to 8.
const STEMS = [
  {name: 'score-1', notes: one, length: CUE.fall, fadeOut: 0, gain: 0},
  {name: 'score-2', notes: two, length: CUE.cleared, fadeOut: 0.12, gain: -2.5},
  {name: 'score-3', notes: three, length: CUE.total - CUE.fall - CUE.cleared, fadeOut: 0.6, gain: 0},
];

for (const {name, notes, length, fadeOut, gain} of STEMS) {
  const mid = path.join(tmp, `${name}.mid`);
  const wav = path.join(tmp, `${name}.wav`);
  fs.writeFileSync(mid, midiFile(notes.events, length));
  run(FLUIDSYNTH, [
    '-ni', '-q', '-g', '1.8', '-r', '48000', '-F', wav,
    '-o', 'synth.reverb.active=1', '-o', 'synth.reverb.room-size=0.55', '-o', 'synth.reverb.damp=0.35',
    '-o', 'synth.reverb.width=0.9', '-o', 'synth.reverb.level=0.6', '-o', 'synth.chorus.active=0',
    SOUNDFONT, mid,
  ]);
  // Exactly the stem's length; stem 1 ends on the hard cut itself.
  const fades = fadeOut > 0 ? `,afade=t=out:st=${(length - fadeOut).toFixed(3)}:d=${fadeOut}` : '';
  run(FFMPEG, ['-y', '-v', 'error', '-i', wav, '-t', length.toFixed(3), '-af', `volume=${gain}dB,apad${fades}`, '-ar', '48000', '-ac', '2', '-c:a', 'libmp3lame', '-b:a', '256k', path.join(scoreDir, `${name}.mp3`)]);
  console.log(`${name}.mp3  ${length.toFixed(2)} s`);
}

// The phone buzzing on the desk: a vibration motor's low rattle, half a
// second, soft at both ends.
run(FFMPEG, [
  '-y', '-v', 'error', '-f', 'lavfi',
  '-i', "aevalsrc='0.55*(0.65*sgn(sin(2*PI*162*t))+0.35*sin(2*PI*324*t))*(0.75+0.25*sin(2*PI*27*t))':s=48000:d=0.5",
  '-af', 'lowpass=f=1400,highpass=f=90,afade=t=in:d=0.025,afade=t=out:st=0.43:d=0.07',
  '-ac', '1', path.join(ROOT, 'public', 'sfx', 'phone_buzz.wav'),
]);
console.log('phone_buzz.wav  0.50 s');

fs.rmSync(tmp, {recursive: true, force: true});

// Masters the film's sound to -14 LUFS integrated with a true peak no higher
// than -1 dBTP, puts it on the rendered picture, and measures the result with
// ffmpeg's ebur128 filter.
//
//   npx remotion render src/index.ts MediWristPromo out/film-picture.mp4 --codec h264 --crf 18 --muted
//   npx remotion render src/index.ts MediWristPromo out/film-mix.wav --codec wav
//   node scripts/master-film.mjs out/film-picture.mp4 out/film-mix.wav out/MediWrist-Film.mp4
//
// How: the mix is first limited (a transparent peak limiter, no make-up gain)
// so its peaks leave room for the gain to come; then one constant gain brings
// it to -14 LUFS, measured, so the music's own dynamics are untouched apart
// from its loudest peaks. It is encoded as AAC (256 kb/s) and the finished MP4
// is measured; if AAC's overshoot pushes the true peak past -1 dBTP, the
// limiter's ceiling drops by half a dB and it runs again.
//
// Needs ffmpeg on the PATH (or set FFMPEG to its path).

import {spawnSync} from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const FFMPEG = process.env.FFMPEG || 'ffmpeg';
const TARGET_LUFS = -14;
const MAX_TRUE_PEAK = -1.0;

const [picture, mix, output] = process.argv.slice(2);
if (!picture || !mix || !output) {
  console.error('usage: node scripts/master-film.mjs <picture.mp4> <mix.wav> <out.mp4>');
  process.exit(1);
}

const run = (args) => {
  const result = spawnSync(FFMPEG, ['-hide_banner', '-nostats', ...args], {encoding: 'utf8', maxBuffer: 64 * 1024 * 1024});
  if (result.status !== 0) {
    console.error(result.stderr);
    throw new Error(`ffmpeg failed: ${args.join(' ')}`);
  }
  return result.stderr;
};

/** Integrated loudness (LUFS), loudness range (LU) and true peak (dBTP). */
const measure = (file) => {
  const log = run(['-i', file, '-vn', '-af', 'ebur128=peak=true', '-f', 'null', '-']);
  const summary = log.slice(log.lastIndexOf('Summary:'));
  const value = (label) => Number(summary.match(new RegExp(`${label}:\\s+(-?[\\d.]+|-inf)`))?.[1]);
  return {i: value('I'), lra: value('LRA'), tp: value('Peak')};
};

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'mediwrist-master-'));
const limited = path.join(tmp, 'limited.wav');
const mastered = path.join(tmp, 'mastered.wav');

const before = measure(mix);
console.log(`mix:      ${before.i.toFixed(1)} LUFS, LRA ${before.lra.toFixed(1)} LU, true peak ${before.tp.toFixed(1)} dBTP`);

let ceiling = -2.0;
let result;
for (let attempt = 0; attempt < 5; attempt++) {
  // The gain the limited mix will need; limit its peaks to the ceiling less
  // that gain. Twice, since limiting lowers the loudness a little.
  let gain = TARGET_LUFS - before.i;
  for (let pass = 0; pass < 2; pass++) {
    const limit = Math.min(1, Math.pow(10, (ceiling - gain) / 20));
    run(['-y', '-i', mix, '-af', `alimiter=limit=${limit.toFixed(5)}:attack=5:release=60:level=false:latency=true`, '-c:a', 'pcm_f32le', limited]);
    gain = TARGET_LUFS - measure(limited).i;
  }
  run(['-y', '-i', limited, '-af', `volume=${gain.toFixed(3)}dB`, '-c:a', 'pcm_f32le', mastered]);
  run(['-y', '-i', picture, '-i', mastered, '-map', '0:v:0', '-map', '1:a:0', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '256k', '-ar', '48000', '-movflags', '+faststart', '-shortest', output]);
  result = measure(output);
  console.log(`attempt ${attempt + 1}: ceiling ${ceiling.toFixed(1)} dBFS, gain ${gain.toFixed(2)} dB -> ${result.i.toFixed(1)} LUFS, true peak ${result.tp.toFixed(1)} dBTP`);
  if (result.tp <= MAX_TRUE_PEAK && Math.abs(result.i - TARGET_LUFS) <= 0.5) break;
  ceiling -= 0.5;
}

fs.rmSync(tmp, {recursive: true, force: true});
console.log(`\n${output}`);
console.log(`Integrated loudness: ${result.i.toFixed(1)} LUFS (target ${TARGET_LUFS})`);
console.log(`True peak:           ${result.tp.toFixed(1)} dBTP (at most ${MAX_TRUE_PEAK})`);
console.log(`Loudness range:      ${result.lra.toFixed(1)} LU`);

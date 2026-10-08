// One clock for picture, voice and sound (30 fps). The score in
// scripts/make-audio.mjs is written to these same seconds.
export const SCENE = {
  problem: 0, // 0.0s
  meet: 240, // 8.0s: the reveal hit
  monitor: 480, // 16.0s
  fall: 870, // 29.0s
  call: 1230, // 41.0s: countdown starts at 30
  final: 1530, // 51.0s
  end: 1800, // 60.0s
};
export const XFADE = 15;

// Narration lines: file and start frame.
export const VO: [string, number][] = [
  ['vo/01.wav', 30],
  ['vo/02.wav', 258],
  ['vo/03.wav', 498],
  ['vo/04.wav', 786],
  ['vo/adlight-05.wav', 930],
  ['vo/06.wav', 1404],
  ['vo/07.wav', 1644],
  ['vo/adlight-08.wav', 1680],
];
// How long each line runs, in frames, so the music can sit back under it.
export const VO_LEN = [135, 176, 200, 81, 226, 108, 21, 55];

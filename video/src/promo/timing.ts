/**
 * Every scene's length, in frames at 30 fps, as it is SEEN: scenes cross-fade
 * into each other over TRANSITION frames, so each sequence (except the last)
 * runs TRANSITION frames longer than it is seen. Edit here; the composition
 * length follows.
 */
export const FPS = 30;
export const TRANSITION = 15;

export const SEEN = {
  hook: 240, // 0-8 s
  answer: 360, // 8-20 s
  alert: 210, // 20-27 s
  countdown: 210, // 27-34 s
  call: 240, // 34-42 s
  support: 150, // 42-47 s
  personalise: 180, // 47-53 s
  end: 210, // 53-60 s
} as const;

export type SceneId = keyof typeof SEEN;
const ORDER: SceneId[] = ['hook', 'answer', 'alert', 'countdown', 'call', 'support', 'personalise', 'end'];

/** Sequence length: what is seen, plus the overlap into the next scene. */
export const SEQ = Object.fromEntries(
  ORDER.map((id, i) => [id, SEEN[id] + (i < ORDER.length - 1 ? TRANSITION : 0)]),
) as Record<SceneId, number>;

/** 1800: the overlaps cancel, so this is the sum of what is seen. */
export const TOTAL = ORDER.reduce((sum, id) => sum + SEEN[id], 0);

/** Where each scene starts in the finished video (for the audio and checks). */
export const START = Object.fromEntries(
  ORDER.map((id, i) => [id, ORDER.slice(0, i).reduce((s, x) => s + SEEN[x], 0)]),
) as Record<SceneId, number>;

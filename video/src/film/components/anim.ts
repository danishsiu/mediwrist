import {type EasingFunction, interpolate} from 'remotion';
import {type Place} from '../layout';
import {EASE} from '../theme';

// Small helpers every scene uses, so motion has one grammar: things arrive
// on the settle curve and leave faster on the leave curve; nothing is linear
// unless the app itself is (the countdown ring drains linearly, as in
// fall_countdown_dialog.dart).

/** 0..1 over [start, start + duration] frames, clamped, eased. */
export const tween = (frame: number, start: number, duration: number, easing: EasingFunction = EASE.settle) =>
  interpolate(frame, [start, start + Math.max(1, duration)], [0, 1], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing});

/** 1..0: something leaving, faster than it came. */
export const leave = (frame: number, start: number, duration: number) => 1 - tween(frame, start, duration, EASE.leave);

export const lerp = (a: number, b: number, t: number) => a + (b - a) * t;

export const lerpPlace = (a: Place, b: Place, t: number): Place => ({x: lerp(a.x, b.x, t), y: lerp(a.y, b.y, t), s: lerp(a.s, b.s, t)});

/** A slow sine for anything that stays on screen: a breath, not a wobble. */
export const breathe = (frame: number, fps: number, amplitude = 2, seconds = 6, phase = 0) =>
  Math.sin((frame / fps / seconds) * Math.PI * 2 + phase) * amplitude;

/** A phone's buzz: a small sideways shake that dies away over `seconds`.
 * Small and short, so nothing on screen flashes or jitters. */
export const buzz = (frame: number, fps: number, start: number, seconds = 0.6, amplitude = 3) => {
  const t = (frame - start) / fps;
  if (t < 0 || t > seconds) return 0;
  return Math.sin(t * Math.PI * 2 * 9) * amplitude * (1 - t / seconds);
};

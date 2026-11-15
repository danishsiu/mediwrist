import type React from 'react';
import {type Place, type Shot, type XY} from '../layout';
import {screenPoint} from './Stage';

// A camera on the phone: the phone is always drawn at one place (`base`) and
// a camera (a translate and a scale about the stage's top-left corner) shows
// it anywhere else: beside the room, alone in the middle, or close in on the
// part of its screen that matters, so the push-ins are one continuous move.

export type Cam = {k: number; tx: number; ty: number};

export const REST: Cam = {k: 1, tx: 0, ty: 0};

/** The camera that shows a phone drawn at `base` standing at `place`. */
export const camAt = (base: Place, place: Place): Cam => {
  const k = place.s / base.s;
  return {k, tx: place.x - k * base.x, ty: place.y - k * base.y};
};

/** The camera that brings the shot's screen point to its target at its scale. */
export const camShot = (base: Place, shot: Shot): Cam => {
  const k = shot.scale / base.s;
  const [fx, fy] = screenPoint(base, shot.focus[0], shot.focus[1]);
  return {k, tx: shot.target[0] - k * fx, ty: shot.target[1] - k * fy};
};

/** Where a stage point of the phone at `base` is drawn under the camera. */
export const camPoint = (cam: Cam, [x, y]: XY): XY => [cam.k * x + cam.tx, cam.k * y + cam.ty];

/** Between two cameras: the zoom grows geometrically, so a push moves at an
 * even pace, and `anchor` (a stage point of the phone at `base`, usually the
 * shot's focus) travels in a straight line. */
export const lerpCam = (a: Cam, b: Cam, t: number, anchor: XY): Cam => {
  const k = Math.pow(a.k, 1 - t) * Math.pow(b.k, t);
  const [ax, ay] = camPoint(a, anchor);
  const [bx, by] = camPoint(b, anchor);
  const px = ax + (bx - ax) * t;
  const py = ay + (by - ay) * t;
  return {k, tx: px - k * anchor[0], ty: py - k * anchor[1]};
};

/** The stage point of a shot's focus on the phone at `base`, for lerpCam. */
export const shotAnchor = (base: Place, shot: Shot): XY => screenPoint(base, shot.focus[0], shot.focus[1]);

/** The wrapper style that applies a camera to everything inside it. */
export const camStyle = (cam: Cam, extra: {dx?: number; dy?: number} = {}): React.CSSProperties => ({
  position: 'absolute',
  inset: 0,
  transformOrigin: '0 0',
  translate: `${cam.tx + (extra.dx ?? 0)}px ${cam.ty + (extra.dy ?? 0)}px`,
  scale: String(cam.k),
});

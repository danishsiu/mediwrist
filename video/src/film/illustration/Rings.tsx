import React from 'react';
import {EASE} from '../theme';
import {type XY} from './kit';

/** The siren, seen: rings of the alarm's red leaving a point one after
 * another while the alarm sounds, each widening and fading as it goes. A
 * new ring every `period` frames from `from` until `to`; each lives `life`
 * frames, so the last ones finish after the alarm stops. Returns SVG
 * elements, for whatever drawing (room or stage) they belong to. */
export const PulseRings: React.FC<{
  frame: number;
  at: XY;
  from: number;
  to: number;
  r0: number;
  r1: number;
  color: string;
  period: number;
  life: number;
  width?: [number, number];
  opacity?: number;
}> = ({frame, at, from, to, r0, r1, color, period, life, width = [6, 2.5], opacity = 0.95}) => {
  if (frame < from) return null;
  const rings: React.ReactNode[] = [];
  const first = Math.max(0, Math.floor((frame - from - life) / period));
  for (let i = first; from + i * period <= Math.min(frame, to); i++) {
    const t = (frame - (from + i * period)) / life;
    if (t < 0 || t >= 1) continue;
    const e = EASE.glide(t);
    // In over its first frames, then out as it widens.
    const fade = Math.min(1, t * 8) * Math.pow(1 - t, 0.9);
    rings.push(
      <circle
        key={i}
        cx={at[0]}
        cy={at[1]}
        r={r0 + (r1 - r0) * e}
        fill="none"
        stroke={color}
        strokeWidth={width[0] + (width[1] - width[0]) * e}
        opacity={fade * opacity}
      />,
    );
  }
  return <>{rings}</>;
};

/** The phone's buzz: a burst every second from the alarm, half a second
 * long, on the countdown's own seconds and the score's heartbeat.
 * Soundtrack.tsx plays the buzz's sound on the same bursts. */
export const BUZZ = {period: 1.0, on: 0.5} as const;

/** A phone's buzz while its alarm sounds: short sideways shakes in bursts,
 * the way the app's vibration pattern runs, so the phone never jitters
 * without a rest. 0 outside [from, to). */
export const alarmShake = (frame: number, fps: number, from: number, to: number, amplitude: number) => {
  if (frame < from || frame >= to) return 0;
  const t = (frame - from) / fps;
  const burst = BUZZ.period;
  const on = BUZZ.on;
  const inBurst = t % burst;
  if (inBurst > on) return 0;
  return Math.sin(inBurst * Math.PI * 2 * 11) * amplitude * Math.sin((inBurst / on) * Math.PI);
};

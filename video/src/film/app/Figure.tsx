import React from 'react';
import {interpolate, useCurrentFrame, useVideoConfig} from 'remotion';
import {EASE} from '../theme';

// MwFigure: when a reading changes, only the digits that changed roll; the old
// digit leaves upward as the new one arrives from below, over 220ms. Digits
// are matched from the right. A value never counts through numbers that
// weren't measured: it goes straight from one reading to the next.

export type Reading = {at: number; value: number};

/** The reading shown at this frame, and the one it is rolling away from. */
const current = (readings: Reading[], frame: number, rollFrames: number) => {
  let i = 0;
  while (i + 1 < readings.length && readings[i + 1].at <= frame) i++;
  const now = readings[i];
  const before = i > 0 ? readings[i - 1] : now;
  const t = i > 0 ? interpolate(frame, [now.at, now.at + rollFrames], [0, 1], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing: EASE.settle}) : 1;
  return {from: String(before.value), to: String(now.value), t, value: now.value};
};

export const useReading = (readings: Reading[]) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  return current(readings, frame, Math.round(0.22 * fps));
};

export const Figure: React.FC<{from: string; to: string; t: number}> = ({from, to, t}) => {
  const length = Math.max(from.length, to.length);
  const a = from.padStart(length, ' ');
  const b = to.padStart(length, ' ');
  return (
    <span style={{display: 'inline-flex'}}>
      {Array.from({length}, (_, i) => {
        if (a[i] === b[i] || t >= 1) {
          return b[i] === ' ' ? null : (
            <span key={i} style={{display: 'inline-block'}}>
              {b[i]}
            </span>
          );
        }
        return (
          <span key={i} style={{display: 'inline-block', position: 'relative', overflow: 'hidden', verticalAlign: 'bottom'}}>
            <span style={{display: 'inline-block', visibility: 'hidden'}}>{b[i] === ' ' ? a[i] : b[i]}</span>
            {a[i] !== ' ' ? (
              <span style={{position: 'absolute', left: 0, top: 0, translate: `0px ${-t * 100}%`, opacity: 1 - t}}>{a[i]}</span>
            ) : null}
            {b[i] !== ' ' ? (
              <span style={{position: 'absolute', left: 0, top: 0, translate: `0px ${(1 - t) * 100}%`, opacity: t}}>{b[i]}</span>
            ) : null}
          </span>
        );
      })}
    </span>
  );
};

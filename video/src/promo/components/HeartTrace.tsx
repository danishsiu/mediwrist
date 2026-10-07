import React from 'react';
import {interpolate, useCurrentFrame, useVideoConfig} from 'remotion';
import {COLOR, EASE} from '../theme';

/** The app's heartbeat (addHeartbeat in lib/mediwrist_logo.dart): P wave,
 * QRS spike, T wave, as fractions of one beat's width and height. */
const BEAT: Array<[number, number]> = [
  [0, 0],
  [0.14, 0],
  [0.21, -0.14],
  [0.28, 0],
  [0.36, 0],
  [0.41, 0.16],
  [0.49, -1],
  [0.57, 0.48],
  [0.63, 0],
  [0.72, 0],
  [0.81, -0.24],
  [0.9, 0],
  [1, 0],
];

/**
 * A single trace across the frame with two heartbeats in it, written in
 * once from left to right and then held still, like the app's sign-in trace
 * used to be: steady, not a racing monitor.
 */
export const HeartTrace: React.FC<{width: number; y: number; from: number; beatWidth: number; beatHeight: number}> = ({
  width,
  y,
  from,
  beatWidth,
  beatHeight,
}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const starts = [width * 0.3 - beatWidth / 2, width * 0.62 - beatWidth / 2];
  let d = `M 0 ${y}`;
  for (const x of starts) {
    d += ` L ${x} ${y}`;
    for (const [dx, dy] of BEAT) d += ` L ${x + dx * beatWidth} ${y + dy * beatHeight}`;
  }
  d += ` L ${width} ${y}`;
  const length = width * 1.35;
  const progress = interpolate(frame, [from, from + Math.round(fps * 2.4)], [0, 1], {
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
    easing: EASE.move,
  });
  return (
    <svg width={width} height={y * 2} style={{position: 'absolute', left: 0, top: 0, overflow: 'visible'}}>
      <path
        d={d}
        fill="none"
        stroke={COLOR.accent}
        strokeWidth={4}
        strokeLinejoin="round"
        strokeLinecap="round"
        strokeDasharray={length}
        strokeDashoffset={length * (1 - progress)}
        opacity={0.85}
      />
    </svg>
  );
};

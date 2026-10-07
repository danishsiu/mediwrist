import React from 'react';
import {interpolate, useCurrentFrame, useVideoConfig} from 'remotion';
import {COLOR, EASE} from '../theme';
import type {Region} from '../layout';

/**
 * Draws the eye to one part of a real screen: a rounded outline traced
 * around it, breathing gently while it holds. Drawn over the screen, in the
 * screen's own fractions, so it never covers or redraws the UI.
 */
export const Highlight: React.FC<{region: Region; from: number; to: number; color?: string; radius?: number}> = ({
  region,
  from,
  to,
  color = COLOR.logoGlow,
  radius = 26,
}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  if (frame < from || frame > to) return null;
  const [x1, y1, x2, y2] = region;
  const enter = interpolate(frame, [from, from + Math.round(fps * 0.5)], [0, 1], {
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
    easing: EASE.out,
  });
  const exit = interpolate(frame, [to - Math.round(fps / 3), to], [0, 1], {
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
    easing: EASE.exit,
  });
  const breathe = 0.85 + 0.15 * Math.sin(((frame - from) / fps) * Math.PI * 1.2);
  const pad = 1.2; // percent outside the region
  return (
    <div
      style={{
        position: 'absolute',
        left: `${x1 * 100 - pad}%`,
        top: `${y1 * 100 - pad * 0.45}%`,
        width: `${(x2 - x1) * 100 + pad * 2}%`,
        height: `${(y2 - y1) * 100 + pad * 0.9}%`,
        borderRadius: radius,
        border: `5px solid ${color}`,
        opacity: enter * (1 - exit) * breathe,
        scale: interpolate(enter, [0, 1], [1.06, 1]),
        pointerEvents: 'none',
      }}
    />
  );
};

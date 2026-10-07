import React from 'react';
import {interpolate, useCurrentFrame, useVideoConfig} from 'remotion';
import {COLOR, EASE, FONT} from '../theme';

/**
 * A short line of type that rises in word by word and leaves faster than it
 * came. [from] and [to] are frames in the scene; [to] is when it is gone.
 * [reserveSpace] keeps its room in the layout before it arrives, so the
 * things around it don't shift when it does.
 */
export const Headline: React.FC<{
  text: string;
  from: number;
  to: number;
  size: number;
  color?: string;
  weight?: number;
  family?: string;
  align?: 'left' | 'center';
  maxWidth?: number;
  reserveSpace?: boolean;
  style?: React.CSSProperties;
}> = ({text, from, to, size, color = COLOR.ink, weight = 600, family = FONT.display, align = 'left', maxWidth, reserveSpace = false, style}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const words = text.split(' ');
  const exitLength = Math.round(fps / 3);
  const leave = interpolate(frame, [to - exitLength, to], [0, 1], {
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
    easing: EASE.exit,
  });
  if ((!reserveSpace && frame < from - 1) || frame > to) return null;
  return (
    <div
      style={{
        display: 'flex',
        flexWrap: 'wrap',
        justifyContent: align === 'center' ? 'center' : 'flex-start',
        columnGap: Math.round(size * 0.26),
        rowGap: Math.round(size * 0.06),
        maxWidth,
        fontFamily: family,
        fontWeight: weight,
        fontSize: size,
        lineHeight: 1.12,
        letterSpacing: size > 60 ? '-0.01em' : 0,
        color,
        opacity: 1 - leave,
        translate: `0px ${-leave * size * 0.25}px`,
        ...style,
      }}
    >
      {words.map((word, i) => {
        const start = from + i * 4;
        const t = interpolate(frame, [start, start + Math.round(fps * 0.7)], [0, 1], {
          extrapolateLeft: 'clamp',
          extrapolateRight: 'clamp',
          easing: EASE.out,
        });
        return (
          <span
            key={`${word}-${i}`}
            style={{
              display: 'inline-block',
              opacity: t,
              translate: `0px ${(1 - t) * size * 0.45}px`,
              scale: interpolate(t, [0, 1], [0.96, 1]),
            }}
          >
            {word}
          </span>
        );
      })}
    </div>
  );
};

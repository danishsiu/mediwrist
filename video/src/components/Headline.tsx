import React from 'react';
import {useCurrentFrame} from 'remotion';
import {P, display, k, text} from '../theme';

/**
 * Text that rises out of a soft blur at `at` and, if `out` is given, leaves
 * the same way. Headline is Rubik; `kind="body"` sets supporting copy.
 */
export const Headline: React.FC<{
  at: number;
  out?: number;
  size?: number;
  color?: string;
  kind?: 'title' | 'body' | 'eyebrow';
  style?: React.CSSProperties;
  children: React.ReactNode;
}> = ({at, out, size = 96, color = P.ink, kind = 'title', style, children}) => {
  const f = useCurrentFrame();
  const inP = k(f, [at, at + 22], [0, 1]);
  const outP = out === undefined ? 0 : k(f, [out, out + 14], [0, 1]);
  const base: React.CSSProperties =
    kind === 'title'
      ? {fontFamily: display, fontWeight: 600, letterSpacing: -size * 0.025, lineHeight: 1.06}
      : kind === 'eyebrow'
        ? {fontFamily: text, fontWeight: 700, letterSpacing: size * 0.12, textTransform: 'uppercase', lineHeight: 1.2}
        : {fontFamily: text, fontWeight: 500, lineHeight: 1.4};
  return (
    <div
      style={{
        position: 'absolute',
        fontSize: size,
        color,
        ...base,
        opacity: inP * (1 - outP),
        translate: `0px ${(1 - inP) * 28 - outP * 18}px`,
        filter: `blur(${(1 - inP) * 10 + outP * 8}px)`,
        ...style,
      }}
    >
      {children}
    </div>
  );
};

/**
 * A title whose lines rise into place from behind a mask, one after another,
 * the way product films set type. Leaves by fading up.
 */
export const Title: React.FC<{
  at: number;
  out?: number;
  size?: number;
  color?: string;
  lines: React.ReactNode[];
  style?: React.CSSProperties;
  align?: 'left' | 'center' | 'right';
}> = ({at, out, size = 110, color = P.ink, lines, style, align = 'left'}) => {
  const f = useCurrentFrame();
  const outP = out === undefined ? 0 : k(f, [out, out + 12], [0, 1]);
  return (
    <div style={{position: 'absolute', textAlign: align, opacity: 1 - outP, translate: `0px ${-outP * 20}px`, ...style}}>
      {lines.map((line, i) => {
        const p = k(f, [at + i * 5, at + i * 5 + 20], [0, 1]);
        return (
          <div key={i} style={{overflow: 'hidden', paddingBottom: size * 0.08}}>
            <div
              style={{
                fontFamily: display,
                fontWeight: 600,
                fontSize: size,
                lineHeight: 1.04,
                letterSpacing: -size * 0.028,
                color,
                translate: `0px ${(1 - p) * 110}%`,
                whiteSpace: 'nowrap',
              }}
            >
              {line}
            </div>
          </div>
        );
      })}
    </div>
  );
};

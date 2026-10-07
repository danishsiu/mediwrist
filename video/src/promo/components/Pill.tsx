import React from 'react';
import {COLOR, FONT} from '../theme';

/**
 * A label pressed into the ground: a recessed well with its shaded top edge
 * and a catch-light below, the Base Station's "recessed means read". An
 * optional swatch shows a colourway's key colour.
 */
export const Pill: React.FC<{
  text: string;
  size: number;
  swatch?: {key: string; body: string};
  style?: React.CSSProperties;
}> = ({text, size, swatch, style}) => (
  <div
    style={{
      display: 'inline-flex',
      alignItems: 'center',
      gap: Math.round(size * 0.5),
      padding: `${Math.round(size * 0.4)}px ${Math.round(size * 0.9)}px`,
      borderRadius: 999,
      backgroundColor: COLOR.well,
      boxShadow: `inset 0 3px 0 0 ${COLOR.wellShade}, inset 0 -2px 0 0 ${COLOR.wellGlint}`,
      fontFamily: FONT.display,
      fontWeight: 500,
      fontSize: size,
      color: COLOR.inkSoft,
      whiteSpace: 'nowrap',
      ...style,
    }}
  >
    {swatch ? (
      // The colourway as its picker shows it: its key on its own body.
      <span
        style={{
          width: size * 0.95,
          height: size * 0.95,
          borderRadius: 999,
          backgroundColor: swatch.body,
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
        }}
      >
        <span style={{width: size * 0.5, height: size * 0.5, borderRadius: 999, backgroundColor: swatch.key}} />
      </span>
    ) : null}
    {text}
  </div>
);

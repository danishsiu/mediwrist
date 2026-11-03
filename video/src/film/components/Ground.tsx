import React from 'react';
import {AbsoluteFill, useVideoConfig} from 'remotion';
import {FILM, groundAt} from '../theme';

/** The film's moulded face: the logo's ground, flat, with a faint matte
 * grain like the polymer of the unit. No gradients, no glow, no vignette
 * (DESIGN.md). The grain is static: it's a surface, not weather. `light`
 * 0..1 moves it along the film's colour arc, from the logo's dark ground to
 * the light Teal of "All clear" and the ending. */
export const Ground: React.FC<{light?: number}> = ({light = 0}) => {
  const {width, height} = useVideoConfig();
  return (
    <AbsoluteFill style={{background: groundAt(light)}}>
      <svg width={width} height={height} style={{position: 'absolute', inset: 0, opacity: 0.06, mixBlendMode: 'soft-light'}}>
        <filter id="ground-grain">
          <feTurbulence type="fractalNoise" baseFrequency={0.9} numOctaves={2} seed={7} stitchTiles="stitch" />
          <feColorMatrix type="saturate" values="0" />
        </filter>
        <rect width={width} height={height} filter="url(#ground-grain)" />
      </svg>
    </AbsoluteFill>
  );
};

/** A pane recessed into the ground, lit a step above it like the app's
 * night windows, with a shaded top edge and a glint along the bottom. */
export const Pane: React.FC<{
  x: number;
  y: number;
  width: number;
  height: number;
  radius?: number;
  style?: React.CSSProperties;
  children?: React.ReactNode;
}> = ({x, y, width, height, radius = 44, style, children}) => (
  <div
    style={{
      position: 'absolute',
      left: x,
      top: y,
      width,
      height,
      borderRadius: radius,
      overflow: 'hidden',
      background: FILM.pane,
      ...style,
    }}
  >
    {children}
    <div
      style={{
        position: 'absolute',
        inset: 0,
        borderRadius: radius,
        boxShadow: `inset 0 6px 6px ${FILM.paneShade}, inset 0 -2px 0 ${FILM.paneGlint}`,
        pointerEvents: 'none',
      }}
    />
  </div>
);

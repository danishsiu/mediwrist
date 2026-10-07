import React from 'react';
import {AbsoluteFill, useCurrentFrame} from 'remotion';
import {COLOR} from '../theme';

/**
 * The film's ground: the logo's #014052, darkening toward the edges, with a
 * fine moving grain on top so the flat colour reads as a surface. Children
 * sit between the ground and the grade.
 */
export const Ground: React.FC<{children?: React.ReactNode}> = ({children}) => {
  const frame = useCurrentFrame();
  return (
    <AbsoluteFill style={{backgroundColor: COLOR.ground}}>
      {children}
      {/* Vignette: the edges fall away a little. */}
      <AbsoluteFill
        style={{
          background: 'radial-gradient(ellipse 75% 70% at 50% 45%, rgba(0,0,0,0) 55%, rgba(0,14,20,0.42) 100%)',
          pointerEvents: 'none',
        }}
      />
      {/* Grain, re-seeded every other frame so it lives without crawling. */}
      <AbsoluteFill style={{opacity: 0.07, mixBlendMode: 'overlay', pointerEvents: 'none'}}>
        <svg width="100%" height="100%">
          <filter id="mw-grain">
            <feTurbulence type="fractalNoise" baseFrequency="0.85" numOctaves="2" seed={Math.floor(frame / 2) % 50} />
          </filter>
          <rect width="100%" height="100%" filter="url(#mw-grain)" />
        </svg>
      </AbsoluteFill>
    </AbsoluteFill>
  );
};

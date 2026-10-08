import React from 'react';
import {Logo} from '../app/Chrome';

/** The app's own launch moment (CareLaunchSequence) at film scale: the logo
 * writes itself in from left to right behind a soft edge, then lifts away,
 * growing to 1.14 as it fades. `written` and `lift` are 0..1; the caller
 * eases them. The logo is the owner's artwork, on its own, never on a tile. */
export const LogoWrite: React.FC<{height: number; written: number; lift?: number; style?: React.CSSProperties}> = ({height, written, lift = 0, style}) => {
  const edge = 0.18;
  const head = -edge + written * (1 + edge);
  const mask = `linear-gradient(90deg, #000 ${Math.max(0, head) * 100}%, transparent ${Math.min(1, head + edge) * 100}%)`;
  return (
    <div style={{opacity: 1 - lift, scale: String(1 + 0.14 * lift), maskImage: mask, WebkitMaskImage: mask, ...style}}>
      <Logo height={height} />
    </div>
  );
};

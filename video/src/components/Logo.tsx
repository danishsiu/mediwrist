import React from 'react';
import {display} from '../theme';
import {usePal} from './PalContext';

// The MediWrist mark, from lib/mediwrist_logo.dart: the wristband ring with
// one heartbeat through its centre. `draw` traces it the way the launch
// sequence does: the ring, then the pulse.
export const pulsePoints = (size: number, ox = 0, oy = 0) => {
  const ring = size * 0.09;
  const inner = size / 2 - ring * 1.4;
  const c = size / 2;
  return [
    [-0.95, 0],
    [-0.52, 0],
    [-0.3, 0.2],
    [-0.08, -0.8],
    [0.12, 0.55],
    [0.32, 0],
    [0.95, 0],
  ]
    .map(([x, y]) => `${ox + c + x * inner},${oy + c + y * inner}`)
    .join(' ');
};

export const Mark: React.FC<{size: number; color?: string; draw?: number}> = ({size, color, draw = 1}) => {
  const P = usePal();
  color = color ?? P.key;
  const ring = size * 0.09;
  const r = size / 2 - ring / 2;
  const c = size / 2;
  const ringDraw = Math.min(1, draw * 1.6);
  const pulseDraw = Math.max(0, Math.min(1, (draw - 0.45) / 0.55));
  return (
    <svg width={size} height={size} viewBox={`0 0 ${size} ${size}`} style={{overflow: 'visible', display: 'block'}}>
      <circle
        cx={c}
        cy={c}
        r={r}
        fill="none"
        stroke={color}
        strokeWidth={ring}
        strokeLinecap="round"
        pathLength={1}
        strokeDasharray="1 1"
        strokeDashoffset={1 - ringDraw}
        transform={`rotate(-90 ${c} ${c})`}
      />
      <polyline
        points={pulsePoints(size)}
        fill="none"
        stroke={color}
        strokeWidth={size * 0.085}
        strokeLinecap="round"
        strokeLinejoin="round"
        pathLength={1}
        strokeDasharray="1 1"
        strokeDashoffset={1 - pulseDraw}
      />
    </svg>
  );
};

// MediWristTile: the mark on a flat plaque in the key colour, radius 0.28.
export const Tile: React.FC<{size: number; color?: string; glyph?: string; draw?: number}> = ({size, color, glyph, draw = 1}) => {
  const P = usePal();
  return (
  <div
    style={{
      width: size,
      height: size,
      borderRadius: size * 0.28,
      background: color ?? P.key,
      display: 'flex',
      alignItems: 'center',
      justifyContent: 'center',
      flexShrink: 0,
    }}
  >
    <Mark size={size * 0.58} color={glyph ?? P.onKey} draw={draw} />
  </div>
  );
};

export const Wordmark: React.FC<{size: number; color?: string}> = ({size, color}) => {
  const P = usePal();
  return <span style={{fontFamily: display, fontWeight: 600, fontSize: size, letterSpacing: -size * 0.02, color: color ?? P.ink, lineHeight: 1}}>MediWrist</span>;
};

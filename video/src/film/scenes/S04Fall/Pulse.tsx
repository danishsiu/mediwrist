import React from 'react';
import {polyline, type Pt} from '../../components/path';

/** One pulse of light running along the signal, as Signal draws its pulses,
 * in a colour of the caller's choosing: the alarm's pulse runs along the
 * red line in a pale red, as the readings' runs along the cyan in a pale
 * cyan. `t` 0..1 is where it is; outside that range it's off the line. */
export const Pulse: React.FC<{points: Pt[]; t: number; color: string; width: number; height: number}> = ({points, t, color, width, height}) => {
  if (t <= 0 || t >= 1) return null;
  const line = polyline(points);
  const length = 0.09;
  return (
    <svg width={width} height={height} style={{position: 'absolute', inset: 0, overflow: 'visible', pointerEvents: 'none'}}>
      <path
        d={line.d}
        fill="none"
        stroke={color}
        strokeWidth={6}
        strokeLinecap="round"
        strokeLinejoin="round"
        pathLength={1}
        strokeDasharray={`${length} 2`}
        strokeDashoffset={-(t * (1 + length) - length)}
      />
    </svg>
  );
};

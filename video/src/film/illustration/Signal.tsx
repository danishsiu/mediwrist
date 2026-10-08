import React from 'react';
import {BRAND, FONT} from '../theme';
import {Glyph} from '../app/Glyph';
import {polyline, type Pt} from '../components/path';

// The wristband's signal: a line in the logo's lit cyan that carries the
// logo's heartbeat, drawn from the band to the phone. Readings travel along
// it as small tags; a soft pulse of light runs its length. Flat colour only.

type Tag = {value: string; unit: string; glyph: 'favoriteBorderRounded' | 'waterDropOutlined'; t: number};

export const Signal: React.FC<{
  points: Pt[];
  /** How much of the line is drawn, 0..1 from the band. */
  draw: number;
  /** Where each running pulse is, 0..1; outside that range it's off the line. */
  pulses?: number[];
  tags?: Tag[];
  color?: string;
  width: number;
  height: number;
}> = ({points, draw, pulses = [], tags = [], color = BRAND.rim, width, height}) => {
  const line = polyline(points);
  const pulseLength = 0.09;
  return (
    <div style={{position: 'absolute', inset: 0, width, height, pointerEvents: 'none'}}>
      <svg width={width} height={height} style={{position: 'absolute', inset: 0, overflow: 'visible'}}>
        <path
          d={line.d}
          fill="none"
          stroke={color}
          strokeOpacity={0.7}
          strokeWidth={4}
          strokeLinecap="round"
          strokeLinejoin="round"
          pathLength={1}
          strokeDasharray={`${draw} 2`}
        />
        {pulses.map((t, i) => (
          <path
            key={i}
            d={line.d}
            fill="none"
            stroke={BRAND.pulse}
            strokeWidth={6}
            strokeLinecap="round"
            strokeLinejoin="round"
            pathLength={1}
            strokeDasharray={`${pulseLength} 2`}
            strokeDashoffset={-(t * (1 + pulseLength) - pulseLength)}
            opacity={t > 0 && t < 1 ? 1 : 0}
          />
        ))}
      </svg>
      {tags.map((tag) => {
        const [x, y] = line.at(tag.t);
        // Tags fade in as they leave the band and out as they reach the phone.
        const edge = Math.min(1, tag.t / 0.08, (1 - tag.t) / 0.08);
        return (
          <div
            key={tag.unit}
            style={{
              position: 'absolute',
              left: x,
              top: y,
              translate: '-50% -50%',
              opacity: Math.max(0, edge),
              display: 'flex',
              alignItems: 'center',
              gap: 8,
              padding: '8px 18px 8px 14px',
              borderRadius: 999,
              background: color,
              whiteSpace: 'nowrap',
            }}
          >
            <Glyph name={tag.glyph} size={26} color={BRAND.ground} />
            <span style={{fontFamily: FONT.display, fontWeight: 500, fontSize: 30, lineHeight: 1, color: BRAND.ground, fontVariantNumeric: 'tabular-nums'}}>
              {tag.value}
            </span>
            <span style={{fontFamily: FONT.text, fontWeight: 500, fontSize: 20, lineHeight: 1, color: BRAND.ground, marginLeft: tag.unit === '%' ? -6 : 0}}>{tag.unit}</span>
          </div>
        );
      })}
    </div>
  );
};

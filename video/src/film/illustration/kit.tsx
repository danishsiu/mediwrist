import React from 'react';
import {BRAND, KIT, mix} from '../theme';

// The illustration kit: the three shapes every room and person is drawn
// from, so the film has one hand. Flat colour only: no outlines, gradients
// or shadows. Depth is the app's own moulding: a raised face shows a darker
// lip under it, a recess shows a shaded top edge and a glint below.

export type XY = [number, number];

/** A face standing on its lip, like an app key: tables, chairs, sills. */
export const Raised: React.FC<{x: number; y: number; w: number; h: number; r: number; fill: string; lip: string; depth?: number}> = ({
  x,
  y,
  w,
  h,
  r,
  fill,
  lip,
  depth = 6,
}) => (
  <g>
    <rect x={x} y={y + depth} width={w} height={h} rx={r} fill={lip} />
    <rect x={x} y={y} width={w} height={h} rx={r} fill={fill} />
  </g>
);

/** An opening recessed into a wall, like an app window: its top edge falls
 * into shade and a glint catches along the bottom. Children are clipped. */
export const Recess: React.FC<{
  id: string;
  x: number;
  y: number;
  w: number;
  h: number;
  r: number;
  fill: string;
  shade: string;
  glint: string;
  depth?: number;
  children?: React.ReactNode;
}> = ({id, x, y, w, h, r, fill, shade, glint, depth = 9, children}) => (
  <g>
    <defs>
      <clipPath id={`recess-${id}`}>
        <rect x={x} y={y} width={w} height={h} rx={r} />
      </clipPath>
    </defs>
    <g clipPath={`url(#recess-${id})`}>
      <rect x={x} y={y} width={w} height={h} fill={fill} />
      {children}
      <rect x={x} y={y} width={w} height={depth} fill={shade} />
      <rect x={x} y={y + h - 2} width={w} height={2} fill={glint} />
    </g>
  </g>
);

/** A rounded limb or capsule between two points. */
export const Limb: React.FC<{from: XY; to: XY; width: number; fill: string}> = ({from, to, width, fill}) => (
  <line x1={from[0]} y1={from[1]} x2={to[0]} y2={to[1]} stroke={fill} strokeWidth={width} strokeLinecap="round" />
);

/** A line engraved into a surface: a shade cut with its glint below. */
export const Engraved: React.FC<{x1: number; x2: number; y: number; shade?: string; glint?: string}> = ({
  x1,
  x2,
  y,
  shade = KIT.wallShade,
  glint = KIT.wallGlint,
}) => (
  <g>
    <rect x={x1} y={y} width={x2 - x1} height={3} fill={shade} />
    <rect x={x1} y={y + 3} width={x2 - x1} height={1.5} fill={glint} />
  </g>
);

export type Look = {skin: string; hair: string; top: string; sleeve: string; collar: string; trousers: string; shoe: string};

/** A head with no face: skin, and a cap of hair over the back and top.
 * `bun` adds a small knot at the back. */
export const Head: React.FC<{id: string; at: XY; r: number; look: Look; bun?: boolean; facing?: 'right' | 'left'}> = ({
  id,
  at,
  r,
  look,
  bun = false,
  facing = 'right',
}) => {
  const [x, y] = at;
  const back = facing === 'right' ? -1 : 1;
  return (
    <g>
      <defs>
        <clipPath id={`head-${id}`}>
          <circle cx={x} cy={y} r={r} />
        </clipPath>
      </defs>
      {bun ? <circle cx={x + back * r * 1.02} cy={y - r * 0.32} r={r * 0.42} fill={look.hair} /> : null}
      <circle cx={x} cy={y} r={r} fill={look.skin} />
      <g clipPath={`url(#head-${id})`}>
        <circle cx={x + back * r * 0.56} cy={y - r * 0.5} r={r} fill={look.hair} />
      </g>
    </g>
  );
};

/** The wristband as worn, seen from the side: the logo's band in its own
 * teal, with its lit cyan inside showing along the top. `alarm` 0..1 turns
 * the lit edge to the fall red. No screen, no buttons: the hardware isn't
 * built, so it's drawn as the logo draws it. */
export const BandOnWrist: React.FC<{at: XY; scale?: number; alarm?: number; alarmColor?: string}> = ({at, scale = 1, alarm = 0, alarmColor}) => {
  const [x, y] = at;
  const w = 26 * scale;
  const h = 48 * scale;
  return (
    <g>
      <rect x={x - w / 2} y={y - h / 2} width={w} height={h} rx={10 * scale} fill={BRAND.band} />
      <ellipse cx={x} cy={y - h / 2 + 4 * scale} rx={w / 2 - 2 * scale} ry={4 * scale} fill={alarmColor ? mix(BRAND.rim, alarmColor as `#${string}`, alarm) : BRAND.rim} />
    </g>
  );
};

/** Steam off the tea: two soft strands that rise and thin out, on a slow loop. */
export const Steam: React.FC<{x: number; y: number; frame: number; fps: number}> = ({x, y, frame, fps}) => (
  <g fill="none" stroke={KIT.steam} strokeWidth={4} strokeLinecap="round">
    {[0, 0.5].map((phase) => {
      const t = (frame / (2.6 * fps) + phase) % 1;
      const rise = t * 34;
      const sway = Math.sin(t * Math.PI * 2) * 4;
      return (
        <path
          key={phase}
          d={`M ${x + sway} ${y - rise} q 7 -9 0 -18 q -7 -9 0 -18`}
          opacity={Math.sin(t * Math.PI) * 0.7}
          transform={`translate(${phase * 12 - 6} 0)`}
        />
      );
    })}
  </g>
);

/** A wall clock reading ten to four, the same in both homes: the same
 * afternoon, in two places. */
export const Clock: React.FC<{at: XY; frame: number; fps: number}> = ({at, frame, fps}) => {
  const [cx, cy] = at;
  // Ten to four, and the minute hand creeps on: time passing, never ticking.
  const minute = 300 + (frame / fps) * 0.6;
  const hour = 115 + (frame / fps) * 0.05;
  const hand = (deg: number, length: number, width: number) => {
    const rad = ((deg - 90) * Math.PI) / 180;
    return <Limb from={[cx, cy]} to={[cx + Math.cos(rad) * length, cy + Math.sin(rad) * length]} width={width} fill={KIT.woodLip} />;
  };
  return (
    <g>
      <circle cx={cx} cy={cy + 5} r={40} fill={KIT.porcelainLip} />
      <circle cx={cx} cy={cy} r={40} fill={KIT.porcelain} />
      {[0, 90, 180, 270].map((d) => {
        const rad = ((d - 90) * Math.PI) / 180;
        return <circle key={d} cx={cx + Math.cos(rad) * 30} cy={cy + Math.sin(rad) * 30} r={3} fill={KIT.porcelainLip} />;
      })}
      {hand(hour, 18, 6)}
      {hand(minute, 27, 4)}
      <circle cx={cx} cy={cy} r={4.5} fill={KIT.woodLip} />
    </g>
  );
};

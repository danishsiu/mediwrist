import React from 'react';
import {alpha, type AppPalette, FONT} from '../theme';

// The Base Station's building blocks, ported from ../lib/theme/ at 1px per
// dp. Each one names the Dart it follows.

/** typography.dart: mwTextTheme roles. */
export const role = (p: AppPalette) => {
  const moulded = (size: number, line: number, weight: number, color: string): React.CSSProperties => ({
    fontFamily: FONT.display,
    fontSize: size,
    lineHeight: `${line}px`,
    fontWeight: weight,
    color,
  });
  const written = (size: number, line: number, weight: number, color: string): React.CSSProperties => ({
    fontFamily: FONT.text,
    fontSize: size,
    lineHeight: `${line}px`,
    fontWeight: weight,
    color,
  });
  return {
    headlineMedium: moulded(28, 34, 600, p.ink),
    criticalHeadline: moulded(28, 34, 700, p.ink),
    headlineSmall: moulded(22, 28, 600, p.ink),
    titleLarge: moulded(24, 30, 600, p.ink),
    titleMedium: written(16, 22, 500, p.ink),
    titleSmall: moulded(16, 21, 500, p.ink),
    bodyLarge: written(16, 24, 400, p.ink),
    bodyMedium: written(15, 21, 400, p.inkSoft),
    bodySmall: written(13, 18, 400, p.inkFaint),
    labelLarge: moulded(16, 20, 500, p.ink),
    labelMedium: moulded(14, 18, 500, p.inkSoft),
    labelSmall: written(12, 16, 500, p.inkFaint),
  };
};

/** MwType.figure: Rubik 500, tabular, tightened at display size. */
export const figure = (p: AppPalette, size = 40, color?: string): React.CSSProperties => ({
  fontFamily: FONT.display,
  fontSize: size,
  fontWeight: 500,
  lineHeight: size >= 32 ? 1.05 : 1.2,
  letterSpacing: size >= 32 ? -size * 0.015 : 0,
  color: color ?? p.ink,
  fontVariantNumeric: 'tabular-nums',
});

/** MwType.unit: "bpm" or "%" on the figure's baseline. */
export const unit = (p: AppPalette): React.CSSProperties => ({
  fontFamily: FONT.text,
  fontSize: 15,
  fontWeight: 500,
  lineHeight: 1.2,
  color: p.inkFaint,
});

/** molding.dart paintRecess: the shaded top edge (depth, blur depth/2 sigma)
 * and the 1dp catch-light along the bottom, painted inside the shape. */
export const recess = (p: AppPalette, depth = 2.5, glint = true) =>
  [`inset 0 ${depth}px ${depth}px ${p.shade}`, glint ? `inset 0 -1px 0 ${p.glint}` : ''].filter(Boolean).join(', ');

/** MwWindow: a recess in the window tone, or a status tint with its edge. */
export const Window: React.FC<{
  p: AppPalette;
  children?: React.ReactNode;
  padding?: string;
  radius?: number;
  tint?: string;
  edge?: string;
  style?: React.CSSProperties;
}> = ({p, children, padding = '16px', radius = 22, tint, edge, style}) => (
  <div
    style={{
      position: 'relative',
      background: tint ?? p.window,
      borderRadius: radius,
      padding,
      boxShadow: [recess(p), edge ? `inset 0 0 0 1px ${edge}` : ''].filter(Boolean).join(', '),
      ...style,
    }}
  >
    {children}
  </div>
);

/** MwKeyShape: a face standing on its lip. `down` 0..1 sinks it 1.5dp onto
 * the lip without the key's box changing size. */
export const Key: React.FC<{
  face: string;
  lip: string;
  height: number;
  radius?: number;
  down?: number;
  edge?: string;
  padding?: string;
  style?: React.CSSProperties;
  children?: React.ReactNode;
}> = ({face, lip, height, radius = 999, down = 0, edge, padding = '0 22px', style, children}) => {
  const lipNow = 2 - 1.5 * down;
  const sink = 2 - lipNow;
  // The legend sizes the key; the lip and the face are drawn behind it.
  return (
    <div style={{position: 'relative', height, display: 'flex', ...style}}>
      <div style={{position: 'absolute', left: 0, right: 0, top: sink, bottom: 0, borderRadius: radius, background: lip}} />
      <div
        style={{
          position: 'absolute',
          left: 0,
          right: 0,
          top: sink,
          bottom: lipNow,
          borderRadius: radius,
          background: face,
          boxShadow: edge ? `inset 0 0 0 1px ${edge}` : undefined,
        }}
      />
      <div
        style={{
          position: 'relative',
          flex: 1,
          height: height - 2,
          marginTop: sink,
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          padding,
        }}
      >
        {children}
      </div>
    </div>
  );
};

/** MwEngravedRule: a hairline cut with its glint 1dp below. */
export const EngravedRule: React.FC<{p: AppPalette; height?: number; onBody?: boolean}> = ({p, height = 12, onBody = false}) => {
  const y = Math.floor(height / 2) + 0.5;
  return (
    <div style={{position: 'relative', height}}>
      <div style={{position: 'absolute', left: 0, right: 0, top: y + 0.5, height: 1, background: p.glint}} />
      <div style={{position: 'absolute', left: 0, right: 0, top: y - 0.5, height: 1, background: onBody ? p.shade : p.hairline}} />
    </div>
  );
};

export type LedState = 'off' | 'safe' | 'warn' | 'danger';

export const ledColor = (p: AppPalette, s: LedState) => ({off: p.groove, safe: p.safe, warn: p.warn, danger: p.danger})[s];
export const ledInk = (p: AppPalette, s: LedState) => ({off: p.inkSoft, safe: p.safeInk, warn: p.warnInk, danger: p.dangerInk})[s];

/** MwLed: a flat lens in a 1dp bezel. */
export const Led: React.FC<{p: AppPalette; state: LedState; size?: number}> = ({p, state, size = 10}) => (
  <div
    style={{
      width: size,
      height: size,
      borderRadius: size / 2,
      background: ledColor(p, state),
      boxShadow: `inset 0 0 0 1px ${state === 'warn' ? p.warnInk : state === 'off' ? p.edge : p.shade}`,
      flexShrink: 0,
    }}
  />
);

/** MwRangeGroove: the groove, its safe span lit faintly green, the bead. */
export const RangeGroove: React.FC<{
  p: AppPalette;
  width: number;
  value: number;
  min: number;
  max: number;
  safeMin: number;
  safeMax: number;
  state: LedState;
}> = ({p, width, value, min, max, safeMin, safeMax, state}) => {
  const groove = 8;
  const bead = 7;
  const inset = bead + 1;
  const span = width - inset * 2;
  const x = (v: number) => inset + span * Math.min(1, Math.max(0, (v - min) / (max - min)));
  const cy = 9;
  const id = React.useId().replace(/:/g, '');
  return (
    <svg width={width} height={18} style={{display: 'block', overflow: 'visible'}}>
      <defs>
        <clipPath id={`track-${id}`}>
          <rect x={0} y={cy - groove / 2} width={width} height={groove} rx={groove / 2} />
        </clipPath>
        <filter id={`blur-${id}`} x="-10%" y="-100%" width="120%" height="300%">
          <feGaussianBlur stdDeviation={0.75} />
        </filter>
      </defs>
      <rect x={0} y={cy - groove / 2} width={width} height={groove} rx={groove / 2} fill={p.groove} />
      <rect x={x(safeMin)} y={cy - groove / 2} width={x(safeMax) - x(safeMin)} height={groove} rx={groove / 2} fill={alpha(p.safe, p.isDark ? 0.45 : 0.32)} />
      {/* The recess along the groove's top edge, 1.5 deep (paintRecess). */}
      <g clipPath={`url(#track-${id})`}>
        <rect x={-4} y={cy - groove / 2 - 6} width={width + 8} height={6} fill={p.shade} filter={`url(#blur-${id})`} transform="translate(0 1.5)" />
      </g>
      <circle cx={x(value)} cy={cy + 1} r={bead} fill={p.lip} />
      <circle cx={x(value)} cy={cy} r={bead} fill={p.face} />
      <circle cx={x(value)} cy={cy} r={bead - 2.5} fill={state === 'off' ? p.edge : ledColor(p, state)} />
      {state === 'warn' ? <circle cx={x(value)} cy={cy} r={bead - 3} fill="none" stroke={p.warnInk} strokeWidth={1} /> : null}
    </svg>
  );
};

export type RingState = 'waiting' | 'clear' | 'check' | 'fall';

const marks: Record<RingState, [number, number][]> = {
  clear: [[0, 360]],
  check: [[24, 312]],
  fall: Array.from({length: 6}, (_, i) => [i * 60 + 13, 34] as [number, number]),
  waiting: Array.from({length: 36}, (_, i) => [i * 10 + 5, 0.5] as [number, number]),
};

export const ringColor = (p: AppPalette, s: RingState) => ({clear: p.safe, check: p.warnInk, fall: p.danger, waiting: p.edge})[s];

/** The pulse inside the ring and the logo: mediWristPulsePath. */
export const pulsePoints = (box: number): [number, number][] => {
  const c = box / 2;
  const inner = box / 2 - box * 0.09 * 1.4;
  return [[-0.95, 0], [-0.52, 0], [-0.3, 0.2], [-0.08, -0.8], [0.12, 0.55], [0.32, 0], [0.95, 0]].map(([dx, dy]) => [c + dx * inner, c + dy * inner]);
};

const arcPath = (cx: number, cy: number, r: number, startDeg: number, endDeg: number) => {
  const rad = (d: number) => ((d - 90) * Math.PI) / 180;
  const [x1, y1] = [cx + r * Math.cos(rad(startDeg)), cy + r * Math.sin(rad(startDeg))];
  const [x2, y2] = [cx + r * Math.cos(rad(endDeg)), cy + r * Math.sin(rad(endDeg))];
  const large = endDeg - startDeg > 180 ? 1 : 0;
  return `M ${x1} ${y1} A ${r} ${r} 0 ${large} 1 ${x2} ${y2}`;
};

/** MwStatusRing: the mark's ring lit in a moulded channel, the pulse
 * inside. `drawn` 0..1 redraws the mark clockwise from the top. */
export const StatusRing: React.FC<{p: AppPalette; state: RingState; size?: number; drawn?: number}> = ({p, state, size = 136, drawn = 1}) => {
  const c = size / 2;
  const channel = size * 0.115;
  const r = size / 2 - channel / 2 - 1;
  const color = ringColor(p, state);
  const reach = 360 * drawn;
  const lit = state === 'waiting' ? channel * 0.3 : channel - 6;
  const glyph = (r - channel / 2) * 2 * 0.78;
  const off = c - glyph / 2;
  const pts = pulsePoints(glyph).map(([x, y]) => `${x + off},${y + off}`);
  const shadeR = r + channel / 2 - 0.75;
  return (
    <svg width={size} height={size} style={{display: 'block'}}>
      <circle cx={c} cy={c} r={r} fill="none" stroke={p.groove} strokeWidth={channel} />
      <path
        d={`M ${c + shadeR * Math.cos(Math.PI * 1.1)} ${c + shadeR * Math.sin(Math.PI * 1.1)} A ${shadeR} ${shadeR} 0 0 1 ${c + shadeR * Math.cos(Math.PI * 1.9)} ${c + shadeR * Math.sin(Math.PI * 1.9)}`}
        fill="none"
        stroke={p.shade}
        strokeWidth={1.5}
      />
      {marks[state].map(([start, sweep]) => {
        const end = Math.min(start + sweep, reach);
        if (end < start) return null;
        if (sweep >= 360 && drawn >= 1) {
          return <circle key={start} cx={c} cy={c} r={r} fill="none" stroke={color} strokeWidth={lit} />;
        }
        return <path key={start} d={arcPath(c, c, r, start, Math.max(end, start + 0.01))} fill="none" stroke={color} strokeWidth={lit} strokeLinecap="round" />;
      })}
      {state === 'waiting' ? (
        <line x1={off + glyph * 0.08} y1={c} x2={off + glyph * 0.92} y2={c} stroke={color} strokeWidth={size * 0.04} strokeLinecap="round" />
      ) : (
        <polyline points={pts.join(' ')} fill="none" stroke={color} strokeOpacity={drawn} strokeWidth={size * 0.04} strokeLinecap="round" strokeLinejoin="round" />
      )}
    </svg>
  );
};

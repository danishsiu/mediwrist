// Replicas of the caregiver app (lib/caregiver/*, lib/theme/components/*),
// drawn at the app's own size in dp with the Graphite light palette.
import React from 'react';
import {Pal, display, lipShadow, recess as recessOf, text} from '../theme';
import {usePal} from './PalContext';
import {Mark, Tile, pulsePoints} from './Logo';
import {
  Call,
  CallEnd,
  CheckCircleOutline,
  ChevronRight,
  Dialpad,
  ErrorOutline,
  FavoriteBorder,
  Mic,
  MonitorHeart,
  MonitorHeartOutlined,
  MotionGlyph,
  NotificationsNone,
  PersonOutline,
  ShowChart,
  VolumeUp,
  WatchOutlined,
  WaterDrop,
} from './Icons';

// ---------- type roles (mwTextTheme) ----------
const typo = (P: Pal) => ({
  headlineMedium: {fontFamily: display, fontSize: 28, lineHeight: '34px', fontWeight: 600, color: P.ink},
  titleLarge: {fontFamily: display, fontSize: 24, lineHeight: '30px', fontWeight: 600, color: P.ink},
  titleSmall: {fontFamily: display, fontSize: 16, lineHeight: '21px', fontWeight: 500, color: P.ink},
  bodyMedium: {fontFamily: text, fontSize: 15, lineHeight: '21px', fontWeight: 400, color: P.inkSoft},
  bodySmall: {fontFamily: text, fontSize: 13, lineHeight: '18px', fontWeight: 400, color: P.inkFaint},
  labelLarge: {fontFamily: display, fontSize: 16, lineHeight: '20px', fontWeight: 500, color: P.ink},
  labelMedium: {fontFamily: display, fontSize: 14, lineHeight: '18px', fontWeight: 500, color: P.inkSoft},
  labelSmall: {fontFamily: text, fontSize: 12, lineHeight: '16px', fontWeight: 500, color: P.inkFaint},
}) satisfies Record<string, React.CSSProperties>;

const figureOf = (P: Pal) => (size: number, color = P.ink): React.CSSProperties => ({
  fontFamily: display,
  fontSize: size,
  fontWeight: 500,
  lineHeight: size >= 32 ? 1.05 : 1.2,
  letterSpacing: size >= 32 ? -size * 0.015 : 0,
  color,
  fontVariantNumeric: 'tabular-nums',
});

// ---------- moulding ----------
export const Window: React.FC<{children: React.ReactNode; style?: React.CSSProperties; tint?: string; edge?: string; lit?: number}> = ({
  children,
  style,
  tint,
  edge,
  lit = 0,
}) => {
  const P = usePal();
  const recess = recessOf(P);
  return (
  <div
    style={{
      background: tint ?? P.window,
      borderRadius: 22,
      boxShadow: [recess, edge ? `inset 0 0 0 1px ${edge}` : '', lit > 0 ? `0 0 0 ${3 * lit}px ${P.accent}, 0 0 0 ${10 * lit}px rgba(69,84,104,${0.16 * lit})` : '']
        .filter(Boolean)
        .join(', '),
      position: 'relative',
      boxSizing: 'border-box',
      ...style,
    }}
  >
    {children}
  </div>
  );
};

const Rule: React.FC<{height?: number}> = ({height = 12}) => {
  const P = usePal();
  return (
  <div style={{height, position: 'relative'}}>
    <div style={{position: 'absolute', left: 0, right: 0, top: Math.floor(height / 2), height: 1, background: P.hairline}} />
    <div style={{position: 'absolute', left: 0, right: 0, top: Math.floor(height / 2) + 1, height: 1, background: P.glint}} />
  </div>
  );
};

const Led: React.FC<{color: string; size?: number}> = ({color, size = 9}) => {
  const P = usePal();
  return (
  <div style={{width: size, height: size, borderRadius: size / 2, background: color, boxShadow: `inset 0 0 0 1px ${P.shade}`, flexShrink: 0}} />
  );
};

// MwKeys.of: a raised face with its lip; `down` sinks it (a press).
const Key: React.FC<{
  face: string;
  lip: string;
  legend: string;
  border?: string;
  radius?: number;
  height?: number;
  down?: number;
  style?: React.CSSProperties;
  children: React.ReactNode;
}> = ({face, lip, legend, border, radius = 999, height = 52, down = 0, style, children}) => {
  const P = usePal();
  const T = typo(P);
  return (
  <div
    style={{
      height,
      borderRadius: radius,
      background: face,
      boxShadow: [border ? `inset 0 0 0 1px ${border}` : '', `0 ${2 - 1.5 * down}px 0 ${lip}`].filter(Boolean).join(', '),
      translate: `0px ${1.5 * down}px`,
      display: 'flex',
      alignItems: 'center',
      justifyContent: 'center',
      gap: 8,
      ...T.labelLarge,
      color: legend,
      ...style,
    }}
  >
    {children}
  </div>
  );
};

export const MarkSafeKey: React.FC<{down?: number; label?: string}> = ({down, label = 'Mark as safe'}) => {
  const P = usePal();
  return (
  <Key face={P.safeWash} lip={P.safeLip} legend={P.safeInk} border="rgba(35,133,81,0.55)" down={down}>
    <CheckCircleOutline size={20} color={P.safeInk} />
    {label}
  </Key>
  );
};

// ---------- digits that roll (MwFigure) ----------
export const RollFigure: React.FC<{value: string; prev?: string; t?: number; style: React.CSSProperties}> = ({value, prev, t = 1, style}) => {
  const size = Number(style.fontSize);
  const h = size * 1.05;
  const pv = prev ?? value;
  return (
    <span style={{...style, display: 'inline-flex'}}>
      {value.split('').map((ch, i) => {
        const old = pv.length === value.length ? pv[i] : ch;
        if (old === ch || t >= 1) return <span key={i}>{ch}</span>;
        return (
          <span key={i} style={{position: 'relative', display: 'inline-block', height: h, overflow: 'hidden'}}>
            <span style={{visibility: 'hidden'}}>{ch}</span>
            <span style={{position: 'absolute', left: 0, top: 0, translate: `0px ${-t * h}px`, opacity: 1 - t}}>{old}</span>
            <span style={{position: 'absolute', left: 0, top: 0, translate: `0px ${(1 - t) * h}px`, opacity: t}}>{ch}</span>
          </span>
        );
      })}
    </span>
  );
};

// ---------- status ring (MwStatusRing) ----------
export const StatusRing: React.FC<{size?: number; color?: string; drawn?: number}> = ({size = 136, color, drawn = 1}) => {
  const P = usePal();
  color = color ?? P.safe;
  const ch = size * 0.115;
  const r = size / 2 - ch / 2 - 1;
  const c = size / 2;
  const glyph = (r - ch / 2) * 2 * 0.78;
  const g0 = c - glyph / 2;
  const circ = 2 * Math.PI * r;
  return (
    <svg width={size} height={size} style={{display: 'block'}}>
      <circle cx={c} cy={c} r={r} fill="none" stroke={P.groove} strokeWidth={ch} />
      <path
        d={`M ${c + (r + ch / 2 - 0.75) * Math.cos(Math.PI * 1.1)} ${c + (r + ch / 2 - 0.75) * Math.sin(Math.PI * 1.1)} A ${r + ch / 2 - 0.75} ${r + ch / 2 - 0.75} 0 0 1 ${
          c + (r + ch / 2 - 0.75) * Math.cos(Math.PI * 1.9)
        } ${c + (r + ch / 2 - 0.75) * Math.sin(Math.PI * 1.9)}`}
        fill="none"
        stroke={P.shade}
        strokeWidth={1.5}
      />
      <circle
        cx={c}
        cy={c}
        r={r}
        fill="none"
        stroke={color}
        strokeWidth={ch - 6}
        strokeDasharray={`${circ * drawn} ${circ}`}
        strokeLinecap={drawn < 1 ? 'round' : 'butt'}
        transform={`rotate(-90 ${c} ${c})`}
      />
      <polyline
        points={pulsePoints(glyph, g0, g0)}
        fill="none"
        stroke={color}
        strokeOpacity={drawn}
        strokeWidth={size * 0.04}
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </svg>
  );
};

// ---------- the shell: top bar and nav bar ----------
export const TopBar: React.FC<{title: string; fall?: boolean}> = ({title, fall}) => {
  const P = usePal();
  const T = typo(P);
  return (
  <div style={{height: 64, display: 'flex', alignItems: 'center', gap: 12, padding: '0 16px', position: 'relative', background: P.body}}>
    <Tile size={34} />
    {fall ? (
      <div style={{display: 'flex', alignItems: 'center', gap: 8}}>
        <ErrorOutline size={24} color={P.danger} />
        <span style={{...T.titleLarge, color: P.dangerInk}}>Fall Detected</span>
      </div>
    ) : (
      <span style={T.titleLarge}>{title}</span>
    )}
    <div style={{position: 'absolute', left: 0, right: 0, bottom: 0}}>
      <Rule height={2} />
    </div>
  </div>
  );
};

const NAV = ['Vitals', 'Trends', 'Alerts', 'Device', 'Profile'] as const;

export const NavBar: React.FC<{selected: number; alertLit?: boolean}> = ({selected, alertLit}) => {
  const P = usePal();
  const recess = recessOf(P);
  return (
  <div style={{position: 'absolute', left: 0, right: 0, bottom: 0, background: P.body}}>
    <Rule height={2} />
    <div style={{display: 'flex', padding: '4px 8px 10px'}}>
      {NAV.map((label, i) => {
        const on = i === selected;
        const c = on ? P.onAccentWash : P.inkSoft;
        const icon = [
          on ? <MonitorHeart size={24} color={c} /> : <MonitorHeartOutlined size={24} color={c} />,
          <ShowChart size={24} color={c} />,
          <NotificationsNone size={24} color={c} />,
          <WatchOutlined size={24} color={c} />,
          <PersonOutline size={24} color={c} />,
        ][i];
        return (
          <div
            key={label}
            style={{
              flex: 1,
              margin: '0 3px',
              minHeight: 64,
              borderRadius: 16,
              background: on ? P.accentWash : P.body,
              boxShadow: on ? recess : 'none',
              display: 'flex',
              flexDirection: 'column',
              alignItems: 'center',
              padding: '8px 2px 6px',
              boxSizing: 'border-box',
            }}
          >
            <div style={{position: 'relative'}}>
              {icon}
              {i === 2 && alertLit && <div style={{position: 'absolute', right: -1, top: -1, width: 10, height: 10, borderRadius: 5, background: P.danger}} />}
            </div>
            <span style={{marginTop: 4, fontFamily: display, fontSize: 12, lineHeight: '16px', fontWeight: on ? 600 : 500, color: on ? P.ink : P.inkSoft}}>{label}</span>
            <div style={{marginTop: 4, width: 18, height: 3, borderRadius: 1.5, background: P.onAccentWash, opacity: on ? 1 : 0}} />
          </div>
        );
      })}
    </div>
  </div>
  );
};

// ---------- Vitals (MonitorView) ----------
const Groove: React.FC<{value: number; min: number; max: number; safeMin: number; safeMax: number; width: number}> = ({value, min, max, safeMin, safeMax, width}) => {
  const P = usePal();
  const inset = 8;
  const span = width - inset * 2;
  const x = (v: number) => inset + span * Math.max(0, Math.min(1, (v - min) / (max - min)));
  return (
    <svg width={width} height={18} style={{display: 'block'}}>
      <rect x={0} y={5} width={width} height={8} rx={4} fill={P.groove} />
      <rect x={x(safeMin)} y={5} width={x(safeMax) - x(safeMin)} height={8} rx={4} fill={P.safe} fillOpacity={0.32} />
      <rect x={0} y={5} width={width} height={1.6} rx={1} fill={P.shade} opacity={0.8} />
      <circle cx={x(value)} cy={10} r={7} fill={P.lip} />
      <circle cx={x(value)} cy={9} r={7} fill={P.face} />
      <circle cx={x(value)} cy={9} r={4.5} fill={P.safe} />
    </svg>
  );
};

const TrendKey: React.FC<{down?: number}> = ({down}) => {
  const P = usePal();
  const T = typo(P);
  return (
  <Key face={P.face} lip={P.lip} legend={P.accent} height={40} down={down} style={{...T.labelMedium, color: P.accent, padding: '0 4px 0 12px', gap: 0}}>
    Trend
    <ChevronRight size={20} color={P.accent} />
  </Key>
  );
};

const Reading: React.FC<{
  icon: React.ReactNode;
  title: string;
  value: string;
  prev?: string;
  roll?: number;
  unit: string;
  range: string;
  groove: React.ReactNode;
  lit?: number;
  trendDown?: number;
}> = ({icon, title, value, prev, roll, unit, range, groove, lit, trendDown}) => {
  const P = usePal();
  const T = typo(P);
  const figure = figureOf(P);
  return (
  <Window lit={lit} style={{flex: 1, padding: '12px 12px 16px 16px'}}>
    <div style={{display: 'flex', alignItems: 'center', minHeight: 40}}>
      {icon}
      <div style={{flex: 1}} />
      <TrendKey down={trendDown} />
    </div>
    <div style={T.titleSmall}>{title}</div>
    <div style={{marginTop: 4, display: 'flex', alignItems: 'baseline'}}>
      <RollFigure value={value} prev={prev} t={roll} style={figure(56)} />
      <span style={{fontFamily: text, fontSize: 15, fontWeight: 500, color: P.inkFaint, marginLeft: unit === '%' ? 2 : 6}}>{unit}</span>
    </div>
    <div style={{marginTop: 8, marginRight: 4}}>{groove}</div>
    <div style={{...T.labelMedium, color: P.safeInk, marginTop: 8}}>In range</div>
    <div style={{...T.bodySmall, marginTop: 4}}>{range}</div>
  </Window>
  );
};

export type VitalsProps = {
  fall?: number; // 0 clear, 1 fall (a cross-fade between them)
  hr: number;
  hrPrev?: number;
  spo2: number;
  spo2Prev?: number;
  roll?: number;
  ringDrawn?: number;
  lit?: 'hr' | 'spo2' | 'motion' | null;
  litAmount?: number;
  trendDown?: number;
  updated?: string;
};

export const VitalsScreen: React.FC<VitalsProps> = ({fall = 0, hr, hrPrev, spo2, spo2Prev, roll = 1, ringDrawn = 1, lit = null, litAmount = 1, trendDown, updated = '9:36 AM'}) => {
  const P = usePal();
  const T = typo(P);
  const figure = figureOf(P);
  const isFall = fall > 0.5;
  const cw = (360 - 32 - 12) / 2;
  return (
    <div style={{position: 'absolute', inset: 0, background: P.body}}>
      <TopBar title="Live Vitals" />
      <div style={{padding: '8px 16px 0', display: 'flex', flexDirection: 'column', gap: 12}}>
        <Window
          tint={isFall ? P.dangerWash : undefined}
          edge={isFall ? 'rgba(196,43,34,0.55)' : undefined}
          style={{padding: '16px 16px 12px', textAlign: 'center'}}
        >
          <div style={{display: 'flex', justifyContent: 'center', height: isFall ? 112 : 136}}>
            {isFall ? (
              <div
                style={{
                  width: 112,
                  height: 112,
                  borderRadius: 56,
                  background: P.dangerKey,
                  boxShadow: lipShadow(P.dangerLip),
                  color: '#fff',
                  display: 'flex',
                  flexDirection: 'column',
                  alignItems: 'center',
                  justifyContent: 'center',
                  scale: String(0.9 + 0.1 * Math.min(1, (fall - 0.5) * 2)),
                }}
              >
                <Call size={36} color="#fff" />
                <span style={{...T.labelLarge, color: '#fff', fontSize: 14, lineHeight: '17px', marginTop: 4}}>
                  Call
                  <br />
                  patient
                </span>
              </div>
            ) : (
              <StatusRing size={136} drawn={ringDrawn} />
            )}
          </div>
          <div style={{marginTop: 12, ...(isFall ? {...T.headlineMedium, fontWeight: 700, color: P.dangerInk} : T.headlineMedium)}}>{isFall ? 'Fall Detected' : 'All Clear'}</div>
          <div style={{...T.bodyMedium, marginTop: 4}}>{isFall ? 'The wristband detected a possible fall' : 'Readings in range, no fall detected'}</div>
          {isFall && (
            <div style={{marginTop: 20}}>
              <MarkSafeKey />
            </div>
          )}
          <div style={{marginTop: 12}}>
            <Rule />
          </div>
          <div style={{marginTop: 4, display: 'flex', justifyContent: 'space-between', alignItems: 'center'}}>
            <div style={{display: 'flex', alignItems: 'center', gap: 8}}>
              <Led color={P.safe} />
              <span style={T.labelMedium}>Connected to Device</span>
            </div>
            <span style={T.bodySmall}>Updated {updated}</span>
          </div>
        </Window>
        <div style={{display: 'flex', gap: 12}}>
          <Reading
            icon={<FavoriteBorder size={22} color={P.inkSoft} />}
            title="Heart Rate"
            value={String(hr)}
            prev={hrPrev === undefined ? undefined : String(hrPrev)}
            roll={roll}
            unit="bpm"
            range="Safe 50–120 bpm"
            groove={<Groove value={hr} min={18.5} max={151.5} safeMin={50} safeMax={120} width={cw - 32} />}
            lit={lit === 'hr' ? litAmount : 0}
            trendDown={trendDown}
          />
          <Reading
            icon={<WaterDrop size={22} color={P.inkSoft} />}
            title="Blood Oxygen"
            value={String(spo2)}
            prev={spo2Prev === undefined ? undefined : String(spo2Prev)}
            roll={roll}
            unit="%"
            range="Safe 92% and above"
            groove={<Groove value={spo2} min={82} max={100} safeMin={92} safeMax={100} width={cw - 32} />}
            lit={lit === 'spo2' ? litAmount : 0}
          />
        </div>
        <Window lit={lit === 'motion' ? litAmount : 0} style={{padding: 16, display: 'flex', alignItems: 'center'}}>
          <div style={{flex: 1}}>
            <div style={{display: 'flex', alignItems: 'center', gap: 8}}>
              <MotionGlyph size={22} color={P.inkSoft} />
              <span style={T.titleSmall}>Motion</span>
            </div>
            <div style={{...T.labelMedium, color: isFall ? P.dangerInk : P.safeInk, marginTop: 8}}>{isFall ? 'Fall alert active' : 'No fall detected'}</div>
          </div>
          {!isFall && <span style={figure(22)}>Normal</span>}
        </Window>
      </div>
      <NavBar selected={0} alertLit={isFall} />
    </div>
  );
};

// ---------- Trends (TrendsView) ----------
const TREND = [72, 80, 70, 84, 74, 78, 69, 82, 75, 88, 73, 79, 71, 85, 76, 81, 70, 86, 74, 79, 72, 83, 77, 89, 74, 80, 71, 84, 76, 78];

export const TrendsScreen: React.FC<{draw: number}> = ({draw}) => {
  const P = usePal();
  const T = typo(P);
  const figure = figureOf(P);
  const recess = recessOf(P);
  const W = 264;
  const H = 230;
  const y = (v: number) => H - ((v - 40) / 120) * H;
  const n = TREND.length;
  const pts = TREND.map((v, i) => [(i / (n - 1)) * (W - 8), y(v)] as const);
  const shown = Math.max(2, Math.ceil(draw * n));
  const last = pts[shown - 1];
  return (
    <div style={{position: 'absolute', inset: 0, background: P.body}}>
      <TopBar title="Trends" />
      <div style={{padding: '8px 16px 0'}}>
        <div style={{display: 'flex', gap: 8}}>
          <div style={{flex: 1, height: 52, borderRadius: 16, background: P.accentWash, boxShadow: recess, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center'}}>
            <span style={{...T.labelLarge, fontWeight: 400, color: P.onAccentWash}}>Heart Rate</span>
            <div style={{width: 18, height: 3, borderRadius: 1.5, background: P.onAccentWash, marginTop: 5}} />
          </div>
          <Key face={P.face} lip={P.lip} legend={P.ink} style={{flex: 1, fontWeight: 400}}>
            Blood Oxygen
          </Key>
        </div>
        <Window style={{marginTop: 12, padding: 16}}>
          <div style={{display: 'flex', alignItems: 'center', gap: 8}}>
            <FavoriteBorder size={22} color={P.inkSoft} />
            <span style={T.titleSmall}>Heart Rate</span>
          </div>
          <div style={{...T.bodySmall, marginLeft: 30}}>The last 50 readings</div>
          <div style={{display: 'flex', gap: 20, marginTop: 18}}>
            {['Latest', '24 Hours', '7 Days'].map((l, i) => (
              <div key={l} style={{display: 'flex', flexDirection: 'column', alignItems: 'center'}}>
                <span style={{...T.labelLarge, color: i === 0 ? P.ink : P.inkFaint}}>{l}</span>
                <div style={{width: 18, height: 3, borderRadius: 1.5, background: P.onAccentWash, marginTop: 5, opacity: i === 0 ? 1 : 0}} />
              </div>
            ))}
          </div>
          <div style={{display: 'flex', marginTop: 18}}>
            {[
              ['Latest', String(TREND[shown - 1])],
              ['Lowest', String(Math.min(...TREND.slice(0, shown)))],
              ['Highest', String(Math.max(...TREND.slice(0, shown)))],
            ].map(([l, v]) => (
              <div key={l} style={{flex: 1}}>
                <div style={T.bodySmall}>{l}</div>
                <div style={{display: 'flex', alignItems: 'baseline', gap: 5, marginTop: 4}}>
                  <span style={figure(26)}>{v}</span>
                  <span style={{fontFamily: text, fontSize: 15, fontWeight: 500, color: P.inkFaint}}>bpm</span>
                </div>
              </div>
            ))}
          </div>
          <div style={{marginTop: 12}}>
            <Rule />
          </div>
          <div style={{display: 'flex', marginTop: 8}}>
            <div style={{width: 24, height: H, position: 'relative'}}>
              {[160, 140, 120, 100, 80, 60, 40].map((v) => (
                <span key={v} style={{...T.labelSmall, position: 'absolute', top: y(v) - 8, right: 4}}>
                  {v}
                </span>
              ))}
            </div>
            <svg width={W} height={H} style={{display: 'block', overflow: 'visible'}}>
              <rect x={0} y={y(120)} width={W - 8} height={y(50) - y(120)} fill={P.dark ? '#1C1D1D' : '#CFD0CF'} />
              <line x1={0} x2={W - 8} y1={y(120)} y2={y(120)} stroke={P.edge} strokeDasharray="4 4" />
              <line x1={0} x2={W - 8} y1={y(50)} y2={y(50)} stroke={P.edge} strokeDasharray="4 4" />
              <line x1={0} x2={W - 8} y1={H} y2={H} stroke={P.hairline} />
              <polyline points={pts.slice(0, shown).map(([a, b]) => `${a},${b}`).join(' ')} fill="none" stroke={P.ink} strokeWidth={2} strokeLinejoin="round" />
              <circle cx={last[0]} cy={last[1]} r={5} fill={P.ink} stroke={P.face} strokeWidth={2} />
            </svg>
          </div>
          <div style={{display: 'flex', justifyContent: 'space-between', marginLeft: 26, marginRight: 8, marginTop: 4}}>
            {['09:08', '09:22', '09:36'].map((l) => (
              <span key={l} style={T.labelSmall}>
                {l}
              </span>
            ))}
          </div>
          <div style={{display: 'flex', alignItems: 'center', gap: 8, marginTop: 14}}>
            <div style={{width: 20, height: 12, background: P.dark ? '#1C1D1D' : '#CFD0CF', border: `1px solid ${P.edge}`, borderRadius: 2}} />
            <span style={T.bodySmall}>Safe range 50–120 bpm</span>
          </div>
        </Window>
      </div>
      <NavBar selected={1} />
    </div>
  );
};

// ---------- the fall countdown (FallCountdownDialog) ----------
export const CountdownDialog: React.FC<{seconds: number; fraction: number; calling: boolean; appear: number}> = ({seconds, fraction, calling, appear}) => {
  const P = usePal();
  const T = typo(P);
  const figure = figureOf(P);
  const D = 132;
  const ch = D * 0.1;
  const r = D / 2 - ch / 2 - 1;
  const circ = 2 * Math.PI * r;
  const steps = ['Detected', 'Countdown', 'Calling'];
  const current = calling ? 2 : 1;
  return (
    <div style={{position: 'absolute', inset: 0}}>
      <div style={{position: 'absolute', inset: 0, background: 'rgba(0,0,0,0.54)', opacity: appear}} />
      <div
        style={{
          position: 'absolute',
          left: 20,
          right: 20,
          top: 142,
          background: P.face,
          borderRadius: 28,
          boxShadow: `inset 0 0 0 1px ${P.hairline}`,
          opacity: appear,
          scale: String(0.94 + 0.06 * appear),
        }}
      >
        <div style={{padding: '24px 24px 8px', textAlign: 'center'}}>
          <div style={{...T.headlineMedium, fontWeight: 700, color: P.dangerInk}}>Fall Detected</div>
          <div style={{display: 'flex', alignItems: 'flex-start', marginTop: 16}}>
            {steps.map((s, i) => (
              <React.Fragment key={s}>
                {i > 0 && <div style={{flex: 1, height: 2, marginTop: 7, background: i <= current ? 'rgba(196,43,34,0.6)' : P.hairline}} />}
                <div style={{flex: 3, display: 'flex', flexDirection: 'column', alignItems: 'center'}}>
                  <div style={{height: 16, display: 'flex', alignItems: 'center'}}>
                    {i < current ? (
                      <svg width={16} height={16} viewBox="0 0 24 24">
                        <path d="M12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2zm-2 15l-5-5 1.41-1.41L10 14.17l7.59-7.59L19 8l-9 9z" fill={P.dangerInk} fillOpacity={0.8} />
                      </svg>
                    ) : (
                      <Led color={i === current ? P.danger : P.groove} size={12} />
                    )}
                  </div>
                  <span style={{...T.labelSmall, marginTop: 8, color: i === current ? P.dangerInk : i < current ? P.inkSoft : P.inkFaint}}>{s}</span>
                </div>
              </React.Fragment>
            ))}
          </div>
          <div style={{display: 'flex', justifyContent: 'center', marginTop: 16}}>
            <div style={{width: D, height: D, position: 'relative'}}>
              <svg width={D} height={D} style={{position: 'absolute', inset: 0}}>
                <circle cx={D / 2} cy={D / 2} r={r} fill="none" stroke={P.groove} strokeWidth={ch} />
                <circle
                  cx={D / 2}
                  cy={D / 2}
                  r={r}
                  fill="none"
                  stroke={P.danger}
                  strokeWidth={ch - 4}
                  strokeLinecap="round"
                  strokeDasharray={`${circ * Math.max(0.0001, fraction)} ${circ}`}
                  transform={`rotate(-90 ${D / 2} ${D / 2})`}
                />
              </svg>
              <div style={{position: 'absolute', inset: 0, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center'}}>
                <span style={figure(52, P.dangerInk)}>{seconds}</span>
                <span style={{...T.bodySmall, marginTop: 2}}>{seconds === 1 ? 'second' : 'seconds'}</span>
              </div>
            </div>
          </div>
          <div style={{...T.bodyMedium, color: P.ink, marginTop: 16}}>
            {calling ? 'Calling the patient now.' : 'The patient will be called automatically when the countdown ends.'}
          </div>
          {!calling && <div style={{...T.bodySmall, marginTop: 4}}>False alarm? Tap “Mark as safe” to cancel the call.</div>}
        </div>
        <div style={{padding: '12px 24px 20px', display: 'flex', flexDirection: 'column', gap: 12}}>
          <Key face={calling ? 'rgba(196,43,34,0.72)' : P.dangerKey} lip={P.dangerLip} legend="#fff">
            <Call size={20} color="#fff" />
            {calling ? 'Calling…' : 'Call now'}
          </Key>
          <MarkSafeKey />
        </div>
      </div>
    </div>
  );
};

// ---------- Android: the heads-up notification and the call ----------
export const HeadsUp: React.FC<{slide: number}> = ({slide}) => {
  const P = usePal();
  return (
  <div
    style={{
      position: 'absolute',
      left: 8,
      right: 8,
      top: 4,
      borderRadius: 24,
      background: P.dark ? '#2B2C2E' : '#F7F6F4',
      boxShadow: '0 12px 28px -10px rgba(0,0,0,0.35), 0 0 0 1px rgba(0,0,0,0.04)',
      padding: '14px 16px 10px',
      translate: `0px ${(1 - slide) * -150}px`,
      opacity: Math.min(1, slide * 1.5),
      fontFamily: text,
      color: P.ink,
    }}
  >
    <div style={{display: 'flex', alignItems: 'center', gap: 8, fontSize: 12.5, color: P.inkSoft}}>
      <div style={{width: 20, height: 20, borderRadius: 10, background: P.key, display: 'flex', alignItems: 'center', justifyContent: 'center'}}>
        <Mark size={12} color={P.onKey} />
      </div>
      <span style={{fontWeight: 500}}>MediWrist</span>
      <span>• now</span>
    </div>
    <div style={{fontSize: 15, fontWeight: 600, marginTop: 8}}>Fall Detected: Margaret Tan</div>
    <div style={{fontSize: 14, lineHeight: '19px', color: P.inkSoft, marginTop: 2}}>Tap “Call patient” to call now, or “Mark as safe” if this was a false alarm.</div>
    <div style={{display: 'flex', gap: 22, marginTop: 10, fontSize: 14, fontWeight: 600, color: P.accent}}>
      <span>Call patient</span>
      <span>Mark as safe</span>
    </div>
  </div>
  );
};

// The phone's own in-call screen (the system dialer, not MediWrist).
export const InCall: React.FC<{connected: number; seconds: number; ring: number}> = ({connected, seconds, ring}) => {
  const P = usePal();
  return (
  <div style={{position: 'absolute', inset: 0, background: P.dark ? 'linear-gradient(180deg, #23262B 0%, #121314 60%)' : 'linear-gradient(180deg, #E9ECF1 0%, #F6F6F4 55%)', fontFamily: text, color: P.ink, textAlign: 'center'}}>
    <div style={{marginTop: 40, fontSize: 15, color: connected > 0.5 ? P.safeInk : P.inkSoft, fontWeight: 500}}>
      {connected > 0.5 ? `00:${String(seconds).padStart(2, '0')}` : 'Calling…'}
    </div>
    <div style={{fontFamily: display, fontSize: 34, fontWeight: 500, marginTop: 10}}>Margaret Tan</div>
    <div style={{fontSize: 14, color: P.inkFaint, marginTop: 6}}>Mobile · Patient</div>
    <div style={{display: 'flex', justifyContent: 'center', marginTop: 54, position: 'relative'}}>
      {[0, 0.5].map((o) => {
        const p = (ring + o) % 1;
        return (
          <div
            key={o}
            style={{
              position: 'absolute',
              top: 0,
              width: 120,
              height: 120,
              borderRadius: 60,
              border: `2px solid ${P.accent}`,
              scale: String(1 + p * 0.6),
              opacity: (1 - p) * 0.5 * (1 - connected),
            }}
          />
        );
      })}
      <div style={{width: 120, height: 120, borderRadius: 60, background: P.dark ? '#3A4350' : '#C9D2DD', display: 'flex', alignItems: 'center', justifyContent: 'center', fontFamily: display, fontSize: 52, fontWeight: 500, color: P.onAccentWash}}>
        M
      </div>
    </div>
    <div style={{position: 'absolute', left: 0, right: 0, bottom: 150, display: 'flex', justifyContent: 'space-evenly'}}>
      {[
        [<Mic size={26} color={P.ink} />, 'Mute'],
        [<Dialpad size={26} color={P.ink} />, 'Keypad'],
        [<VolumeUp size={26} color={P.ink} />, 'Speaker'],
      ].map(([icon, label], i) => (
        <div key={i} style={{display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 8}}>
          <div style={{width: 64, height: 64, borderRadius: 32, background: P.dark ? '#2E3135' : '#E1E3E6', display: 'flex', alignItems: 'center', justifyContent: 'center'}}>{icon}</div>
          <span style={{fontSize: 13, color: P.inkSoft}}>{label}</span>
        </div>
      ))}
    </div>
    <div style={{position: 'absolute', left: 0, right: 0, bottom: 52, display: 'flex', justifyContent: 'center'}}>
      <div style={{width: 96, height: 60, borderRadius: 30, background: '#D93025', display: 'flex', alignItems: 'center', justifyContent: 'center'}}>
        <CallEnd size={30} color="#fff" />
      </div>
    </div>
  </div>
  );
};

// The app opening: CareLaunchSequence draws the mark, then the app fades in.
export const Launch: React.FC<{draw: number}> = ({draw}) => {
  const P = usePal();
  return (
  <div style={{position: 'absolute', inset: 0, background: P.body, display: 'flex', alignItems: 'center', justifyContent: 'center'}}>
    <Mark size={96} draw={draw} />
  </div>
  );
};

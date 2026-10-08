import React from 'react';
import {alpha, type AppPalette, mix, SCRIM, WHITE} from '../theme';
import {Glyph} from './Glyph';
import {figure, Key, Led, role} from './ui';

// lib/caregiver/fall_countdown_dialog.dart at 360 x 800 dp: the dialog the
// open app shows over Vitals the moment a fall comes in. On Android the
// monitoring service owns the countdown and the call; this dialog mirrors it.
// "Fall Detected", Detected → Countdown → Calling, the red ring draining
// continuously (linearly, as in the app), the line under it, and the two
// responses pinned at the bottom. Words are the app's own.

const STEPS = ['Detected', 'Countdown', 'Calling'] as const;

/** _StepTrack: the current step lit, finished ones checked off, later ones dark. */
const StepTrack: React.FC<{p: AppPalette; current: number}> = ({p, current}) => {
  const t = role(p);
  return (
    <div style={{display: 'flex', alignItems: 'flex-start'}}>
      {STEPS.map((label, i) => (
        <React.Fragment key={label}>
          {i > 0 ? (
            <div style={{flex: 1, height: 2, marginTop: 7, background: i <= current ? alpha(p.danger, 0.6) : p.hairline}} />
          ) : null}
          <div style={{flex: 3, display: 'flex', flexDirection: 'column', alignItems: 'center'}}>
            <div style={{width: 16, height: 16, display: 'flex', alignItems: 'center', justifyContent: 'center'}}>
              {i < current ? (
                <Glyph name="checkCircleRounded" size={16} color={alpha(p.dangerInk, 0.8)} />
              ) : (
                <Led p={p} state={i === current ? 'danger' : 'off'} size={12} />
              )}
            </div>
            <div style={{height: 8}} />
            <span style={{...t.labelSmall, whiteSpace: 'nowrap', color: i === current ? p.dangerInk : i < current ? p.inkSoft : p.inkFaint}}>{label}</span>
          </div>
        </React.Fragment>
      ))}
    </div>
  );
};

/** _CountdownRing: a red ring in a moulded channel that drains as the seconds
 * run, with the seconds left inside it. */
const CountdownRing: React.FC<{p: AppPalette; seconds: number; fraction: number; diameter?: number}> = ({p, seconds, fraction, diameter = 132}) => {
  const c = diameter / 2;
  const channel = diameter * 0.1;
  const r = diameter / 2 - channel / 2 - 1;
  const shadeR = r + channel / 2 - 0.75;
  const f = Math.min(1, Math.max(0, fraction));
  const rad = (deg: number) => ((deg - 90) * Math.PI) / 180;
  const sweep = 360 * f;
  const end: [number, number] = [c + r * Math.cos(rad(sweep)), c + r * Math.sin(rad(sweep))];
  // By night the shade is black; the app blends it into the channel instead.
  const shade = p.isDark ? mix(p.groove, p.shade, 0.35) : p.shade;
  return (
    <div style={{position: 'relative', width: diameter, height: diameter}}>
      <svg width={diameter} height={diameter} style={{position: 'absolute', inset: 0}}>
        <circle cx={c} cy={c} r={r} fill="none" stroke={p.groove} strokeWidth={channel} />
        <path
          d={`M ${c + shadeR * Math.cos(Math.PI * 1.1)} ${c + shadeR * Math.sin(Math.PI * 1.1)} A ${shadeR} ${shadeR} 0 0 1 ${c + shadeR * Math.cos(Math.PI * 1.9)} ${c + shadeR * Math.sin(Math.PI * 1.9)}`}
          fill="none"
          stroke={shade}
          strokeWidth={1.5}
        />
        {f >= 0.999 ? (
          <circle cx={c} cy={c} r={r} fill="none" stroke={p.danger} strokeWidth={channel - 4} />
        ) : f > 0.001 ? (
          <path
            d={`M ${c} ${c - r} A ${r} ${r} 0 ${sweep > 180 ? 1 : 0} 1 ${end[0]} ${end[1]}`}
            fill="none"
            stroke={p.danger}
            strokeWidth={channel - 4}
            strokeLinecap="round"
          />
        ) : null}
      </svg>
      <div style={{position: 'absolute', inset: 18, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center'}}>
        <span style={figure(p, 52, p.dangerInk)}>{seconds}</span>
        <div style={{height: 2}} />
        <span style={role(p).bodySmall}>{seconds === 1 ? 'second' : 'seconds'}</span>
      </div>
    </div>
  );
};

/** CircularProgressIndicator, as the busy keys show it: an arc turning. */
const Spinner: React.FC<{color: string; turn: number; size?: number}> = ({color, turn, size = 18}) => {
  const r = size / 2 - 1.2;
  return (
    <svg width={size} height={size} style={{display: 'block', rotate: `${turn}deg`}}>
      <path d={`M ${size / 2} ${size / 2 - r} A ${r} ${r} 0 1 1 ${size / 2 - r} ${size / 2}`} fill="none" stroke={color} strokeWidth={2.4} strokeLinecap="round" />
    </svg>
  );
};

export type CountdownDialogProps = {
  p: AppPalette;
  /** The whole seconds shown in the ring. */
  seconds: number;
  /** 0..1: how much of the ring is still lit (drains continuously). */
  fraction: number;
  /** The countdown ran out: "Calling" lights and the call goes out. */
  calling?: boolean;
  /** 0..1: the dialog fading in over the screen (or out). */
  shown?: number;
  callDown?: number;
  safeDown?: number;
  /** Degrees the busy spinner has turned (drive from the frame). */
  spin?: number;
  /** False for a second dialog laid over the first (a cross-dissolve), so
   * the barrier isn't darkened twice. */
  scrim?: boolean;
};

/** The scrim and the dialog, to lay over a 360 x 800 screen. */
export const CountdownDialog: React.FC<CountdownDialogProps> = ({
  p,
  seconds,
  fraction,
  calling = false,
  shown = 1,
  callDown = 0,
  safeDown = 0,
  spin = 0,
  scrim = true,
}) => {
  const t = role(p);
  return (
    <div style={{position: 'absolute', inset: 0, opacity: shown}}>
      {/* showDialog's barrier: black at 54%. */}
      {scrim ? <div style={{position: 'absolute', inset: 0, background: SCRIM}} /> : null}
      <div
        style={{
          position: 'absolute',
          left: 20,
          right: 20,
          top: '50%',
          translate: '0px -50%',
          scale: String(0.96 + 0.04 * shown),
          background: p.face,
          borderRadius: 28,
          boxShadow: `inset 0 0 0 1px ${p.hairline}`,
          display: 'flex',
          flexDirection: 'column',
        }}
      >
        <div style={{padding: '24px 24px 8px 24px', display: 'flex', flexDirection: 'column', alignItems: 'stretch'}}>
          <div style={{...t.criticalHeadline, color: p.dangerInk, textAlign: 'center'}}>Fall Detected</div>
          <div style={{height: 16}} />
          <StepTrack p={p} current={calling ? 2 : 1} />
          <div style={{height: 16}} />
          <div style={{display: 'flex', justifyContent: 'center'}}>
            <CountdownRing p={p} seconds={seconds} fraction={fraction} />
          </div>
          <div style={{height: 16}} />
          <div style={{...t.bodyMedium, color: p.ink, textAlign: 'center'}}>
            {calling ? 'Calling the patient now.' : 'The patient will be called automatically when the countdown ends.'}
          </div>
        </div>
        <div style={{padding: '12px 24px 20px 24px', display: 'flex', flexDirection: 'column', gap: 12}}>
          <Key face={calling ? alpha(p.dangerKey, 0.72) : p.dangerKey} lip={p.dangerLip} height={52} down={callDown} padding="12px 22px">
            {calling ? <Spinner color={WHITE} turn={spin} /> : <Glyph name="callRounded" size={18} color={WHITE} />}
            <span style={{width: 8}} />
            <span style={{...t.labelLarge, color: WHITE}}>{calling ? 'Calling…' : 'Call now'}</span>
          </Key>
          <Key face={p.safeWash} lip={p.safeLip} height={52} down={safeDown} edge={alpha(p.safe, 0.55)} padding="12px 22px">
            <Glyph name="checkCircleOutlineRounded" size={18} color={p.safeInk} />
            <span style={{width: 8}} />
            <span style={{...t.labelLarge, color: p.safeInk}}>Mark as safe</span>
          </Key>
        </div>
      </div>
    </div>
  );
};

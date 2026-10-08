import React from 'react';
import {alpha, type AppPalette, WHITE} from '../theme';
import {NavBar, TopBar} from './Chrome';
import {Glyph} from './Glyph';
import {EngravedRule, figure, Key, Led, type LedState, RangeGroove, type RingState, role, StatusRing, unit, Window} from './ui';

// lib/caregiver/monitor_view.dart at 360 x 800 dp: the status panel, the two
// reading windows, motion. Strings are the app's own.

const HEADLINE: Record<Exclude<RingState, 'waiting'>, string> = {
  clear: 'All Clear',
  check: 'Heart Rate High',
  fall: 'Fall Detected',
};

const DETAIL: Record<Exclude<RingState, 'waiting'>, string> = {
  clear: 'Readings in range, no fall detected',
  check: 'Outside the safe range',
  fall: 'The wristband detected a possible fall',
};

const THRESHOLDS = {minHeartRate: 50, maxHeartRate: 120, minSpo2: 92};

/** The face key that opens a reading's trend (_TrendKey). */
const TrendKey: React.FC<{p: AppPalette; down?: number}> = ({p, down = 0}) => (
  <Key face={p.face} lip={p.lip} height={40} down={down} padding="6px 4px 6px 12px">
    <span style={{...role(p).labelMedium, color: p.accent}}>Trend</span>
    <Glyph name="chevronRightRounded" size={20} color={p.accent} />
  </Key>
);

/** Not part of the app: a ring a video can light around the window the
 * narration names (the ad's "heart rate", "blood oxygen", "falls"). */
const Highlight: React.FC<{p: AppPalette; amount: number}> = ({p, amount}) =>
  amount > 0 ? (
    <div
      style={{
        position: 'absolute',
        inset: 0,
        borderRadius: 22,
        boxShadow: `0 0 0 ${3 * amount}px ${p.accent}, 0 0 0 ${10 * amount}px ${alpha(p.accent, 0.16 * amount)}`,
      }}
    />
  ) : null;

const ReadingWindow: React.FC<{
  p: AppPalette;
  icon: 'favoriteBorderRounded' | 'waterDropOutlined';
  title: string;
  value: React.ReactNode;
  unitText: string;
  state: LedState;
  status: string;
  range: string;
  groove: React.ReactNode;
  lit?: number;
  trendDown?: number;
}> = ({p, icon, title, value, unitText, state, status, range, groove, lit = 0, trendDown = 0}) => {
  const t = role(p);
  return (
    <Window p={p} padding="12px 12px 16px 16px" style={{flex: 1, minWidth: 0}}>
      <Highlight p={p} amount={lit} />
      <div style={{minHeight: 40, display: 'flex', alignItems: 'center'}}>
        <Glyph name={icon} size={22} color={p.inkSoft} />
        <div style={{flex: 1}} />
        <TrendKey p={p} down={trendDown} />
      </div>
      <div style={t.titleSmall}>{title}</div>
      <div style={{height: 4}} />
      <div style={{display: 'flex', alignItems: 'baseline'}}>
        <span style={figure(p, 56)}>{value}</span>
        <span style={{width: unitText === '%' ? 2 : 6}} />
        <span style={unit(p)}>{unitText}</span>
      </div>
      <div style={{height: 8}} />
      <div style={{paddingRight: 4}}>{groove}</div>
      <div style={{height: 8}} />
      <div style={{...t.labelMedium, color: state === 'warn' ? p.warnInk : state === 'safe' ? p.safeInk : p.inkSoft}}>{status}</div>
      <div style={{height: 4}} />
      <div style={t.bodySmall}>{range}</div>
    </Window>
  );
};

/** MwCallKey: the round red key that stands where the ring was in a fall. */
export const CallKey: React.FC<{p: AppPalette; size?: number; down?: number}> = ({p, size = 136, down = 0}) => {
  // MwCallKey: the legend wraps to "Call / patient" in 72% of the key, and a
  // FittedBox scales icon and legend down together when they're taller than
  // the key's inside (40 icon + 8 + two 20 lines in 112 − 32).
  const fit = Math.min(1, (size - 32) / (40 + 8 + 40));
  return (
    <Key face={p.dangerKey} lip={p.dangerLip} height={size} radius={size / 2} down={down} padding="16px" style={{width: size}}>
      <div style={{display: 'flex', flexDirection: 'column', alignItems: 'center', width: size * 0.72, scale: String(fit)}}>
        <Glyph name="callRounded" size={40} color={WHITE} />
        <div style={{height: 8}} />
        <span style={{...role(p).labelLarge, color: WHITE, textAlign: 'center'}}>Call patient</span>
      </div>
    </Key>
  );
};

/** MwKeys.safe with its icon: the green key that puts the alarm out. */
export const MarkSafeKey: React.FC<{p: AppPalette; down?: number}> = ({p, down = 0}) => (
  <Key face={p.safeWash} lip={p.safeLip} height={52} down={down} edge={alpha(p.safe, 0.55)} padding="12px 22px">
    <Glyph name="checkCircleOutlineRounded" size={18} color={p.safeInk} style={{marginRight: 8}} />
    <span style={{...role(p).labelLarge, color: p.safeInk}}>Mark as safe</span>
  </Key>
);

export type VitalsProps = {
  p: AppPalette;
  state?: Exclude<RingState, 'waiting'>;
  hr?: number;
  spo2?: number;
  /** The figures as drawn; lets a scene roll the digits. */
  hrText?: React.ReactNode;
  spo2Text?: React.ReactNode;
  updated?: string;
  ringDrawn?: number;
  callDown?: number;
  safeDown?: number;
  /** For the ad: which window to light, how much, and the heart rate's
   * Trend key held down. */
  lit?: 'hr' | 'spo2' | 'motion' | null;
  litAmount?: number;
  trendDown?: number;
};

export const VitalsScreen: React.FC<VitalsProps> = ({
  p,
  state = 'clear',
  hr = 72,
  spo2 = 98,
  hrText,
  spo2Text,
  updated = '9:36 AM',
  ringDrawn = 1,
  callDown = 0,
  safeDown = 0,
  lit = null,
  litAmount = 1,
  trendDown = 0,
}) => {
  const t = role(p);
  const fall = state === 'fall';
  const hrOut = hr > THRESHOLDS.maxHeartRate || hr < THRESHOLDS.minHeartRate;
  const spo2Out = spo2 < THRESHOLDS.minSpo2;
  const hrState: LedState = hrOut ? 'warn' : 'safe';
  const spo2State: LedState = spo2Out ? 'warn' : 'safe';
  const hrPad = (THRESHOLDS.maxHeartRate - THRESHOLDS.minHeartRate) * 0.45;
  const headlineColor = fall ? p.dangerInk : state === 'check' ? p.warnInk : p.ink;
  const tint = fall ? p.dangerWash : state === 'check' ? p.warnWash : undefined;
  const edge = fall ? alpha(p.danger, 0.55) : state === 'check' ? alpha(p.warn, 0.6) : undefined;

  return (
    <div style={{width: 360, height: 800, background: p.body, display: 'flex', flexDirection: 'column'}}>
      <TopBar p={p} title="Live Vitals" />
      {/* The face fills the space between the bars; when it's taller (a fall,
          with the Call key and Mark as safe), it runs on under the nav bar,
          as the app's scrolling page does. */}
      <div style={{padding: '8px 16px 12px 16px', display: 'flex', flexDirection: 'column', gap: 12, flex: 1, minHeight: 0, overflow: 'hidden'}}>
        <Window p={p} padding="16px 16px 12px 16px" tint={tint} edge={edge}>
          <div style={{display: 'flex', justifyContent: 'center'}}>
            {/* In a fall the screen fits its face to the phone, so the Call
                key stands at its smallest size, 112 (monitor_view.dart). */}
            {fall ? <CallKey p={p} size={112} down={callDown} /> : <StatusRing p={p} state={state} size={136} drawn={ringDrawn} />}
          </div>
          <div style={{height: 12}} />
          <div style={{...(fall ? t.criticalHeadline : t.headlineMedium), color: headlineColor, textAlign: 'center'}}>{HEADLINE[state]}</div>
          <div style={{height: 4}} />
          <div style={{...t.bodyMedium, textAlign: 'center'}}>{DETAIL[state]}</div>
          {fall ? (
            <>
              <div style={{height: 20}} />
              <MarkSafeKey p={p} down={safeDown} />
            </>
          ) : null}
          <div style={{height: 12}} />
          <EngravedRule p={p} />
          <div style={{height: 4}} />
          <div style={{display: 'flex', justifyContent: 'space-between', alignItems: 'center'}}>
            <div style={{display: 'flex', alignItems: 'center', gap: 8}}>
              <Led p={p} state="safe" size={9} />
              <span style={t.labelMedium}>Connected to Device</span>
            </div>
            <span style={t.bodySmall}>Updated {updated}</span>
          </div>
        </Window>
        <div style={{display: 'flex', gap: 12}}>
          <ReadingWindow
            p={p}
            icon="favoriteBorderRounded"
            title="Heart Rate"
            value={hrText ?? hr}
            unitText="bpm"
            state={hrState}
            status={hr > THRESHOLDS.maxHeartRate ? 'Above range' : hr < THRESHOLDS.minHeartRate ? 'Below range' : 'In range'}
            range={`Safe ${THRESHOLDS.minHeartRate}–${THRESHOLDS.maxHeartRate} bpm`}
            lit={lit === 'hr' ? litAmount : 0}
            trendDown={trendDown}
            groove={
              <RangeGroove
                p={p}
                width={126}
                value={hr}
                min={Math.min(THRESHOLDS.minHeartRate - hrPad, hr - 5)}
                max={Math.max(THRESHOLDS.maxHeartRate + hrPad, hr + 5)}
                safeMin={THRESHOLDS.minHeartRate}
                safeMax={THRESHOLDS.maxHeartRate}
                state={hrState}
              />
            }
          />
          <ReadingWindow
            p={p}
            icon="waterDropOutlined"
            title="Blood Oxygen"
            value={spo2Text ?? spo2}
            unitText="%"
            state={spo2State}
            status={spo2Out ? 'Below range' : 'In range'}
            range={`Safe ${THRESHOLDS.minSpo2}% and above`}
            lit={lit === 'spo2' ? litAmount : 0}
            groove={
              <RangeGroove
                p={p}
                width={126}
                value={spo2}
                min={Math.min(THRESHOLDS.minSpo2 - 10, spo2 - 2)}
                max={Math.max(100, spo2)}
                safeMin={THRESHOLDS.minSpo2}
                safeMax={100}
                state={spo2State}
              />
            }
          />
        </div>
        <Window p={p}>
          <Highlight p={p} amount={lit === 'motion' ? litAmount : 0} />
          <div style={{display: 'flex', alignItems: 'center'}}>
            <div style={{flex: 1}}>
              <div style={{display: 'flex', alignItems: 'center', gap: 8}}>
                <Glyph name="motion" size={22} color={p.inkSoft} />
                <span style={t.titleSmall}>Motion</span>
              </div>
              <div style={{height: 8}} />
              <div style={{...t.labelMedium, color: fall ? p.dangerInk : p.safeInk}}>{fall ? 'Fall alert active' : 'No fall detected'}</div>
            </div>
            {fall ? null : <span style={figure(p, 22)}>Normal</span>}
          </div>
        </Window>
      </div>
      <NavBar p={p} selected={0} alertLit={fall} />
    </div>
  );
};

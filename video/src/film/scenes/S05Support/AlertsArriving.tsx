import React from 'react';
import {NavBar, TopBar} from '../../app/Chrome';
import {Glyph} from '../../app/Glyph';
import {figure, Key, RangeGroove, recess, role, unit, Window} from '../../app/ui';
import {lerp} from '../../components/anim';
import {alpha, type AppPalette} from '../../theme';

// A scene-local copy of app/AlertsScreen.tsx (lib/caregiver/alerts_view.dart)
// that keeps its header honest while the open alerts arrive one by one: the
// "Needs Attention" group comes with the first alert, its count pill says
// how many are open, and "Acknowledge all" shows only once two are (as the
// app offers it). Before the first one arrives the page is what the app
// shows with nothing open: the "No Open Alerts" line above the history
// (_NothingOpen, alerts-handled-light.png). The alert windows and chrome
// are the shared port's, unchanged; the history follows the Dart's
// _TimelineEntry geometry.

type OpenAlert = {headline: string; time: string; value: number; unitText: string; range: string; groove: {min: number; max: number; safeMin: number; safeMax: number}};

const OPEN: OpenAlert[] = [
  {headline: 'Heart Rate High', time: 'Today, 9:31 AM', value: 131, unitText: 'bpm', range: 'Safe 50–120 bpm', groove: {min: 18.5, max: 151.5, safeMin: 50, safeMax: 120}},
  {headline: 'Blood Oxygen Low', time: 'Today, 8:56 AM', value: 89, unitText: '%', range: 'Safe 92% and above', groove: {min: 82, max: 100, safeMin: 92, safeMax: 100}},
];

const AlertWindow: React.FC<{p: AppPalette; alert: OpenAlert}> = ({p, alert}) => {
  const t = role(p);
  return (
    <Window p={p} padding="12px 16px 12px 16px" tint={p.warnWash} edge={alpha(p.warn, 0.6)}>
      <div style={{display: 'flex', alignItems: 'center'}}>
        <Glyph name="warningAmberRounded" size={20} color={p.warnInk} />
        <span style={{...t.labelMedium, color: p.warnInk, marginLeft: 8}}>Warning</span>
        <div style={{flex: 1}} />
        <span style={t.bodySmall}>{alert.time}</span>
      </div>
      <div style={{height: 8}} />
      <div style={{display: 'flex', alignItems: 'baseline'}}>
        <span style={t.headlineSmall}>{alert.headline}</span>
        <div style={{flex: 1}} />
        <span style={figure(p, 32, p.warnInk)}>{alert.value}</span>
        <span style={{width: alert.unitText === '%' ? 2 : 5}} />
        <span style={unit(p)}>{alert.unitText}</span>
      </div>
      <div style={{height: 12}} />
      <RangeGroove p={p} width={296} value={alert.value} state="warn" {...alert.groove} />
      <div style={{height: 12}} />
      <div style={{display: 'flex', alignItems: 'center', gap: 12}}>
        <span style={{...t.bodySmall, flex: 1}}>{alert.range}</span>
        <Key face={p.key} lip={p.keyLip} height={52} padding="0 20px 0 16px">
          <Glyph name="checkRounded" size={20} color={p.onKey} style={{marginRight: 8}} />
          <span style={{...t.labelLarge, color: p.onKey}}>Acknowledge</span>
        </Key>
      </div>
    </Window>
  );
};

/** Material's done_all_rounded. */
const DONE_ALL =
  'M17.3 6.3c-.39-.39-1.02-.39-1.41 0l-5.64 5.64 1.41 1.41L17.3 7.7c.38-.38.38-1.02 0-1.4zm4.24-.01l-9.88 9.88-3.48-3.47c-.39-.39-1.02-.39-1.41 0-.39.39-.39 1.02 0 1.41l4.18 4.18c.39.39 1.02.39 1.41 0L22.95 7.71c.39-.39.39-1.02 0-1.41h-.01c-.38-.4-1.01-.4-1.4-.01zM1.12 14.12L5.3 18.3c.39.39 1.02.39 1.41 0l.7-.7-4.88-4.9c-.39-.39-1.02-.39-1.41 0-.39.39-.39 1.03 0 1.42z';

/** _NothingOpen: a window with a green glyph well (MwGlyphWell, 40 dp, the
 * glyph at 52%) and "No Open Alerts". */
const NothingOpen: React.FC<{p: AppPalette}> = ({p}) => {
  const t = role(p);
  return (
    <Window p={p} padding="12px 16px">
      <div style={{display: 'flex', alignItems: 'center'}}>
        <div style={{width: 40, height: 40, borderRadius: 20, background: p.safeWash, boxShadow: recess(p), display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0}}>
          <svg width={21} height={21} viewBox="0 0 24 24" style={{display: 'block'}}>
            <path d={DONE_ALL} fill={p.safeInk} />
          </svg>
        </div>
        <div style={{width: 12}} />
        <span style={t.titleSmall}>No Open Alerts</span>
      </div>
    </Window>
  );
};

const HISTORY = [
  ['Fall Detected', 'Yesterday, 7:36 AM'],
  ['Heart Rate Low · 44 bpm', '22 Sep, 7:36 AM'],
] as const;

/** _TimelineEntry: a 26 dp well on a 40 dp column, the rail between wells
 * cut in the edge tone, the words 12 dp beside it. (The shared port draws
 * 32 dp wells and a shorter step, so this copy follows the Dart.) */
const TimelineEntry: React.FC<{p: AppPalette; title: string; time: string; first: boolean; last: boolean}> = ({p, title, time, first, last}) => {
  const t = role(p);
  const rail = (shown: boolean): React.CSSProperties => ({width: 2, background: shown ? p.edge : 'transparent'});
  return (
    <div style={{display: 'flex', alignItems: 'stretch'}}>
      <div style={{width: 40, display: 'flex', flexDirection: 'column', alignItems: 'center'}}>
        <div style={{...rail(!first), height: first ? 0 : 10}} />
        <div style={{width: 26, height: 26, borderRadius: 13, background: p.window, boxShadow: recess(p, 1.5), display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0}}>
          <Glyph name="checkRounded" size={15} color={p.inkSoft} />
        </div>
        <div style={{...rail(!last), flex: 1}} />
      </div>
      <div style={{width: 12}} />
      <div style={{paddingTop: first ? 2 : 12, paddingBottom: last ? 0 : 18}}>
        <div style={{...t.titleMedium, fontWeight: 400, color: p.inkSoft}}>{title}</div>
        <div style={{height: 2}} />
        <div style={t.bodySmall}>{time}</div>
      </div>
    </div>
  );
};

/** The list opening up for a new alert, as the app's AnimatedSize does:
 * `t` 0..1 of the block's own height, pushing the history below it down.
 * The heights are the blocks' laid-out heights in dp (as in
 * alerts-list-light.png and alerts-handled-light.png), so the history
 * moves exactly as far as the block grows and no further. */
const Grow: React.FC<{t: number; height: number; children: React.ReactNode}> = ({t, height, children}) => (
  t >= 1 ? <div style={{flexShrink: 0}}>{children}</div> : <div style={{height: t * height, overflow: 'hidden', flexShrink: 0}}>{children}</div>
);

/** The laid-out heights, in dp: the Needs Attention header (48; the first
 * window follows it directly, as openList does) and the first window; the
 * 12 dp gap and the second; the No Open Alerts window. */
const HEIGHT = {first: 48 + 179, second: 12 + 178, nothingOpen: 63};

/** The alert itself fading and rising into the space opened for it, a
 * moment behind the space. */
const Arrival: React.FC<{t: number; children: React.ReactNode}> = ({t, children}) => (
  <div style={{opacity: t, translate: `0px ${(1 - t) * 10}px`}}>{children}</div>
);

/** Per open alert, `open` 0..1 opens its space in the list and `shown`
 * 0..1 brings it in (start `shown` a little after `open`). */
/** `cleared` 0..1 takes the "No Open Alerts" line away as the first alert
 * comes (it should be gone a little before `open[0]` completes). */
export const AlertsArriving: React.FC<{p: AppPalette; cleared: number; open: [number, number]; shown: [number, number]}> = ({p, cleared, open, shown}) => {
  const t = role(p);
  // The count and "Acknowledge all" change together, as the second alert
  // shows: the app offers Acknowledge all only while two are open.
  const count = shown[1] > 0.5 ? 2 : 1;
  const all = Math.max(0, shown[1] * 2 - 1);
  return (
    <div style={{width: 360, height: 800, background: p.body, display: 'flex', flexDirection: 'column'}}>
      <TopBar p={p} title="Alerts" />
      <div style={{padding: '8px 16px 32px 16px', display: 'flex', flexDirection: 'column', flex: 1, overflow: 'hidden'}}>
        {/* One slot: the No Open Alerts line fades where it stands, then the
            slot opens from its height to the group's, so the header takes
            the line's place and the history only ever moves down. */}
        <div style={{position: 'relative', flexShrink: 0, ...(open[0] < 1 ? {height: lerp(HEIGHT.nothingOpen, HEIGHT.first, open[0]), overflow: 'hidden'} : {})}}>
          {cleared < 1 ? (
            <div style={{position: 'absolute', left: 0, top: 0, right: 0, opacity: 1 - cleared}}>
              <NothingOpen p={p} />
            </div>
          ) : null}
          {/* MwLegend: 4 dp in, at least 48 tall; the Wrap's 8 dp between
              the Acknowledge all text key (12 dp padding) and the pill. */}
          <div style={{display: 'flex', alignItems: 'center', minHeight: 48, paddingLeft: 4, opacity: Math.min(1, open[0] * 2)}}>
            <span style={{...t.labelMedium, flex: 1}}>Needs Attention</span>
            <span style={{...t.labelLarge, color: p.accent, padding: '0 12px', marginRight: 8, opacity: all}}>Acknowledge all</span>
            <div style={{background: p.warnWash, borderRadius: 999, padding: '4px 14px', boxShadow: recess(p)}}>
              <span style={figure(p, 16, p.warnInk)}>{count}</span>
            </div>
          </div>
          <Arrival t={shown[0]}>
            <AlertWindow p={p} alert={OPEN[0]} />
          </Arrival>
        </div>
        <Grow t={open[1]} height={HEIGHT.second}>
          <div style={{height: 12}} />
          <Arrival t={shown[1]}>
            <AlertWindow p={p} alert={OPEN[1]} />
          </Arrival>
        </Grow>
        <div style={{height: 24}} />
        {/* MwLegend with the Clear TextButton, which stands 50 dp tall here
            (measured on alerts-handled-light.png), then Mw.space1. */}
        <div style={{display: 'flex', alignItems: 'center', minHeight: 50, paddingLeft: 4}}>
          <span style={{...t.labelMedium, flex: 1}}>Acknowledged</span>
          <Glyph name="deleteSweepOutlined" size={20} color={p.inkSoft} />
          <span style={{...t.labelLarge, color: p.inkSoft, marginLeft: 8, marginRight: 12}}>Clear</span>
        </div>
        <div style={{height: 4}} />
        <div style={{paddingLeft: 4}}>
          {HISTORY.map(([title, time], i) => (
            <TimelineEntry key={title} p={p} title={title} time={time} first={i === 0} last={i === HISTORY.length - 1} />
          ))}
        </div>
      </div>
      <NavBar p={p} selected={2} />
    </div>
  );
};

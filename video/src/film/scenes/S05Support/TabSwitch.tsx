import React from 'react';
import {TopBar} from '../../app/Chrome';
import {interpolate} from 'remotion';
import {tween} from '../../components/anim';
import {type AppPalette, EASE} from '../../theme';
import {NavBar} from './NavBar';

// The app changing tabs, as HomeScreen does it: the top bar and the nav bar
// stay put; only the page between them moves.
// - MwTabSwitcher: the new page slides in from 8% of the width in the
//   direction of travel and fades up (300 ms, settle) while the old one
//   slides 8% the other way and fades out (160 ms). AnimatedSwitcher runs
//   the outgoing page's ease-in backwards, so it fades fastest at first
//   and the two pages barely overlap.
// - MwTopBar: the page name crossfades (320 ms); here the new name starts
//   with the page and the old one is gone once the new is half up, so the
//   two names never read as one and the bar is never blank.
// - _NavKey: the new tab latches into its well (180 ms, settle).
// Pages are whole 360 x 800 screens; their own bars are covered by the
// shared ones, which are opaque on the body like the app's.

export type TabChange = {at: number; to: number};

const TITLES = ['Live Vitals', 'Trends', 'Alerts', 'Device', 'Profile'];
const TRAVEL = 360 * 0.08;

export const TabSwitch: React.FC<{
  p: AppPalette;
  frame: number;
  fps: number;
  /** The tab shown before the first change. */
  first: number;
  changes: TabChange[];
  page: (index: number) => React.ReactNode;
}> = ({p, frame, fps, first, changes, page}) => {
  const s = (seconds: number) => Math.round(seconds * fps);
  const i = changes.reduce((last, change, n) => (frame >= change.at ? n : last), -1);
  const now = i < 0 ? first : changes[i].to;
  const before = i < 0 ? first : i === 0 ? first : changes[i - 1].to;
  const at = i < 0 ? -Infinity : changes[i].at;

  const pageIn = i < 0 ? 1 : tween(frame, at, s(0.3), EASE.settle);
  // The outgoing page's own animation value, 1 → 0.
  const outgoing = i < 0 ? 0 : EASE.leave(1 - interpolate(frame, [at, at + s(0.16)], [0, 1], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'}));
  const dir = now >= before ? 1 : -1;
  const titleIn = i < 0 ? 1 : tween(frame, at, s(0.3), EASE.settle);
  const titleOld = titleIn > 0.5 ? 0 : outgoing;
  const latch = i < 0 ? 1 : tween(frame, at, s(0.18), EASE.settle);

  const layer: React.CSSProperties = {position: 'absolute', left: 0, top: 0, width: 360, height: 800};
  return (
    <div style={{position: 'relative', width: 360, height: 800, background: p.body, overflow: 'hidden'}}>
      {i >= 0 && outgoing > 0 ? (
        <div style={{...layer, opacity: outgoing, translate: `${-TRAVEL * dir * (1 - outgoing)}px 0px`}}>{page(before)}</div>
      ) : null}
      <div style={{...layer, opacity: pageIn, translate: `${TRAVEL * dir * (1 - pageIn)}px 0px`}}>{page(now)}</div>

      <div style={{position: 'absolute', left: 0, top: 0, width: 360}}>
        <TopBar p={p} title={titleIn < 1 ? '' : TITLES[now]} />
        {titleIn < 1 ? (
          <>
            <div style={{position: 'absolute', inset: 0, opacity: titleOld}}>
              <TopBar p={p} title={TITLES[before]} />
            </div>
            <div style={{position: 'absolute', inset: 0, opacity: titleIn}}>
              <TopBar p={p} title={TITLES[now]} />
            </div>
          </>
        ) : null}
      </div>

      <div style={{position: 'absolute', left: 0, bottom: 0, width: 360}}>
        {latch < 1 ? <NavBar p={p} selected={before} /> : null}
        <div style={{position: latch < 1 ? 'absolute' : 'relative', left: 0, bottom: 0, width: 360, opacity: latch}}>
          <NavBar p={p} selected={now} />
        </div>
      </div>
    </div>
  );
};

export const TAB = {vitals: 0, trends: 1, alerts: 2, device: 3} as const;

import React from 'react';
import {DeviceScreen} from '../../app/DeviceScreen';
import {VitalsScreen} from '../../app/VitalsScreen';
import {alpha, type AppPalette, FILM} from '../../theme';

// The phone's screen in scene 6: the Device tab handing over to Vitals the
// way MwTabSwitcher does it, then the same Vitals screen washed from top to
// bottom into each new look.

/** MwTopBar's height, and enough of the bottom for MwNavigationBar: the
 * chrome that stays put while a tab's page slides. */
const TOP = 64;
const NAV = 80;

/** The Vitals screen the scene shows: All Clear, the app's own demo values. */
export const Vitals: React.FC<{p: AppPalette}> = ({p}) => <VitalsScreen p={p} state="clear" hr={72} spo2={98} />;

/**
 * Device to Vitals, as MwTabSwitcher runs it (navigation.dart): the title and
 * the nav's latch change at once; the incoming page fades in from 8% of the
 * width on the side it comes from (Vitals is to the left of Device) on the
 * settle curve, and the outgoing page fades the other way, faster.
 * `incoming` and `outgoing` are 0..1, already eased.
 */
export const TabSwap: React.FC<{p: AppPalette; started: boolean; incoming: number; outgoing: number}> = ({p, started, incoming, outgoing}) => {
  if (!started) return <DeviceScreen p={p} />;
  const shift = 360 * 0.08;
  const layer: React.CSSProperties = {position: 'absolute', inset: 0};
  return (
    <div style={{position: 'relative', width: 360, height: 800, background: p.body}}>
      {outgoing > 0 ? (
        <div style={{...layer, opacity: outgoing, translate: `${(1 - outgoing) * shift}px 0px`}}>
          <DeviceScreen p={p} />
        </div>
      ) : null}
      <div style={{...layer, opacity: incoming, translate: `${-(1 - incoming) * shift}px 0px`}}>
        <Vitals p={p} />
      </div>
      {/* The chrome, already on Vitals, over both pages. */}
      <div style={{...layer, clipPath: `inset(0px 0px ${800 - TOP}px 0px)`}}>
        <Vitals p={p} />
      </div>
      <div style={{...layer, clipPath: `inset(${800 - NAV}px 0px 0px 0px)`}}>
        <Vitals p={p} />
      </div>
    </div>
  );
};

/** How soft the wipe's leading edge is, in dp. */
const FEATHER = 28;

/**
 * One look washing over the last, top to bottom. `t` 0..1 is how far the
 * wipe has run; its leading edge is feathered so the change reads as a
 * wash, not a cut.
 */
export const ThemeWipe: React.FC<{from: AppPalette; to: AppPalette; t: number}> = ({from, to, t}) => {
  if (t >= 1) return <Vitals p={to} />;
  const edge = -FEATHER + t * (800 + FEATHER * 2);
  const mask = `linear-gradient(to bottom, ${alpha(FILM.ground, 1)} ${edge - FEATHER}px, transparent ${edge}px)`;
  return (
    <div style={{position: 'relative', width: 360, height: 800}}>
      <div style={{position: 'absolute', inset: 0}}>
        <Vitals p={from} />
      </div>
      {t > 0 ? (
        <div style={{position: 'absolute', inset: 0, maskImage: mask, WebkitMaskImage: mask}}>
          <Vitals p={to} />
        </div>
      ) : null}
    </div>
  );
};

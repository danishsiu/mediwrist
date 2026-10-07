import React from 'react';
import {AbsoluteFill, interpolate, useCurrentFrame, useVideoConfig} from 'remotion';
import {Headline} from '../components/Headline';
import {Phone} from '../components/Phone';
import {Pill} from '../components/Pill';
import {Sfx} from '../components/Sfx';
import {PhoneEnter, useScreenSequence} from '../components/Stage';
import {EASE} from '../theme';
import {useLayout} from '../layout';
import {SEQ} from '../timing';

const SCREENS = [
  {src: 'promo/screens/trends-teal-light.png', label: 'Trends over time'},
  {src: 'promo/screens/alerts-teal-light.png', label: 'Out-of-range alerts'},
  {src: 'promo/screens/device-teal-light.png', label: 'Battery at a glance'},
] as const;

/**
 * 42-47 s. The everyday details, quickly: Trends, a reading alert, the
 * wristband's battery. Side by side in landscape; one after another in the
 * vertical cut, where three phones in a row would be too small to read.
 */
export const Support: React.FC = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const {vertical, headline, small} = useLayout();
  const sequence = useScreenSequence(
    SCREENS.map((s, i) => ({src: s.src, at: i * 52})),
    10,
  );
  const shown = Math.min(2, Math.floor((frame + 6) / 52));
  return (
    <AbsoluteFill>
      <div style={{position: 'absolute', left: 0, right: 0, top: vertical ? 170 : 70, display: 'flex', justifyContent: 'center'}}>
        <Headline text="And the everyday details, too." from={4} to={SEQ.support + 10} size={vertical ? headline : 72} align="center" />
      </div>
      {vertical ? (
        <div style={{position: 'absolute', left: 0, right: 0, top: 450, display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 44}}>
          <PhoneEnter from={0}>
            <Phone layers={sequence} height={1040} />
          </PhoneEnter>
          <Pill text={SCREENS[shown].label} size={small + 6} />
        </div>
      ) : (
        <div style={{position: 'absolute', left: 0, right: 0, top: 200, display: 'flex', justifyContent: 'center', gap: 110}}>
          {SCREENS.map((s, i) => {
            const t = interpolate(frame, [6 + i * 6, 6 + i * 6 + Math.round(fps * 0.8)], [0, 1], {
              extrapolateLeft: 'clamp',
              extrapolateRight: 'clamp',
              easing: EASE.settle,
            });
            return (
              <div
                key={s.src}
                style={{
                  display: 'flex',
                  flexDirection: 'column',
                  alignItems: 'center',
                  gap: 30,
                  opacity: t,
                  translate: `0px ${(1 - t) * 70}px`,
                }}
              >
                <Phone layers={[{src: s.src}]} height={640} />
                <Pill text={s.label} size={small} />
              </div>
            );
          })}
        </div>
      )}
      <Sfx src="audio/tap.wav" at={6} volume={0.18} duration={fps} />
      <Sfx src="audio/tap.wav" at={12} volume={0.18} duration={fps} />
      <Sfx src="audio/tap.wav" at={18} volume={0.18} duration={fps} />
    </AbsoluteFill>
  );
};

import React from 'react';
import {AbsoluteFill, interpolate, useCurrentFrame, useVideoConfig} from 'remotion';
import {Headline} from '../components/Headline';
import {Highlight} from '../components/Highlight';
import {LogoWrite} from '../components/LogoWrite';
import {Phone} from '../components/Phone';
import {Sfx} from '../components/Sfx';
import {PhoneEnter, SplitStage} from '../components/Stage';
import {EASE} from '../theme';
import {REGION, useLayout} from '../layout';
import {SEQ} from '../timing';

/** 8-20 s. MediWrist, then "All Clear" at a glance on the real Vitals screen. */
export const Answer: React.FC = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const {vertical, phone, headline} = useLayout();
  const brandOut = interpolate(frame, [128, 140], [0, 1], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing: EASE.exit});
  return (
    <AbsoluteFill>
      {frame < 142 ? (
        <AbsoluteFill
          style={{
            justifyContent: 'center',
            alignItems: 'center',
            gap: 34,
            opacity: 1 - brandOut,
            scale: interpolate(brandOut, [0, 1], [1, 0.96]),
          }}
        >
          <LogoWrite height={vertical ? 230 : 210} from={18} />
          <Headline text="MediWrist" from={66} to={150} size={vertical ? 120 : 112} align="center" reserveSpace />
        </AbsoluteFill>
      ) : null}
      <Sfx src="audio/whoosh.wav" at={16} volume={0.35} />
      {frame >= 132 ? (
        <SplitStage
          text={
            <>
              <Headline text="See they're okay, at a glance." from={148} to={262} size={headline} align={vertical ? 'center' : 'left'} />
              <Headline
                text="Heart rate. Blood oxygen. Falls."
                from={268}
                to={SEQ.answer + 10}
                size={headline}
                align={vertical ? 'center' : 'left'}
              />
            </>
          }
          phone={
            <PhoneEnter from={132}>
              <Phone layers={[{src: 'promo/screens/vitals-teal-light.png'}]} height={phone}>
                <Highlight region={REGION.vitalsStatus} from={175} to={258} />
                <Highlight region={REGION.vitalsHeart} from={272} to={312} />
                <Highlight region={REGION.vitalsOxygen} from={304} to={344} />
                <Highlight region={REGION.vitalsMotion} from={336} to={SEQ.answer} />
              </Phone>
            </PhoneEnter>
          }
        />
      ) : null}
      <Sfx src="audio/tap.wav" at={134} volume={0.25} duration={fps} />
    </AbsoluteFill>
  );
};

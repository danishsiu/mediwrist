import React from 'react';
import {useCurrentFrame, useVideoConfig} from 'remotion';
import {Headline} from '../components/Headline';
import {Phone} from '../components/Phone';
import {Pill} from '../components/Pill';
import {Sfx} from '../components/Sfx';
import {PhoneEnter, SplitStage, useScreenSequence} from '../components/Stage';
import {COLOURWAYS} from '../theme';
import {useLayout} from '../layout';
import {SEQ} from '../timing';

/**
 * 47-53 s. The one scene where other colours appear: the same Vitals screen
 * rendered by the app in Teal light and dark, then Graphite, Indigo and
 * Rose, and back to Teal. Every frame is a real render in that colourway.
 */
const STEPS = [
  {src: 'promo/screens/vitals-teal-light.png', at: 0, label: `${COLOURWAYS.teal.label}, light`, swatch: COLOURWAYS.teal},
  {src: 'promo/screens/vitals-teal-dark.png', at: 36, label: `${COLOURWAYS.teal.label}, dark`, swatch: COLOURWAYS.teal},
  {src: 'promo/screens/vitals-graphite-light.png', at: 72, label: COLOURWAYS.graphite.label, swatch: COLOURWAYS.graphite},
  {src: 'promo/screens/vitals-indigo-light.png', at: 104, label: COLOURWAYS.indigo.label, swatch: COLOURWAYS.indigo},
  {src: 'promo/screens/vitals-rose-light.png', at: 136, label: COLOURWAYS.rose.label, swatch: COLOURWAYS.rose},
  {src: 'promo/screens/vitals-teal-light.png', at: 168, label: COLOURWAYS.teal.label, swatch: COLOURWAYS.teal},
] as const;

export const Personalise: React.FC = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const {vertical, phone, headline, small} = useLayout();
  const layers = useScreenSequence(STEPS, 12);
  const current = [...STEPS].reverse().find((s) => frame >= s.at - 6) ?? STEPS[0];
  return (
    <>
      <SplitStage
        text={
          <>
            <Headline text="Light or dark. Four colours. Your choice." from={8} to={SEQ.personalise + 10} size={headline} align={vertical ? 'center' : 'left'} />
            <div style={{display: 'flex', justifyContent: vertical ? 'center' : 'flex-start'}}>
              <Pill text={current.label} swatch={current.swatch} size={small + 4} />
            </div>
          </>
        }
        phone={
          <PhoneEnter from={0} rise={false}>
            <Phone layers={layers} height={phone} />
          </PhoneEnter>
        }
      />
      {STEPS.slice(1).map((s) => (
        <Sfx key={s.at} src="audio/tap.wav" at={s.at - 8} volume={0.15} duration={fps} />
      ))}
    </>
  );
};

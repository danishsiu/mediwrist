import React from 'react';
import {useVideoConfig} from 'remotion';
import {Headline} from '../components/Headline';
import {Phone} from '../components/Phone';
import {Sfx} from '../components/Sfx';
import {PhoneEnter, SplitStage, useScreenSequence} from '../components/Stage';
import {useLayout} from '../layout';
import {SEQ} from '../timing';

/**
 * 34-42 s. Nobody answered: the countdown turns to Calling, and Android
 * places the call to the patient's phone from yours (the emulator capture).
 */
export const Call: React.FC = () => {
  const {fps} = useVideoConfig();
  const {vertical, phone, headline} = useLayout();
  const layers = useScreenSequence(
    [
      {src: 'promo/screens/countdown-calling.png', at: 0},
      {src: 'promo/device/in-call.png', at: 90},
    ],
    14,
  );
  return (
    <>
      <SplitStage
        text={
          <>
            <Headline text="No answer? It calls them for you." from={12} to={132} size={headline} align={vertical ? 'center' : 'left'} />
            <Headline text="You don't have to tap a thing." from={138} to={SEQ.call + 10} size={headline} align={vertical ? 'center' : 'left'} />
          </>
        }
        phone={
          <PhoneEnter from={0} rise={false}>
            <Phone layers={layers} height={phone} />
          </PhoneEnter>
        }
      />
      <Sfx src="audio/ringback.wav" at={92} volume={0.1} duration={Math.round(fps * 3.5)} fadeOut={20} />
    </>
  );
};

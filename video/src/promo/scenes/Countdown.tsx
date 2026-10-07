import React from 'react';
import {useVideoConfig} from 'remotion';
import {Headline} from '../components/Headline';
import {Highlight} from '../components/Highlight';
import {Phone} from '../components/Phone';
import {Sfx} from '../components/Sfx';
import {PhoneEnter, SplitStage, useScreenSequence} from '../components/Stage';
import {REGION, useLayout} from '../layout';
import {SEQ} from '../timing';

/** 27-34 s. The real countdown in the app: 15, 10, 5, and one tap to say all is well. */
export const Countdown: React.FC = () => {
  const {fps} = useVideoConfig();
  const {vertical, phone, headline} = useLayout();
  const layers = useScreenSequence(
    [
      {src: 'promo/screens/countdown-15.png', at: 0},
      {src: 'promo/screens/countdown-10.png', at: 75},
      {src: 'promo/screens/countdown-5.png', at: 150},
    ],
    8,
  );
  return (
    <>
      <SplitStage
        text={
          <>
            <Headline text="15 seconds to respond." from={12} to={112} size={headline} align={vertical ? 'center' : 'left'} />
            <Headline text="Fine? One tap: Mark as safe." from={118} to={SEQ.countdown + 10} size={headline} align={vertical ? 'center' : 'left'} />
          </>
        }
        phone={
          <PhoneEnter from={0} rise={false}>
            <Phone layers={layers} height={phone}>
              <Highlight region={REGION.countdownMarkSafe} from={126} to={SEQ.countdown} radius={40} />
            </Phone>
          </PhoneEnter>
        }
      />
      <Sfx src="audio/blip.wav" at={70} volume={0.2} duration={fps} />
      <Sfx src="audio/blip.wav" at={145} volume={0.2} duration={fps} />
    </>
  );
};

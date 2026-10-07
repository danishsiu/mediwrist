import React from 'react';
import {Audio} from '@remotion/media';
import {springTiming, TransitionSeries} from '@remotion/transitions';
import {fade} from '@remotion/transitions/fade';
import {staticFile, useVideoConfig} from 'remotion';
import {Ground} from './components/Ground';
import {Alert} from './scenes/Alert';
import {Answer} from './scenes/Answer';
import {Call} from './scenes/Call';
import {Countdown} from './scenes/Countdown';
import {EndCard} from './scenes/EndCard';
import {Hook} from './scenes/Hook';
import {Personalise} from './scenes/Personalise';
import {Support} from './scenes/Support';
import {MUSIC, musicVolume} from './sound';
import {SEQ, TRANSITION} from './timing';


/**
 * MediWrist promo, 60 s at 30 fps. The same scenes make the landscape and
 * the vertical cut; each scene lays itself out for the frame it's in.
 */
export const Promo: React.FC = () => {
  const {fps, durationInFrames} = useVideoConfig();
  const timing = springTiming({config: {damping: 200}, durationInFrames: TRANSITION});
  return (
    <Ground>
      <TransitionSeries>
        <TransitionSeries.Sequence name="Hook" durationInFrames={SEQ.hook} premountFor={fps}>
          <Hook />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={timing} />
        <TransitionSeries.Sequence name="Answer" durationInFrames={SEQ.answer} premountFor={fps}>
          <Answer />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={timing} />
        <TransitionSeries.Sequence name="Alert" durationInFrames={SEQ.alert} premountFor={fps}>
          <Alert />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={timing} />
        <TransitionSeries.Sequence name="Countdown" durationInFrames={SEQ.countdown} premountFor={fps}>
          <Countdown />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={timing} />
        <TransitionSeries.Sequence name="Call" durationInFrames={SEQ.call} premountFor={fps}>
          <Call />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={timing} />
        <TransitionSeries.Sequence name="Support" durationInFrames={SEQ.support} premountFor={fps}>
          <Support />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={timing} />
        <TransitionSeries.Sequence name="Personalise" durationInFrames={SEQ.personalise} premountFor={fps}>
          <Personalise />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={timing} />
        <TransitionSeries.Sequence name="End" durationInFrames={SEQ.end} premountFor={fps}>
          <EndCard />
        </TransitionSeries.Sequence>
      </TransitionSeries>
      {/* Music under the whole film, dipping for the siren (sound.ts). */}
      <Audio name="Music" src={staticFile(MUSIC.src)} durationInFrames={durationInFrames} volume={(f) => musicVolume(f, durationInFrames)} />
    </Ground>
  );
};

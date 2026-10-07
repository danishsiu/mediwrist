import React from 'react';
import {AbsoluteFill, staticFile, useVideoConfig} from 'remotion';
import {Audio} from '@remotion/media';
import {TransitionSeries, linearTiming} from '@remotion/transitions';
import {fade} from '@remotion/transitions/fade';
import {S1Problem} from './scenes/S1Problem';
import {S2Meet} from './scenes/S2Meet';
import {S3Monitor} from './scenes/S3Monitor';
import {S4Fall, FALL_UI, JOLT, NOTIFY} from './scenes/S4Fall';
import {FilmFinish} from './components/Stage';
import {Captions} from './components/Captions';
import {S5Call, CONNECTED, IN_CALL} from './scenes/S5Call';
import {S6Final} from './scenes/S6Final';
import {SCENE, VO, VO_LEN, XFADE} from './timeline';

// Music comes forward between lines and sits back under the voice.
const musicVolume = (f: number) => {
  let d = Infinity;
  VO.forEach(([, a], i) => {
    const b = a + VO_LEN[i];
    d = Math.min(d, f < a ? a - f : f > b ? f - b : 0);
  });
  return 0.34 + 0.4 * Math.min(1, d / 10);
};

export const MediWristAd: React.FC = () => {
  const {fps} = useVideoConfig();
  const len = (from: number, to: number) => to - from + XFADE;
  return (
    <AbsoluteFill style={{background: '#000'}}>
      <TransitionSeries>
        <TransitionSeries.Sequence name="1 · The problem" durationInFrames={len(SCENE.problem, SCENE.meet)} premountFor={fps}>
          <S1Problem />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={linearTiming({durationInFrames: XFADE})} />
        <TransitionSeries.Sequence name="2 · Meet MediWrist" durationInFrames={len(SCENE.meet, SCENE.monitor)} premountFor={fps}>
          <S2Meet />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={linearTiming({durationInFrames: XFADE})} />
        <TransitionSeries.Sequence name="3 · Real-time monitoring" durationInFrames={len(SCENE.monitor, SCENE.fall)} premountFor={fps}>
          <S3Monitor />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={linearTiming({durationInFrames: XFADE})} />
        <TransitionSeries.Sequence name="4 · Fall detection" durationInFrames={len(SCENE.fall, SCENE.call)} premountFor={fps}>
          <S4Fall />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={linearTiming({durationInFrames: XFADE})} />
        <TransitionSeries.Sequence name="5 · Countdown and call" durationInFrames={len(SCENE.call, SCENE.final)} premountFor={fps}>
          <S5Call />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={linearTiming({durationInFrames: XFADE})} />
        <TransitionSeries.Sequence name="6 · Final shot" durationInFrames={SCENE.end - SCENE.final} premountFor={fps}>
          <S6Final />
        </TransitionSeries.Sequence>
      </TransitionSeries>
      <FilmFinish />
      <Captions />

      <Audio name="Score" src={staticFile('audio/music.wav')} volume={musicVolume} premountFor={fps} />

      <Audio name="VO 1 · every moment matters" src={staticFile(VO[0][0])} from={VO[0][1]} premountFor={fps} />
      <Audio name="VO 2 · Meet MediWrist" src={staticFile(VO[1][0])} from={VO[1][1]} premountFor={fps} />
      <Audio name="VO 3 · heart rate and blood oxygen" src={staticFile(VO[2][0])} from={VO[2][1]} premountFor={fps} />
      <Audio name="VO 4 · beyond monitoring" src={staticFile(VO[3][0])} from={VO[3][1]} premountFor={fps} />
      <Audio name="VO 5 · fall and 30 seconds" src={staticFile(VO[4][0])} from={VO[4][1]} premountFor={fps} />
      <Audio name="VO 6 · when it matters most" src={staticFile(VO[5][0])} from={VO[5][1]} premountFor={fps} />
      <Audio name="VO 7 · MediWrist" src={staticFile(VO[6][0])} from={VO[6][1]} premountFor={fps} />
      <Audio name="VO 8 · Connected care, anytime" src={staticFile(VO[7][0])} from={VO[7][1]} premountFor={fps} />

      <Audio name="Whoosh into the product" src={staticFile('audio/whoosh.wav')} from={SCENE.meet - 14} volume={0.45} premountFor={fps} />
      <Audio name="Reading arrives" src={staticFile('audio/blip.wav')} from={SCENE.monitor + 128} volume={0.3} premountFor={fps} />
      <Audio name="Reading arrives 2" src={staticFile('audio/blip.wav')} from={SCENE.monitor + 196} volume={0.3} premountFor={fps} />
      <Audio name="Tap Trend" src={staticFile('audio/tap.wav')} from={SCENE.monitor + 220} volume={0.5} premountFor={fps} />
      <Audio name="Fall" src={staticFile('audio/thud.wav')} from={SCENE.fall + JOLT} volume={0.7} premountFor={fps} />
      <Audio name="Band alert" src={staticFile('audio/blip.wav')} from={SCENE.fall + JOLT + 3} volume={0.45} premountFor={fps} />
      <Audio name="Caregiver notification" src={staticFile('audio/notify.wav')} from={SCENE.fall + NOTIFY} volume={0.6} premountFor={fps} />
      <Audio name="Fall alarm" src={staticFile('audio/alert.wav')} from={SCENE.fall + FALL_UI} volume={0.45} premountFor={fps} />
      <Audio name="Ring-back" src={staticFile('audio/ringback.wav')} from={SCENE.call + IN_CALL} volume={0.28} premountFor={fps} />
      <Audio name="Call connected" src={staticFile('audio/connect.wav')} from={SCENE.call + CONNECTED} volume={0.5} premountFor={fps} />
    </AbsoluteFill>
  );
};

import React from 'react';
import {Composition, Folder} from 'remotion';
import {MediWristAd} from './MediWristAd';
import {S1Problem} from './scenes/S1Problem';
import {S2Meet} from './scenes/S2Meet';
import {S3Monitor} from './scenes/S3Monitor';
import {S4Fall} from './scenes/S4Fall';
import {S5Call} from './scenes/S5Call';
import {S6Final} from './scenes/S6Final';
import {UICheck} from './dev/UICheck';
import {BandCheck} from './dev/BandCheck';
import {Promo} from './promo/Promo';
import {Hook} from './promo/scenes/Hook';
import {Answer} from './promo/scenes/Answer';
import {Alert} from './promo/scenes/Alert';
import {Countdown} from './promo/scenes/Countdown';
import {Call} from './promo/scenes/Call';
import {Support} from './promo/scenes/Support';
import {Personalise} from './promo/scenes/Personalise';
import {EndCard} from './promo/scenes/EndCard';
import {SEQ, TOTAL} from './promo/timing';

export const RemotionRoot: React.FC = () => {
  return (
    <>
      {/* The 2026-10-07 promo: real app screens, Teal, 60 s. */}
      <Folder name="Promo">
        <Composition id="MediWristPromo" component={Promo} durationInFrames={TOTAL} fps={30} width={1920} height={1080} />
        <Composition id="MediWristPromoVertical" component={Promo} durationInFrames={TOTAL} fps={30} width={1080} height={1920} />
        <Folder name="Promo-scenes">
          <Composition id="Promo-Hook" component={Hook} durationInFrames={SEQ.hook} fps={30} width={1920} height={1080} />
          <Composition id="Promo-Answer" component={Answer} durationInFrames={SEQ.answer} fps={30} width={1920} height={1080} />
          <Composition id="Promo-Alert" component={Alert} durationInFrames={SEQ.alert} fps={30} width={1920} height={1080} />
          <Composition id="Promo-Countdown" component={Countdown} durationInFrames={SEQ.countdown} fps={30} width={1920} height={1080} />
          <Composition id="Promo-Call" component={Call} durationInFrames={SEQ.call} fps={30} width={1920} height={1080} />
          <Composition id="Promo-Support" component={Support} durationInFrames={SEQ.support} fps={30} width={1920} height={1080} />
          <Composition id="Promo-Personalise" component={Personalise} durationInFrames={SEQ.personalise} fps={30} width={1920} height={1080} />
          <Composition id="Promo-End" component={EndCard} durationInFrames={SEQ.end} fps={30} width={1920} height={1080} />
        </Folder>
      </Folder>
      <Composition id="MediWristAd" component={MediWristAd} durationInFrames={1800} fps={30} width={1920} height={1080} />
      <Folder name="Scenes">
        <Composition id="S1-Problem" component={S1Problem} durationInFrames={255} fps={30} width={1920} height={1080} />
        <Composition id="S2-Meet" component={S2Meet} durationInFrames={255} fps={30} width={1920} height={1080} />
        <Composition id="S3-Monitor" component={S3Monitor} durationInFrames={405} fps={30} width={1920} height={1080} />
        <Composition id="S4-Fall" component={S4Fall} durationInFrames={375} fps={30} width={1920} height={1080} />
        <Composition id="S5-Call" component={S5Call} durationInFrames={315} fps={30} width={1920} height={1080} />
        <Composition id="S6-Final" component={S6Final} durationInFrames={270} fps={30} width={1920} height={1080} />
      </Folder>
      <Folder name="Checks">
        <Composition id="BandCheck" component={BandCheck} durationInFrames={60} fps={30} width={1920} height={1080} />
        <Composition id="UICheck" component={UICheck} durationInFrames={1} fps={30} width={1920} height={1080} />
      </Folder>
    </>
  );
};

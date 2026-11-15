import React from 'react';
import {Composition, Folder, Still} from 'remotion';
import {MediWristAd} from './MediWristAd';
import {MediWristAd as MediWristAdLight} from './adlight/AdLight';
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
import {calculateFilmMetadata, Film} from './film/Film';
import {PLANNED} from './film/timeline';
import {S01Worry} from './film/scenes/S01Worry';
import {S02Meet} from './film/scenes/S02Meet';
import {S03AllClear} from './film/scenes/S03AllClear';
import {S04Fall} from './film/scenes/S04Fall';
import {S05Support} from './film/scenes/S05Support';
import {S06Personalise} from './film/scenes/S06Personalise';
import {S07End} from './film/scenes/S07End';
import {ScreenCheck} from './film/dev/ScreenCheck';
import {calculateHowToMetadata, HowTo} from './howto/HowTo';
import {HowToThumbnail} from './howto/Thumbnail';
import {PLANNED as HOWTO_PLANNED} from './howto/timeline';

export const RemotionRoot: React.FC = () => {
  return (
    <>
      {/* "How to use MediWrist" (2026-11-03): an eleven-chapter walkthrough
          for YouTube, the app's real screens (or the owner's recordings),
          its length following the narration. See src/howto/. */}
      <Folder name="HowTo">
        <Composition
          id="MediWristHowTo"
          component={HowTo}
          durationInFrames={HOWTO_PLANNED.total}
          fps={30}
          width={1920}
          height={1080}
          defaultProps={{timeline: null, clips: {}}}
          calculateMetadata={calculateHowToMetadata}
        />
        <Still id="MediWristHowToThumbnail" component={HowToThumbnail} width={1280} height={720} />
      </Folder>
      {/* The MediWrist film (2026-10-07, second cut; revised 2026-11-03):
          illustrated, narrated, app screens rebuilt in code. Its length
          follows the voiceover and ends on the music's phrase. */}
      <Folder name="Film">
        <Composition
          id="MediWristPromo"
          component={Film}
          durationInFrames={PLANNED.total}
          fps={30}
          width={1920}
          height={1080}
          defaultProps={{durations: null}}
          calculateMetadata={calculateFilmMetadata}
        />
        <Composition
          id="MediWristPromoVertical"
          component={Film}
          durationInFrames={PLANNED.total}
          fps={30}
          width={1080}
          height={1920}
          defaultProps={{durations: null}}
          calculateMetadata={calculateFilmMetadata}
        />
        <Folder name="Film-scenes">
          <Composition id="Film-1-Worry" component={S01Worry} durationInFrames={PLANNED.scenes.worry.duration} fps={30} width={1920} height={1080} />
          <Composition id="Film-2-Meet" component={S02Meet} durationInFrames={PLANNED.scenes.meet.duration} fps={30} width={1920} height={1080} />
          <Composition id="Film-3-AllClear" component={S03AllClear} durationInFrames={PLANNED.scenes.allClear.duration} fps={30} width={1920} height={1080} />
          <Composition id="Film-4-Fall" component={S04Fall} durationInFrames={PLANNED.scenes.fall.duration} fps={30} width={1920} height={1080} />
          <Composition id="Film-5-Support" component={S05Support} durationInFrames={PLANNED.scenes.support.duration} fps={30} width={1920} height={1080} />
          <Composition id="Film-6-Personalise" component={S06Personalise} durationInFrames={PLANNED.scenes.personalise.duration} fps={30} width={1920} height={1080} />
          <Composition id="Film-7-End" component={S07End} durationInFrames={PLANNED.scenes.end.duration} fps={30} width={1920} height={1080} />
        </Folder>
        <Folder name="Film-scenes-vertical">
          <Composition id="Film-1-Worry-V" component={S01Worry} durationInFrames={PLANNED.scenes.worry.duration} fps={30} width={1080} height={1920} />
          <Composition id="Film-2-Meet-V" component={S02Meet} durationInFrames={PLANNED.scenes.meet.duration} fps={30} width={1080} height={1920} />
          <Composition id="Film-3-AllClear-V" component={S03AllClear} durationInFrames={PLANNED.scenes.allClear.duration} fps={30} width={1080} height={1920} />
          <Composition id="Film-4-Fall-V" component={S04Fall} durationInFrames={PLANNED.scenes.fall.duration} fps={30} width={1080} height={1920} />
          <Composition id="Film-5-Support-V" component={S05Support} durationInFrames={PLANNED.scenes.support.duration} fps={30} width={1080} height={1920} />
          <Composition id="Film-6-Personalise-V" component={S06Personalise} durationInFrames={PLANNED.scenes.personalise.duration} fps={30} width={1080} height={1920} />
          <Composition id="Film-7-End-V" component={S07End} durationInFrames={PLANNED.scenes.end.duration} fps={30} width={1080} height={1920} />
        </Folder>
        <Folder name="Film-checks">
          <Composition
            id="Film-ScreenCheck"
            component={ScreenCheck}
            durationInFrames={1}
            fps={30}
            width={720}
            height={1600}
            defaultProps={{screen: 'vitals-clear' as const, dark: false}}
          />
        </Folder>
      </Folder>

      {/* The first 2026-10-07 promo: real app screenshots, music only, 60 s.
          Renamed from MediWristPromo / MediWristPromoVertical so the film
          could take those names. */}
      <Folder name="Promo-screens">
        <Composition id="MediWristPromoScreens" component={Promo} durationInFrames={TOTAL} fps={30} width={1920} height={1080} />
        <Composition id="MediWristPromoScreensVertical" component={Promo} durationInFrames={TOTAL} fps={30} width={1080} height={1920} />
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
      {/* The light illustrated ad (the 2026-10-05 "v2" cut, rebuilt from that
          session's own code), updated to the latest app: see src/adlight/. */}
      <Composition id="MediWristAdLight" component={MediWristAdLight} durationInFrames={1800} fps={30} width={1920} height={1080} />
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

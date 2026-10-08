import {ALL_FORMATS, Input, UrlSource} from 'mediabunny';
import React, {useMemo} from 'react';
import {AbsoluteFill, type CalculateMetadataFunction, Series, staticFile, useVideoConfig} from 'remotion';
import {LINES, type LineId, voiceoverFile} from './constants';
import {S00Intro} from './scenes/S00Intro';
import {S01Worry} from './scenes/S01Worry';
import {S02Meet} from './scenes/S02Meet';
import {S03AllClear} from './scenes/S03AllClear';
import {S04Fall} from './scenes/S04Fall';
import {S05Support} from './scenes/S05Support';
import {S06Personalise} from './scenes/S06Personalise';
import {S07End} from './scenes/S07End';
import {Soundtrack} from './Soundtrack';
import {FilmTime} from './components/FilmTime';
import {buildTimeline, type Durations, PLANNED} from './timeline';
import {FILM} from './theme';

// The MediWrist film: seven scenes in a row, each one starting where the last
// one ended, over one soundtrack. Its length follows the voiceover.

export type FilmProps = {
  /** Measured voiceover lengths in seconds; null uses the planned lengths. */
  durations: Durations | null;
};

export const Film: React.FC<FilmProps> = ({durations}) => {
  const {fps} = useVideoConfig();
  const timeline = useMemo(() => (durations ? buildTimeline(durations) : PLANNED), [durations]);
  const sc = timeline.scenes;
  return (
    <AbsoluteFill style={{background: FILM.ground}}>
      <Series>
        <Series.Sequence name="0 The logo" durationInFrames={sc.intro.duration} premountFor={fps}>
          <FilmTime start={sc.intro.from}>
            <S00Intro timing={sc.intro} />
          </FilmTime>
        </Series.Sequence>
        <Series.Sequence name="1 The worry" durationInFrames={sc.worry.duration} premountFor={fps}>
          <FilmTime start={sc.worry.from}>
            <S01Worry timing={sc.worry} />
          </FilmTime>
        </Series.Sequence>
        <Series.Sequence name="2 Meet MediWrist" durationInFrames={sc.meet.duration} premountFor={fps}>
          <FilmTime start={sc.meet.from}>
            <S02Meet timing={sc.meet} />
          </FilmTime>
        </Series.Sequence>
        <Series.Sequence name="3 All clear" durationInFrames={sc.allClear.duration} premountFor={fps}>
          <FilmTime start={sc.allClear.from}>
            <S03AllClear timing={sc.allClear} />
          </FilmTime>
        </Series.Sequence>
        <Series.Sequence name="4 When it matters" durationInFrames={sc.fall.duration} premountFor={fps}>
          <FilmTime start={sc.fall.from}>
            <S04Fall timing={sc.fall} />
          </FilmTime>
        </Series.Sequence>
        <Series.Sequence name="5 More reassurance" durationInFrames={sc.support.duration} premountFor={fps}>
          <FilmTime start={sc.support.from}>
            <S05Support timing={sc.support} />
          </FilmTime>
        </Series.Sequence>
        <Series.Sequence name="6 Make it yours" durationInFrames={sc.personalise.duration} premountFor={fps}>
          <FilmTime start={sc.personalise.from}>
            <S06Personalise timing={sc.personalise} />
          </FilmTime>
        </Series.Sequence>
        <Series.Sequence name="7 End card" durationInFrames={sc.end.duration} premountFor={fps}>
          <FilmTime start={sc.end.from}>
            <S07End timing={sc.end} />
          </FilmTime>
        </Series.Sequence>
      </Series>
      <Soundtrack timeline={timeline} />
    </AbsoluteFill>
  );
};

/** The real length of each recording, or its planned length if the file
 * can't be read. */
const measureVoiceover = async (): Promise<Durations> => {
  const entries = await Promise.all(
    (Object.keys(LINES) as LineId[]).map(async (id) => {
      try {
        const input = new Input({formats: ALL_FORMATS, source: new UrlSource(staticFile(voiceoverFile(id)))});
        const seconds = await input.computeDuration();
        input.dispose();
        return [id, seconds] as const;
      } catch {
        return [id, LINES[id].planned] as const;
      }
    }),
  );
  return Object.fromEntries(entries) as Durations;
};

export const calculateFilmMetadata: CalculateMetadataFunction<FilmProps> = async ({props}) => {
  const durations = await measureVoiceover();
  return {durationInFrames: buildTimeline(durations).total, props: {...props, durations}};
};

import {Audio} from '@remotion/media';
import {ALL_FORMATS, Input, UrlSource} from 'mediabunny';
import React from 'react';
import {AbsoluteFill, type CalculateMetadataFunction, interpolate, Sequence, staticFile, useVideoConfig} from 'remotion';
import '../film/fonts';
import {ChapterView} from './Chapter';
import {clipFile} from './clips';
import {CHAPTERS, plannedSeconds, voiceFile} from './script';
import {LOOK} from './theme';
import {buildTimeline, PACE, PLANNED, type Timeline} from './timeline';

// "How to use MediWrist": a walkthrough of every caregiver feature for
// YouTube, eleven chapters long, each as long as its narration. See
// video/README.md ("How to use MediWrist") for how it's made and rendered.

export type HowToProps = {
  /** Built in calculateMetadata from the recordings' real lengths; null
   * uses the planned lengths. */
  timeline: Timeline | null;
  /** The owner's screen recordings that are present: id to seconds. */
  clips: Record<string, number>;
};

/** The mix (0..1). The finished video is mastered to -14 LUFS afterwards
 * (scripts/howto.mjs), so these set the balance. */
export const HOWTO_MIX = {
  voice: 1,
  /** The owner asked for the music very quiet under the voice: 10 %. */
  music: 0.1,
  /** The app's own fall siren, once, for two seconds, at a comfortable level
   * (about level with the voice). */
  siren: 0.16,
} as const;

const clamp = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'} as const;

const Soundtrack: React.FC<{timeline: Timeline}> = ({timeline}) => {
  const {fps} = useVideoConfig();
  const fall = timeline.chapters.find((c) => c.siren !== null);
  const sirenLength = Math.round(PACE.siren * fps);
  return (
    <>
      <Audio
        name="Music"
        src={staticFile('music.mp3')}
        durationInFrames={timeline.total}
        volume={(f) => HOWTO_MIX.music * interpolate(f, [0, 1 * fps, timeline.total - 3 * fps, timeline.total], [0, 1, 1, 0], clamp)}
      />
      {timeline.chapters.map((chapter) => (
        <Audio
          key={chapter.index}
          name={`Voice ${chapter.index + 1}`}
          from={chapter.from + chapter.voice}
          src={staticFile(voiceFile(chapter.index))}
          volume={HOWTO_MIX.voice}
          premountFor={fps}
        />
      ))}
      {fall && fall.siren !== null ? (
        <Audio
          name="Fall siren"
          from={fall.from + fall.siren}
          durationInFrames={sirenLength}
          src={staticFile('howto/sfx/fall_alarm.wav')}
          volume={(f) => HOWTO_MIX.siren * interpolate(f, [0, 2, sirenLength - 9, sirenLength], [0, 1, 1, 0], clamp)}
          premountFor={fps}
        />
      ) : null}
    </>
  );
};

export const HowTo: React.FC<HowToProps> = ({timeline, clips}) => {
  const {fps} = useVideoConfig();
  const t = timeline ?? PLANNED;
  return (
    <AbsoluteFill style={{background: LOOK.light.ground}}>
      {t.chapters.map((chapter) => (
        <Sequence key={chapter.index} name={`${chapter.index + 1} ${chapter.title}`} from={chapter.from} durationInFrames={chapter.duration} premountFor={fps}>
          <ChapterView chapter={chapter} timeline={t} clips={clips} />
        </Sequence>
      ))}
      <Soundtrack timeline={t} />
    </AbsoluteFill>
  );
};

/** A file's length in seconds, or null if it isn't there or can't be read. */
const mediaSeconds = async (path: string): Promise<number | null> => {
  try {
    const input = new Input({formats: ALL_FORMATS, source: new UrlSource(staticFile(path))});
    const seconds = await input.computeDuration();
    input.dispose();
    return seconds;
  } catch {
    return null;
  }
};

export const calculateHowToMetadata: CalculateMetadataFunction<HowToProps> = async ({props}) => {
  const voice = await Promise.all(CHAPTERS.map(async (chapter, i) => (await mediaSeconds(voiceFile(i))) ?? plannedSeconds(chapter)));
  const ids = [...new Set(CHAPTERS.flatMap((chapter) => chapter.shots.map((shot) => shot.clip)).filter((id): id is string => Boolean(id)))];
  const found = await Promise.all(ids.map(async (id) => [id, await mediaSeconds(clipFile(id))] as const));
  const clips: Record<string, number> = {};
  for (const [id, seconds] of found) if (seconds !== null) clips[id] = seconds;
  const timeline = buildTimeline(voice);
  return {durationInFrames: timeline.total, props: {...props, timeline, clips}};
};

import {Audio} from '@remotion/media';
import React from 'react';
import {interpolate, staticFile, useVideoConfig} from 'remotion';
import {MIX, SCORE, VOICEOVER_RECORDED, voiceoverFile} from './constants';
import {BUZZ} from './illustration/Rings';
import {type Timeline} from './timeline';

// The film's sound:
// - the score (scripts/make-score.mjs), three stems placed on the edit's
//   cues: the opening up to the fall's hard cut (which cuts it), the fall up
//   to "Mark as safe", then the resolution to the end. It dips under the
//   voice once there is one;
// - the voiceover, one file per sentence;
// - the phone's alert, the app's own siren, once, as the phone alarms (the
//   score's heartbeat carries the countdown after it, so it never drones on
//   behind the scenes that follow);
// - the phone buzzing on the desk in the cutaway, on the same bursts as its
//   shake;
// - a soft key press when "Mark as safe" is pressed.
// Every level is in constants.ts (MIX). The finished film is mastered to
// -14 LUFS afterwards (scripts/master-film.mjs).

const clamp = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'} as const;

/** 0..1: how much a window of frames is in force at `f`, with soft edges. */
const within = (f: number, from: number, duration: number, ramp: number) =>
  interpolate(f, [from - ramp, from, from + duration, from + duration + ramp], [0, 1, 1, 0], clamp);

export const Soundtrack: React.FC<{timeline: Timeline}> = ({timeline}) => {
  const {fps} = useVideoConfig();
  const ramp = Math.round(MIX.duck * fps);
  const s = (seconds: number) => Math.round(seconds * fps);

  // The score's level at a frame of the film: steady with no voice; under a
  // recorded voice it dips.
  const scoreVolume = (f: number) => {
    if (!VOICEOVER_RECORDED) return MIX.scoreNoVoice;
    const voice = Math.max(0, ...timeline.voice.map((line) => within(f, line.from, line.duration, ramp)));
    return MIX.scoreBed + (MIX.scoreUnderVoice - MIX.scoreBed) * voice;
  };

  const stems = [
    {from: 0, duration: timeline.fallCut},
    {from: timeline.fallCut, duration: timeline.cleared - timeline.fallCut},
    {from: timeline.cleared, duration: timeline.total - timeline.cleared},
  ];

  // The alert: once, from the moment the phone alarms.
  const siren = timeline.siren.from;
  const sirenLength = s(MIX.sirenLength);
  const sirenFade = s(MIX.sirenFadeOut);

  // The buzz: on each of the shake's bursts that falls in the cutaway, where
  // the phone is seen buzzing on the desk.
  const cut = timeline.cutaway;
  const buzzes: {from: number; duration: number}[] = [];
  for (let at = siren; at < cut.from + cut.duration; at += s(BUZZ.period)) {
    const start = Math.max(at, cut.from);
    const stop = Math.min(at + s(BUZZ.on), cut.from + cut.duration);
    if (stop - start >= 3) buzzes.push({from: start, duration: stop - start});
  }

  return (
    <>
      {stems.map((stem, i) => (
        <Audio
          key={SCORE.stems[i]}
          name={`Score ${i + 1}`}
          from={stem.from}
          durationInFrames={stem.duration}
          src={staticFile(SCORE.stems[i])}
          volume={(f) => scoreVolume(stem.from + f)}
          premountFor={fps}
        />
      ))}
      {timeline.voice.map((line) => (
        <Audio key={line.id} name={`Voice ${line.id}`} from={line.from} src={staticFile(voiceoverFile(line.id))} volume={MIX.voice} premountFor={fps} />
      ))}
      <Audio
        name="Phone alert"
        from={siren}
        durationInFrames={sirenLength + sirenFade}
        src={staticFile('sfx/fall_alarm.wav')}
        volume={(f) => MIX.siren * interpolate(f, [0, 2, sirenLength, sirenLength + sirenFade], [0, 1, 1, 0], clamp)}
        premountFor={fps}
      />
      {buzzes.map((buzz) => (
        <Audio
          key={buzz.from}
          name="Phone buzz"
          from={buzz.from}
          durationInFrames={buzz.duration}
          src={staticFile('sfx/phone_buzz.wav')}
          volume={(f) => MIX.buzz * interpolate(f, [buzz.duration - 2, buzz.duration], [1, 0], clamp)}
          premountFor={fps}
        />
      ))}
      {/* The click lands as the key's face meets its lip, two frames into the press. */}
      <Audio name="Key press" from={timeline.keyPress + 2} src={staticFile('sfx/key_press.wav')} volume={MIX.keyPress} premountFor={fps} />
    </>
  );
};

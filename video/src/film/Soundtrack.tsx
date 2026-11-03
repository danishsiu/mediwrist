import {Audio} from '@remotion/media';
import React from 'react';
import {interpolate, staticFile, useVideoConfig} from 'remotion';
import {MIX, MUSIC, VOICEOVER_RECORDED, voiceoverFile} from './constants';
import {type Timeline} from './timeline';

// The film's sound: the music bed, ducked under each line and only slightly
// under the siren; the voiceover, one file per sentence; the app's own fall
// siren from the moment the phone alarms until the call goes out, sitting
// just above the music; and a soft key press when "Mark as safe" is pressed.
// Every level is in constants.ts (MIX). The finished film is mastered to
// -14 LUFS afterwards (scripts/master-film.mjs).

const clamp = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'} as const;

/** 0..1: how much a window of frames is in force at `f`, with soft edges. */
const within = (f: number, from: number, duration: number, ramp: number) =>
  interpolate(f, [from - ramp, from, from + duration, from + duration + ramp], [0, 1, 1, 0], clamp);

export const Soundtrack: React.FC<{timeline: Timeline}> = ({timeline}) => {
  const {fps} = useVideoConfig();
  const ramp = Math.round(MIX.duck * fps);
  const total = timeline.total;
  const siren = timeline.siren;
  const sirenFade = Math.round(MIX.sirenFadeOut * fps);

  const musicVolume = (f: number) => {
    const fadeIn = interpolate(f, [0, MIX.musicFadeIn * fps], [0, 1], clamp);
    const fadeOut = interpolate(f, [total - MIX.musicFadeOut * fps, total], [1, 0], clamp);
    const voice = Math.max(0, ...timeline.voice.map((line) => within(f, line.from, line.duration, ramp)));
    // A slight dip while the siren sounds, so it sits just above the music.
    const underSiren = within(f, siren.from, siren.duration, ramp);
    // With no recorded voice yet there's nothing to dip under, so the bed holds.
    const level = VOICEOVER_RECORDED ? MIX.musicBed + (MIX.musicUnderVoice - MIX.musicBed) * voice : MIX.musicNoVoice;
    return (level + (MIX.musicUnderSiren - level) * underSiren) * fadeIn * fadeOut;
  };

  return (
    <>
      <Audio name="Music" src={staticFile(MUSIC.src)} trimBefore={Math.round(MUSIC.startAt * fps)} volume={musicVolume} />
      {timeline.voice.map((line) => (
        <Audio key={line.id} name={`Voice ${line.id}`} from={line.from} src={staticFile(voiceoverFile(line.id))} volume={MIX.voice} premountFor={fps} />
      ))}
      {/* From the alarm until the call goes out, then it fades. */}
      <Audio
        name="Fall siren"
        from={siren.from}
        durationInFrames={siren.duration + sirenFade}
        src={staticFile('sfx/fall_alarm.wav')}
        volume={(f) => MIX.siren * interpolate(f, [0, 3, siren.duration, siren.duration + sirenFade], [0, 1, 1, 0], clamp)}
        premountFor={fps}
      />
      {/* The click lands as the key's face meets its lip, two frames into the press. */}
      <Audio name="Key press" from={timeline.keyPress + 2} src={staticFile('sfx/key_press.wav')} volume={MIX.keyPress} premountFor={fps} />
    </>
  );
};

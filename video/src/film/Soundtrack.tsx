import {Audio} from '@remotion/media';
import React from 'react';
import {interpolate, staticFile, useVideoConfig} from 'remotion';
import {MIX, MUSIC, VOICEOVER_RECORDED, voiceoverFile} from './constants';
import {type Timeline} from './timeline';

// The film's sound: the music bed, ducked under each line and further under
// the siren; the voiceover, one file per line; the app's own fall siren for a
// few seconds with no narration over it; and a soft key press when "Mark as
// safe" is pressed. Every level is in constants.ts (MIX).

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
    // The music starts back while the siren fades, so there's no hole after it.
    const underSiren = within(f, siren.from, siren.duration - sirenFade, ramp);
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
      <Audio
        name="Fall siren"
        from={siren.from}
        durationInFrames={siren.duration}
        src={staticFile('sfx/fall_alarm.wav')}
        volume={(f) => MIX.siren * interpolate(f, [0, 3, siren.duration - sirenFade, siren.duration], [0, 1, 1, 0], clamp)}
        premountFor={fps}
      />
      {/* The click lands as the key's face meets its lip, two frames into the press. */}
      <Audio name="Key press" from={timeline.keyPress + 2} src={staticFile('sfx/key_press.wav')} volume={MIX.keyPress} premountFor={fps} />
    </>
  );
};

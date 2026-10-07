import React from 'react';
import {Audio} from '@remotion/media';
import {interpolate, staticFile, useVideoConfig} from 'remotion';

/**
 * A short sound at frame [at] of its scene. The UI sounds in public/audio
 * were synthesised by scripts/make-audio.mjs for this project, and the fall
 * siren is the app's own (android/.../raw/fall_alarm.ogg), so every sound
 * here is free to use. [fadeOut] frames of fade at the end of [duration].
 */
export const Sfx: React.FC<{src: string; at: number; volume: number; duration?: number; fadeOut?: number}> = ({
  src,
  at,
  volume,
  duration,
  fadeOut = 0,
}) => {
  const {fps} = useVideoConfig();
  const length = duration ?? fps * 2;
  return (
    <Audio
      src={staticFile(src)}
      from={at}
      durationInFrames={length}
      volume={(f) =>
        fadeOut > 0
          ? volume *
            interpolate(f, [0, 4, length - fadeOut, length], [0, 1, 1, 0], {
              extrapolateLeft: 'clamp',
              extrapolateRight: 'clamp',
            })
          : volume
      }
    />
  );
};

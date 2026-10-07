import {interpolate} from 'remotion';
import {START} from './timing';

/** The fall siren in the alert scene, in film frames (Alert.tsx plays it). */
export const SIREN = {at: START.alert + 20, length: 54};

/**
 * "Heartwarming" by Kevin MacLeod (incompetech.com), licensed under
 * Creative Commons: By Attribution 4.0 (creativecommons.org/licenses/by/4.0/).
 * The licence asks for this credit wherever the video is shared: the end
 * card no longer shows it (the owner's choice, 2026-10-07), so it belongs in
 * the description of every post. The track's own ending falls at
 * about the minute, so it finishes with the film. The film has no
 * narration (the owner's choice, 2026-10-07): music only.
 */
export const MUSIC = {
  src: 'promo/audio/heartwarming.mp3',
  credit: 'Music: "Heartwarming" by Kevin MacLeod (incompetech.com), CC BY 4.0',
};

const BED = 0.6;
const UNDER_SIREN = 0.12; // the siren has the moment to itself
const RAMP = 9; // frames to dip and to come back

/** The music's level at a frame of the film: steady, down under the siren,
 * in at the start and out at the very end. */
export const musicVolume = (f: number, total: number): number => {
  const siren = interpolate(f, [SIREN.at - RAMP, SIREN.at, SIREN.at + SIREN.length, SIREN.at + SIREN.length + RAMP * 2], [0, 1, 1, 0], {
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
  });
  const fadeIn = interpolate(f, [0, 20], [0, 1], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'});
  const fadeOut = interpolate(f, [total - 45, total], [1, 0], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'});
  return (BED - (BED - UNDER_SIREN) * siren) * fadeIn * fadeOut;
};

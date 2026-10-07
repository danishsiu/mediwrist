import {useVideoConfig} from 'remotion';

/** Landscape (1920x1080) or vertical (1080x1920): the same scenes, laid out
 * for each. */
export const useLayout = () => {
  const {width, height} = useVideoConfig();
  const vertical = height > width;
  return {
    width,
    height,
    vertical,
    /** Phone screen height. */
    phone: vertical ? 1180 : 860,
    headline: vertical ? 92 : 86,
    body: vertical ? 50 : 46,
    small: vertical ? 34 : 30,
  };
};

/** Aspect (width / height) of the screens: Flutter renders at 360x800, the
 * emulator captures at 1080x2424. */
export const SCREEN_ASPECT = 1080 / 2400;
export const DEVICE_ASPECT = 1080 / 2424;

/** Regions of the real screens, as fractions of the screen [x1, y1, x2, y2],
 * measured from the renders in public/promo (not guessed). */
export const REGION = {
  vitalsStatus: [0.044, 0.095, 0.95, 0.438],
  vitalsHeart: [0.044, 0.463, 0.478, 0.735],
  vitalsOxygen: [0.517, 0.463, 0.95, 0.735],
  vitalsMotion: [0.044, 0.76, 0.95, 0.85],
  countdownMarkSafe: [0.128, 0.706, 0.872, 0.774],
  notification: [0.039, 0.072, 0.961, 0.188],
} as const;

export type Region = readonly [number, number, number, number];

import {Easing, interpolate, staticFile} from 'remotion';
import {loadFont} from '@remotion/fonts';
import {palette, type SystemUI} from '../film/theme';

// The app's own bundled faces (assets/fonts), loaded from public/fonts:
// Rubik for what is moulded (titles, legends, figures), Public Sans for
// what is written.
for (const [file, weight] of [
  ['Regular', '400'],
  ['Medium', '500'],
  ['SemiBold', '600'],
  ['Bold', '700'],
] as const) {
  loadFont({family: 'Rubik', url: staticFile(`fonts/Rubik-${file}.ttf`), weight});
  loadFont({family: 'PublicSans', url: staticFile(`fonts/PublicSans-${file}.ttf`), weight});
}
export const display = 'Rubik';
export const text = 'PublicSans';

// Base Station, Graphite colourway, light (lib/theme/palette.dart).
export const P = {
  body: '#EBEBE8',
  window: '#DBDCDB',
  shade: '#BDBFBE',
  glint: '#F8F8F7',
  face: '#FBFBFA',
  lip: '#C1C2C0',
  groove: '#CDCECD',
  hairline: '#C9CAC9',
  edge: '#747776',
  ink: '#1A1C1D',
  inkSoft: '#45484A',
  inkFaint: '#585B5D',
  key: '#2A2D2F',
  keyLip: '#101213',
  onKey: '#FFFFFF',
  accent: '#455468',
  accentWash: '#CFD5DC',
  onAccentWash: '#26303C',
  safe: '#238551',
  safeInk: '#17643A',
  safeWash: '#D9EFE1',
  safeLip: '#8CC4A2',
  warn: '#E3A02F',
  warnInk: '#85500F',
  danger: '#C42B22',
  dangerInk: '#A0221B',
  dangerWash: '#F9E1DE',
  dangerKey: '#C42B22',
  dangerLip: '#7E170F',
};

// The app screens: the latest Base Station in its main colourway, Teal, by
// night (../film/app is the port of lib/theme and lib/caregiver). The rooms,
// people and studio around them stay in the light look above.
export const APP = palette('teal', true);

// The phone's own screens in dark mode: the fall notification and the call.
export const SYSTEM_DARK: SystemUI = {
  wallpaper: '#0A1B20',
  text: '#E3EDEF',
  textSoft: '#A9C9D0',
  card: '#243438',
  cardInk: '#E3EDEF',
  cardSoft: '#A9C9D0',
  accent: '#08778B',
  action: APP.accent,
  avatar: '#1D4750',
  endCall: '#C42B22',
};

// The skin tones and wristband used by the illustrations.
export const C = {
  skin: '#E6B896',
  skinShade: '#CF9C7A',
  band: '#2E3236',
};

export const FPS = 30;

// Mw.settle: things arrive fast and settle, never bounce.
export const easeOut = Easing.bezier(0.16, 1, 0.3, 1);
export const easeInOut = Easing.bezier(0.65, 0, 0.35, 1);
export const easeIn = Easing.bezier(0.55, 0, 0.9, 0.4);

// Clamped interpolate: every keyframe in this video holds its end values.
export const k = (frame: number, input: number[], output: number[], easing = easeOut) =>
  interpolate(frame, input, output, {extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing});

// The window recess (MwWellShape.window): a shaded top edge, a catch-light below.
export const recess = `inset 0 2.5px 1.5px -0.5px ${P.shade}, inset 0 -1px 0 ${P.glint}`;
// A raised key's lip (MwKeyShape): its moulded underside showing 2dp.
export const lipShadow = (lip: string) => `0 2px 0 ${lip}`;

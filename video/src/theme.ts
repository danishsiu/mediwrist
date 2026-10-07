import {Easing, interpolate, staticFile} from 'remotion';
import {loadFont} from '@remotion/fonts';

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

// Base Station palettes (lib/theme/palette.dart): four colourways, light and dark.
const NEUTRAL = {
  light: {window: '#DBDCDB', shade: '#BDBFBE', glint: '#F8F8F7', face: '#FBFBFA', lip: '#C1C2C0', groove: '#CDCECD', hairline: '#C9CAC9', edge: '#747776', ink: '#1A1C1D', inkSoft: '#45484A', inkFaint: '#585B5D'},
  dark: {window: '#080909', shade: '#000000', glint: '#292A2A', face: '#2A2B2B', lip: '#0B0B0B', groove: '#2D2E2E', hairline: '#303131', edge: '#7A7C7D', ink: '#EAEBEB', inkSoft: '#B7B9BA', inkFaint: '#989B9C'},
};
const WAY = {
  light: {
    graphite: {body: '#EBEBE8', key: '#2A2D2F', keyLip: '#101213', onKey: '#FFFFFF', accent: '#455468', accentWash: '#CFD5DC', onAccentWash: '#26303C'},
    indigo: {body: '#E9EAF3', key: '#2F314E', keyLip: '#17182A', onKey: '#FFFFFF', accent: '#3A3D72', accentWash: '#DDDEF0', onAccentWash: '#2B2D58'},
    teal: {body: '#E3EDEF', key: '#2E5A63', keyLip: '#163035', onKey: '#FFFFFF', accent: '#2B616D', accentWash: '#D3E6EA', onAccentWash: '#1D4750'},
    rose: {body: '#F1E8EC', key: '#7C3050', keyLip: '#4A172D', onKey: '#FFFFFF', accent: '#873457', accentWash: '#F1DBE4', onAccentWash: '#5F213C'},
  },
  dark: {
    graphite: {body: '#171818', key: '#DDDFDF', keyLip: '#8A8D8E', onKey: '#151617', accent: '#AEBDCC', accentWash: '#2B323A', onAccentWash: '#D8E0E8'},
    indigo: {body: '#15162A', key: '#C9CBEB', keyLip: '#7A7DA3', onKey: '#1C1E38', accent: '#B5B8E6', accentWash: '#2A2C4B', onAccentWash: '#E1E2F5'},
    teal: {body: '#0F1C1F', key: '#BEDCE2', keyLip: '#6B9199', onKey: '#12292E', accent: '#8FC7D2', accentWash: '#1A3940', onAccentWash: '#D3ECF0'},
    rose: {body: '#1F1418', key: '#EDC6D6', keyLip: '#9B627B', onKey: '#3C1024', accent: '#EBA3C1', accentWash: '#4A2234', onAccentWash: '#F8DCE7'},
  },
};
const STATUS = {
  light: {safe: '#238551', safeInk: '#17643A', safeWash: '#D9EFE1', safeLip: '#8CC4A2', warn: '#E3A02F', warnInk: '#85500F', danger: '#C42B22', dangerInk: '#A0221B', dangerWash: '#F9E1DE', dangerKey: '#C42B22', dangerLip: '#7E170F'},
  dark: {safe: '#5AC486', safeInk: '#8FDCAE', safeWash: '#13291C', safeLip: '#07130C', warn: '#EFB24B', warnInk: '#F0CC83', danger: '#EF675D', dangerInk: '#FBB2AB', dangerWash: '#3B1917', dangerKey: '#C73A30', dangerLip: '#6A1812'},
};
export type WayId = 'graphite' | 'indigo' | 'teal' | 'rose';
export const palette = (id: WayId = 'graphite', dark = false) => {
  const m = dark ? 'dark' : 'light';
  return {id, dark, ...NEUTRAL[m], ...WAY[m][id], ...STATUS[m]};
};
export type Pal = ReturnType<typeof palette>;
export const WAYS: {id: WayId; label: string}[] = [
  {id: 'graphite', label: 'Graphite'},
  {id: 'indigo', label: 'Indigo'},
  {id: 'teal', label: 'Teal'},
  {id: 'rose', label: 'Rose'},
];
// The film's own look: the app's dark Graphite.
export const P = palette('graphite', true);
export const PL = palette('graphite', false);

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
export const recess = (p: Pal) => `inset 0 2.5px 1.5px -0.5px ${p.shade}, inset 0 -1px 0 ${p.glint}`;
// A raised key's lip (MwKeyShape): its moulded underside showing 2dp.
export const lipShadow = (lip: string) => `0 2px 0 ${lip}`;

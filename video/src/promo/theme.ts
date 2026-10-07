import {Easing, staticFile} from 'remotion';
import {loadFont} from '@remotion/fonts';

// The app's own faces, the same files as ../assets/fonts (copied into
// public/fonts): Rubik for what is moulded (titles, figures), Public Sans
// for what is written.
for (const [file, weight] of [
  ['Regular', '400'],
  ['Medium', '500'],
  ['SemiBold', '600'],
  ['Bold', '700'],
] as const) {
  loadFont({family: 'Rubik', url: staticFile(`fonts/Rubik-${file}.ttf`), weight});
  loadFont({family: 'PublicSans', url: staticFile(`fonts/PublicSans-${file}.ttf`), weight});
}

export const FONT = {display: 'Rubik', text: 'PublicSans'} as const;

/**
 * The video's own colours. The ground is the logo's (AppPalettes.logoGround,
 * #014052); the type and lines take the Teal colourway's night tones from
 * lib/theme/palette.dart, so the film reads as the app's Teal. Status colours
 * are the app's light-mode ones: green in range, amber out of range, red a fall.
 */
export const COLOR = {
  ground: '#014052',
  // A well pressed into the ground, and the light falling across it.
  well: '#012F3C',
  wellShade: '#00202A',
  wellGlint: '#0E5466',
  ink: '#F1F7F8',
  inkSoft: '#D3ECF0', // teal dark onAccentWash
  accent: '#8FC7D2', // teal dark accent
  logoGlow: '#03D9FE', // the logo band's lit edge
  bezel: '#05161C',
  bezelEdge: '#1B4E5C',
  safe: '#238551',
  warn: '#E3A02F',
  danger: '#C42B22',
} as const;

/** The four colourways, in picker order, with their light key and body
 * colours (palette.dart `_light[...]`). Only the personalisation scene uses them. */
export const COLOURWAYS = {
  teal: {label: 'Teal', key: '#2E5A63', body: '#E3EDEF'},
  graphite: {label: 'Graphite', key: '#2A2D2F', body: '#EBEBE8'},
  indigo: {label: 'Indigo', key: '#2F314E', body: '#E9EAF3'},
  rose: {label: 'Rose', key: '#7C3050', body: '#F1E8EC'},
} as const;

export const EASE = {
  /** Heavy start, long soft landing: the app's own settle curve. */
  settle: Easing.bezier(0.32, 0.72, 0, 1),
  out: Easing.bezier(0.16, 1, 0.3, 1),
  exit: Easing.bezier(0.7, 0, 0.84, 0),
  move: Easing.bezier(0.65, 0, 0.35, 1),
} as const;

export const SPRING = {
  settle: {damping: 200},
  lift: {damping: 22, stiffness: 120, mass: 0.9},
} as const;

import {loadFont} from '@remotion/fonts';
import {staticFile} from 'remotion';
import {FONT} from './theme';

// The app's own bundled faces (public/fonts holds byte-identical copies of
// ../assets/fonts). Nothing is fetched from the network.
const weights = [
  ['Regular', '400'],
  ['Medium', '500'],
  ['SemiBold', '600'],
  ['Bold', '700'],
] as const;

export const fontsReady = Promise.all(
  weights.flatMap(([file, weight]) => [
    loadFont({family: FONT.display, url: staticFile(`fonts/Rubik-${file}.ttf`), weight}),
    loadFont({family: FONT.text, url: staticFile(`fonts/PublicSans-${file}.ttf`), weight}),
  ]),
);

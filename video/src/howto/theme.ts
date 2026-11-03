import {BRAND, FONT, palette, PHONE_BODY} from '../film/theme';

// The how-to's look: the app's Teal colourway in light (dark only for
// "Making it yours"), Rubik for titles and figures, Public Sans for text,
// flat moulded surfaces with no shadows, cards or glass (DESIGN.md).

export {FONT};

const light = palette('teal');
const dark = palette('teal', true);

export type Look = {
  ground: string;
  ink: string;
  inkSoft: string;
  accent: string;
  groove: string;
  hairline: string;
};

export const LOOK: Record<'light' | 'dark', Look> = {
  light: {ground: light.body, ink: light.ink, inkSoft: light.inkSoft, accent: light.accent, groove: light.groove, hairline: light.hairline},
  dark: {ground: dark.body, ink: dark.ink, inkSoft: dark.inkSoft, accent: dark.accent, groove: dark.groove, hairline: dark.hairline},
};

/** The soft Teal of a tap and of "look here": the logo's own band colour. */
export const TAP = BRAND.band;

export const PHONE = PHONE_BODY;

/** The 1920x1080 frame. */
export const LAYOUT = {
  /** The text column: chapter title and step labels. */
  column: {left: 120, width: 760, headerTop: 150, stepsTop: 480},
  /** The phone's stage: the right of the frame; the phone keeps to it even
   * when the camera moves in. */
  stage: {left: 940, right: 1920, centerX: 1430},
  /** The phone at rest: its screen 440 wide (360 logical pixels), its body
   * 13 px round it, filling the frame's height but for 38 px. */
  screen: {width: 440, logicalWidth: 360, logicalHeight: 800, bezel: 13, radius: 42},
  /** The camera never moves in further than this (the phone then just fits
   * the stage's width). */
  maxScale: 2,
} as const;

export const SCREEN_HEIGHT = (LAYOUT.screen.width * LAYOUT.screen.logicalHeight) / LAYOUT.screen.logicalWidth;
/** Pixels per logical pixel on the phone at rest. */
export const K = LAYOUT.screen.width / LAYOUT.screen.logicalWidth;
export const PHONE_SIZE = {
  width: LAYOUT.screen.width + LAYOUT.screen.bezel * 2,
  height: SCREEN_HEIGHT + LAYOUT.screen.bezel * 2,
};

export const TYPE = {
  overline: 38,
  title: 96,
  introTitle: 104,
  step: 50,
  cardOverline: 44,
  cardTitle: 140,
} as const;

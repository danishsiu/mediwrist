import {Easing} from 'remotion';

// Colours, type and motion for the MediWrist film. App colours are a port of
// ../lib/theme/palette.dart (the source of truth); brand colours are sampled
// from the logo artwork. Nothing else in the film picks a colour or an easing.

type Hex = `#${string}`;

const channels = (hex: Hex) => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16));

/** Flutter's Color.lerp, per channel, rounded to the nearest 8-bit value. */
export const mix = (a: Hex, b: Hex, t: number): Hex => {
  const ca = channels(a);
  const cb = channels(b);
  return `#${ca.map((v, i) => Math.round(v + (cb[i] - v) * t).toString(16).padStart(2, '0')).join('')}` as Hex;
};

/** A colour at an opacity, for the few places the app paints with alpha. */
export const alpha = (hex: Hex, a: number) => {
  const [r, g, b] = channels(hex);
  return `rgba(${r}, ${g}, ${b}, ${a})`;
};

export type ColourwayId = 'teal' | 'graphite' | 'indigo' | 'rose';

export type AppPalette = {
  id: ColourwayId;
  label: string;
  isDark: boolean;
  body: Hex;
  window: Hex;
  shade: Hex;
  glint: Hex;
  face: Hex;
  lip: Hex;
  groove: Hex;
  hairline: Hex;
  edge: Hex;
  ink: Hex;
  inkSoft: Hex;
  inkFaint: Hex;
  key: Hex;
  keyLip: Hex;
  onKey: Hex;
  accent: Hex;
  accentWash: Hex;
  onAccentWash: Hex;
  safe: Hex;
  safeInk: Hex;
  safeWash: Hex;
  safeLip: Hex;
  warn: Hex;
  warnInk: Hex;
  warnWash: Hex;
  danger: Hex;
  dangerInk: Hex;
  dangerWash: Hex;
  dangerKey: Hex;
  dangerLip: Hex;
};

const neutralLight = {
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
} as const;

const neutralDark = {
  window: '#080909',
  shade: '#000000',
  glint: '#292A2A',
  face: '#2A2B2B',
  lip: '#0B0B0B',
  groove: '#2D2E2E',
  hairline: '#303131',
  edge: '#7A7C7D',
  ink: '#EAEBEB',
  inkSoft: '#B7B9BA',
  inkFaint: '#989B9C',
} as const;

type Colourway = {body: Hex; key: Hex; keyLip: Hex; onKey: Hex; accent: Hex; accentWash: Hex; onAccentWash: Hex};

const colourwaysLight: Record<ColourwayId, Colourway> = {
  graphite: {body: '#EBEBE8', key: '#2A2D2F', keyLip: '#101213', onKey: '#FFFFFF', accent: '#455468', accentWash: '#CFD5DC', onAccentWash: '#26303C'},
  indigo: {body: '#E9EAF3', key: '#2F314E', keyLip: '#17182A', onKey: '#FFFFFF', accent: '#3A3D72', accentWash: '#DDDEF0', onAccentWash: '#2B2D58'},
  teal: {body: '#E3EDEF', key: '#2E5A63', keyLip: '#163035', onKey: '#FFFFFF', accent: '#2B616D', accentWash: '#D3E6EA', onAccentWash: '#1D4750'},
  rose: {body: '#F1E8EC', key: '#7C3050', keyLip: '#4A172D', onKey: '#FFFFFF', accent: '#873457', accentWash: '#F1DBE4', onAccentWash: '#5F213C'},
};

const colourwaysDark: Record<ColourwayId, Colourway> = {
  graphite: {body: '#171818', key: '#DDDFDF', keyLip: '#8A8D8E', onKey: '#151617', accent: '#AEBDCC', accentWash: '#2B323A', onAccentWash: '#D8E0E8'},
  indigo: {body: '#15162A', key: '#C9CBEB', keyLip: '#7A7DA3', onKey: '#1C1E38', accent: '#B5B8E6', accentWash: '#2A2C4B', onAccentWash: '#E1E2F5'},
  teal: {body: '#0F1C1F', key: '#BEDCE2', keyLip: '#6B9199', onKey: '#12292E', accent: '#8FC7D2', accentWash: '#1A3940', onAccentWash: '#D3ECF0'},
  rose: {body: '#1F1418', key: '#EDC6D6', keyLip: '#9B627B', onKey: '#3C1024', accent: '#EBA3C1', accentWash: '#4A2234', onAccentWash: '#F8DCE7'},
};

const statusLight = {
  safe: '#238551', safeInk: '#17643A', safeWash: '#D9EFE1', safeLip: '#8CC4A2',
  warn: '#E3A02F', warnInk: '#85500F', warnWash: '#F8ECD3',
  danger: '#C42B22', dangerInk: '#A0221B', dangerWash: '#F9E1DE', dangerKey: '#C42B22', dangerLip: '#7E170F',
} as const;

const statusDark = {
  safe: '#5AC486', safeInk: '#8FDCAE', safeWash: '#13291C', safeLip: '#07130C',
  warn: '#EFB24B', warnInk: '#F0CC83', warnWash: '#2E220E',
  danger: '#EF675D', dangerInk: '#FBB2AB', dangerWash: '#3B1917', dangerKey: '#C73A30', dangerLip: '#6A1812',
} as const;

const labels: Record<ColourwayId, string> = {teal: 'Teal', graphite: 'Graphite', indigo: 'Indigo', rose: 'Rose'};

/** AppPalettes._build: windows lean toward the colourway, and so do faces by night. */
export const palette = (id: ColourwayId, isDark = false): AppPalette => {
  const n = isDark ? neutralDark : neutralLight;
  const c = (isDark ? colourwaysDark : colourwaysLight)[id];
  const s = isDark ? statusDark : statusLight;
  return {
    id,
    label: labels[id],
    isDark,
    ...n,
    ...s,
    body: c.body,
    window: mix(n.window, c.accentWash, isDark ? 0.6 : 0.35),
    face: isDark ? mix(n.face, c.accentWash, 0.45) : n.face,
    key: c.key,
    keyLip: c.keyLip,
    onKey: c.onKey,
    accent: c.accent,
    accentWash: c.accentWash,
    onAccentWash: c.onAccentWash,
  };
};

/** The film's app colourway everywhere except the personalisation scene. */
export const TEAL = palette('teal');

/** Sampled from assets/images/mediwrist_logo.png; the ground is the one the
 * app icons sit on (AppPalettes.logoGround). */
export const BRAND = {
  ground: '#014052',
  band: '#08778B',
  rim: '#03D9FE',
  pulse: '#E8FCFF',
} as const;

/** The film's own surfaces: Teal on the logo's ground. The ground is the
 * moulded face of the film; panes are recessed into it, lit a step above it
 * the way the app's night windows are, with a shaded top edge and a glint. */
export const FILM = {
  ground: BRAND.ground,
  groundShade: '#00303D',
  groundGlint: '#0A5164',
  pane: '#0A4A5C',
  paneShade: '#002C38',
  paneGlint: '#1B6276',
  floor: '#073F4F',
  caption: TEAL.body,
  captionSoft: '#A9C9D0',
} as const;

/** The film's colour arc: the logo's dark ground for the worry and the fall,
 * a lighter, brighter Teal for "All clear" and the ending. Words on the light
 * ground take the dark ground as their ink (7.8:1), and the band's cyan line
 * takes the logo's deeper teal there so it stays visible. */
export const ARC = {
  dark: BRAND.ground,
  light: '#BFDDE4',
  inkOnDark: TEAL.body,
  inkOnLight: BRAND.ground,
  inkSoftOnLight: '#1D4750',
  lineOnDark: BRAND.rim,
  lineOnLight: BRAND.band,
} as const;

/** The ground, its ink and its line at `light` 0 (dark) .. 1 (light). */
export const groundAt = (light: number) => mix(ARC.dark, ARC.light, Math.min(1, Math.max(0, light)));
export const inkAt = (light: number) => mix(ARC.inkOnDark, ARC.inkOnLight, Math.min(1, Math.max(0, light)));
export const lineAt = (light: number) => mix(ARC.lineOnDark, ARC.lineOnLight, Math.min(1, Math.max(0, light)));

/** The alarm's red on the film's ground and in the rooms: the app's
 * night-time danger red, which reads on the dark ground (the day red,
 * TEAL.danger, stays on the band and the line). */
export const ALARM_RED = '#EF675D';

/** Illustration colours: the Teal family, plus skin and hair. */
export const ART = {
  wall: FILM.pane,
  sky: '#8FBFCA',
  skyShade: '#5E9AA8',
  chair: '#3E7987',
  chairLip: '#1D4750',
  trousers: '#173A42',
  wood: '#5E9AA8',
  woodLip: '#2E5A63',
  lampShade: TEAL.face,
  lampLip: TEAL.lip,
  porcelain: TEAL.body,
  wash: TEAL.accentWash,
  teal: TEAL.key,
  tealLip: TEAL.keyLip,
  parentSkin: '#C99473',
  parentHair: '#E7ECEC',
  carerSkin: '#8C5A3E',
  carerHair: '#1F2426',
  shoe: '#0B2228',
} as const;

/** The illustration kit's tones (the proposed style): every room and person
 * is drawn from these. Things that stand up off the floor are a face with a
 * darker lip under it, like the app's keys; openings are recessed with a
 * shaded top edge, like its windows. The logo's cyan (BRAND.rim) is kept for
 * the wristband and its signal alone; red appears only in a fall. */
export const KIT = {
  wall: '#0B4B5D',
  wallShade: '#03313D',
  wallGlint: '#18606F',
  floor: '#073E4C',
  rug: '#0F5466',
  sky: '#9CC8D2',
  skyFar: '#74A9B6',
  sun: '#DCEDF1',
  recessShade: '#4F8996',
  chair: '#3E7987',
  chairArm: '#4A8694',
  chairLip: '#1D4750',
  wood: '#5E9AA8',
  woodLip: '#2E5A63',
  porcelain: '#E3EDEF',
  porcelainLip: '#9DBCC3',
  leaf: '#3F8C77',
  leafDark: '#2C6B5B',
  steam: '#B9D4DA',
  dark: '#04232B',
  shoe: '#0B2228',
} as const;

/** People: told apart by hair, clothes and posture, never by a face. */
export const LOOKS = {
  parent: {skin: '#C99473', hair: '#E7ECEC', top: '#B9D4DA', sleeve: '#A9C8CF', collar: '#E3EDEF', trousers: '#173A42', shoe: KIT.shoe},
  carer: {skin: '#8C5A3E', hair: '#1F2426', top: '#5E9AA8', sleeve: '#538E9C', collar: '#D3E6EA', trousers: '#163035', shoe: KIT.shoe},
} as const;

/** Legends on red keys, the busy spinner. */
export const WHITE = '#FFFFFF';

/** showDialog's barrier: black at 54%. */
export const SCRIM = 'rgba(0, 0, 0, 0.54)';

/** The phone's own plain screens (lock screen, notification, call), drawn
 * neutrally; the notification's accent is the app's notification colour
 * (default_notification_color in the manifest). */
export const SYSTEM_UI = {
  wallpaper: '#0A1B20',
  text: '#E3EDEF',
  textSoft: '#A9C9D0',
  card: '#F2F6F7',
  cardInk: '#1A1C1D',
  cardSoft: '#45484A',
  accent: '#08778B',
  action: '#08778B',
  avatar: '#1D4750',
  endCall: '#C42B22',
} as const;

export type SystemUI = Record<keyof typeof SYSTEM_UI, string>;

/** The caregiver's phone: a plain raised body with a hard lip. */
export const PHONE_BODY = {body: '#04232B', lip: '#00141A'} as const;

export const FONT = {
  display: 'Rubik',
  text: 'PublicSans',
} as const;

/** Mw.settle and Mw.leave, plus a soft in-out for slow travel. */
export const EASE = {
  settle: Easing.bezier(0.16, 1, 0.3, 1),
  leave: Easing.bezier(0.7, 0, 0.84, 0),
  glide: Easing.bezier(0.45, 0, 0.25, 1),
} as const;

export const SPRING = {
  calm: {damping: 200},
  soft: {damping: 22, stiffness: 90, mass: 1},
} as const;

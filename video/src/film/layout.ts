import {useVideoConfig} from 'remotion';
import {phoneSize} from './illustration/Phone';
import {ROOM_H, ROOM_W} from './illustration/LivingRoom';

// Where things stand in each orientation. Scenes read every position from
// here, so the landscape film and the vertical cut share every scene, and a
// scene moves things by interpolating between these places.
//
// Landscape (1920 x 1080): the parent's room on the left, the caregiver's
// phone on the right, captions in a strip along the bottom (nothing else
// goes below y 900).
// Vertical (1080 x 1920): the room as a wide strip at the top, the phone
// below it, captions in a band near the bottom. Everything that must be read
// sits between y 240 and 1680, clear of the platforms' own UI.

export type XY = [number, number];

/** A phone: its top-left corner and the scale of its 360 x 800 dp screen. */
export type Place = {x: number; y: number; s: number};

/** A recessed pane on the ground that shows a room. The room is drawn at
 * scale `s` inside it; `focus` (room coordinates) is the point the pane
 * centres on when the room is larger than the pane. */
export type PaneBox = {x: number; y: number; w: number; h: number; s: number; focus: XY};

/** A close-up on the phone: the point of its screen (dp) that matters, the
 * scale the screen is shown at (stage px per dp), and where on the stage
 * that point comes to rest. Each one leaves the words' column clear. */
export type Shot = {focus: XY; scale: number; target: XY};
export type ShotId = 'allClear' | 'ring' | 'alertCard' | 'fallPanel';

export type Stage = {
  vertical: boolean;
  width: number;
  height: number;
  /** The parent's room, beside the phone. */
  room: PaneBox;
  /** The parent's room while two phones share the stage (scene 4's pair). */
  roomSmall: PaneBox;
  /** Scene 1: the parent's room and the caregiver's workplace. */
  home: PaneBox;
  work: PaneBox;
  /** The caregiver's phone beside the room. */
  phone: Place;
  /** The phone alone, large and central. */
  phoneCenter: Place;
  /** Scene 4: the phone with the app open, and the locked one beside it. */
  pairOpen: Place;
  pairClosed: Place;
  /** The heartbeat the signal passes through on its way to the phone, and
   * (landscape) where it sits: in the open ground just past the room pane,
   * as in the approved look sample. Every scene's line passes through the
   * same beat, so the line never jumps at a cut. */
  beat: {w: number; h: number; at?: XY};
  caption: {bottom: number; size: number; maxWidth: number};
  /** Words placed by the shot (components/Caption.tsx): 'side' is the
   * column beside a phone close-up, 'under' the band under the two rooms. */
  text: {
    side: {left: number; width: number; top: number; height: number; caption: number; headline: number};
    under: {top: number; height: number; size: number};
  };
  /** Scene 4: the pane that closes in on the wrist. */
  wrist: PaneBox;
  /** Scene 4's cutaway: the caregiver's workplace, larger. */
  workBig: PaneBox;
  /** Close-ups on the phone's screen (components/Camera.ts). */
  shots: Record<ShotId, Shot>;
  /** Small labels under a phone ("App open", "Teal · Dark"). */
  label: {size: number; gap: number};
  /** The logo written in on the ground (scenes 2 and 7). */
  logo: {height: number; centerY: number};
};

const centred = (width: number, y: number, s: number): Place => ({x: Math.round((width - phoneSize(s).width) / 2), y, s});

export const useStage = (): Stage => {
  const {width, height} = useVideoConfig();
  return stageFor(width, height);
};

export const stageFor = (width: number, height: number): Stage => {
  const vertical = height > width;
  const full: XY = [ROOM_W / 2, ROOM_H / 2];
  if (!vertical) {
    return {
      vertical,
      width,
      height,
      room: {x: 186, y: 112, w: ROOM_W, h: ROOM_H, s: 1, focus: full},
      roomSmall: {x: 150, y: 190, w: 640, h: 542, s: 640 / ROOM_W, focus: full},
      home: {x: 140, y: 120, w: ROOM_W, h: ROOM_H, s: 1, focus: full},
      work: {x: 1000, y: 120, w: ROOM_W, h: ROOM_H, s: 1, focus: full},
      phone: {x: 1338, y: 38, s: 1},
      phoneCenter: centred(width, 38, 1),
      // The pair stands a little higher, so its labels clear the captions.
      pairOpen: {x: 880, y: 26, s: 1},
      pairClosed: {x: 1338, y: 26, s: 1},
      beat: {w: 196, h: 78, at: [186 + ROOM_W + 46, 112 + 340]},
      caption: {bottom: 46, size: 54, maxWidth: 1500},
      text: {
        side: {left: 120, width: 780, top: 0, height: 1080, caption: 60, headline: 90},
        under: {top: 792, height: 250, size: 108},
      },
      wrist: {x: 186, y: 112, w: ROOM_W, h: ROOM_H, s: 1, focus: full},
      workBig: {x: Math.round((width - ROOM_W * 1.35) / 2), y: 95, w: Math.round(ROOM_W * 1.35), h: Math.round(ROOM_H * 1.35), s: 1.35, focus: full},
      // The phone's right-hand half of the frame; the words take x 120 to 880.
      shots: {
        allClear: {focus: [180, 305], scale: 1.75, target: [1405, 540]},
        ring: {focus: [180, 352], scale: 2.2, target: [1390, 520]},
        alertCard: {focus: [180, 205], scale: 2.2, target: [1400, 480]},
        fallPanel: {focus: [180, 232], scale: 2.0, target: [1400, 500]},
      },
      label: {size: 30, gap: 12},
      logo: {height: 230, centerY: 400},
    };
  }
  // The room strip is cut from the middle of the room, around the parent and
  // the band, at a scale that fills the strip's width.
  const stripS = 960 / ROOM_W;
  return {
    vertical,
    width,
    height,
    room: {x: 60, y: 236, w: 960, h: 400, s: stripS, focus: [ROOM_W / 2, 300]},
    roomSmall: {x: 60, y: 236, w: 960, h: 400, s: stripS, focus: [ROOM_W / 2, 300]},
    // Open ground between home and work: the distance.
    home: {x: 208, y: 236, w: 663, h: 561, s: 663 / ROOM_W, focus: full},
    work: {x: 208, y: 884, w: 663, h: 561, s: 663 / ROOM_W, focus: full},
    phone: centred(width, 672, 0.92),
    phoneCenter: centred(width, 296, 1.2),
    pairOpen: {x: 110, y: 672, s: 0.92},
    pairClosed: {x: 603, y: 672, s: 0.92},
    beat: {w: 190, h: 60},
    caption: {bottom: 250, size: 52, maxWidth: 960},
    text: {
      side: {left: 90, width: 900, top: 240, height: 460, caption: 56, headline: 92},
      under: {top: 1470, height: 240, size: 96},
    },
    wrist: {x: 60, y: 300, w: 960, h: 1000, s: 960 / ROOM_W, focus: full},
    workBig: {x: 60, y: 420, w: 960, h: Math.round(ROOM_H * (960 / ROOM_W)), s: 960 / ROOM_W, focus: full},
    // Below the words (y 240 to 700): the screen's top edge stays under y 730.
    shots: {
      allClear: {focus: [180, 305], scale: 1.5, target: [540, 1190]},
      ring: {focus: [180, 352], scale: 1.75, target: [540, 1350]},
      alertCard: {focus: [180, 205], scale: 1.9, target: [540, 1120]},
      fallPanel: {focus: [180, 232], scale: 1.75, target: [540, 1140]},
    },
    label: {size: 28, gap: 14},
    logo: {height: 210, centerY: 780},
  };
};

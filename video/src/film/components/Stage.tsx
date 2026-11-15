import React from 'react';
import {ROOM_H, ROOM_W} from '../illustration/LivingRoom';
import {Phone, phoneSize, PHONE} from '../illustration/Phone';
import {type PaneBox, type Place, type XY} from '../layout';
import {FILM, FONT} from '../theme';
import {Pane} from './Ground';

// Putting things on the stage: a room in its pane (with a camera that can
// close in on any point of the room), a phone at a place, and a label under
// a phone. Positions come from layout.ts.

/** The camera inside a pane: the room's scale and offset when the pane looks
 * at `focus` (room coordinates) with `zoom` (1 = the pane's own scale). The
 * room never slides off the pane's edges. */
export const roomView = (box: PaneBox, zoom = 1, focus: XY = box.focus) => {
  const s = box.s * zoom;
  const clamp = (v: number, min: number, max: number) => Math.min(max, Math.max(min, v));
  const tx = clamp(box.w / 2 - focus[0] * s, Math.min(0, box.w - ROOM_W * s), 0);
  const ty = clamp(box.h / 2 - focus[1] * s, Math.min(0, box.h - ROOM_H * s), 0);
  return {s, tx, ty};
};

/** Where a point of the room (room coordinates) is on the stage. */
export const roomPoint = (box: PaneBox, point: XY, zoom = 1, focus: XY = box.focus): XY => {
  const {s, tx, ty} = roomView(box, zoom, focus);
  return [box.x + tx + point[0] * s, box.y + ty + point[1] * s];
};

/** Where a point of the phone's screen (dp) is on the stage. */
export const screenPoint = (place: Place, x: number, y: number): XY => [place.x + PHONE.bezel + x * place.s, place.y + PHONE.bezel + y * place.s];

/** Where the signal enters a phone. 'left': its left edge, at height `y` dp
 * of its screen (landscape). 'top': its upper right edge, just under the
 * corner (vertical, where the line comes down from the room above). */
export const phoneEdge = (place: Place, y = 330, side: 'left' | 'top' = 'left'): XY =>
  side === 'left'
    ? [place.x + 2, place.y + PHONE.bezel + y * place.s]
    : [place.x + phoneSize(place.s).width - 2, place.y + PHONE.bezel + 44 * place.s];

/** A room (or any drawing in room coordinates) in a recessed pane, looked
 * at through the pane's camera. `enter` 0..1 brings the pane in with three
 * properties at once: it fades up, rises and settles to full size. */
export const RoomPane: React.FC<{
  box: PaneBox;
  zoom?: number;
  focus?: XY;
  enter?: number;
  style?: React.CSSProperties;
  children: React.ReactNode;
}> = ({box, zoom = 1, focus, enter = 1, style, children}) => {
  const {s, tx, ty} = roomView(box, zoom, focus ?? box.focus);
  return (
    <Pane
      x={box.x}
      y={box.y}
      width={box.w}
      height={box.h}
      radius={Math.round(44 * Math.min(1, box.s))}
      style={{opacity: enter, translate: `0px ${(1 - enter) * 30}px`, scale: String(0.97 + 0.03 * enter), ...style}}
    >
      <div style={{position: 'absolute', left: tx, top: ty, width: ROOM_W, height: ROOM_H, scale: String(s), transformOrigin: '0 0'}}>{children}</div>
    </Pane>
  );
};

/** The phone at a place, its screen at the place's scale. */
export const PhoneAt: React.FC<{place: Place; style?: React.CSSProperties; children: React.ReactNode}> = ({place, style, children}) => (
  <Phone scale={place.s} style={{left: place.x, top: place.y, ...style}}>
    {children}
  </Phone>
);

/** A short label centred under a phone, in the film's caption colour:
 * "App open", "Teal · Dark". Written words, so Public Sans. */
export const PhoneLabel: React.FC<{place: Place; size: number; gap: number; color?: string; style?: React.CSSProperties; children: React.ReactNode}> = ({
  place,
  size,
  gap,
  color = FILM.caption,
  style,
  children,
}) => {
  const {width, height} = phoneSize(place.s);
  return (
    <div
      style={{
        position: 'absolute',
        left: place.x,
        top: place.y + height + PHONE.lipDepth + gap,
        width,
        textAlign: 'center',
        fontFamily: FONT.text,
        fontWeight: 500,
        fontSize: size,
        lineHeight: 1.2,
        color,
        whiteSpace: 'nowrap',
        ...style,
      }}
    >
      {children}
    </div>
  );
};

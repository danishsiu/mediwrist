import React from 'react';
import {AbsoluteFill, interpolate, useCurrentFrame, useVideoConfig} from 'remotion';
import {breathe, leave, lerpPlace, tween} from '../components/anim';
import {Captions} from '../components/Caption';
import {Ground} from '../components/Ground';
import {type Pt, signalRoute} from '../components/path';
import {PhoneAt, PhoneLabel, phoneEdge, roomPoint, RoomPane} from '../components/Stage';
import {LOOKS_SEQUENCE} from '../constants';
import '../fonts';
import {bandAt, LivingRoom} from '../illustration/LivingRoom';
import {Signal} from '../illustration/Signal';
import {type PaneBox, type Place, useStage, type XY} from '../layout';
import {PLANNED, type SceneTiming} from '../timeline';
import {EASE, inkAt, lineAt, palette} from '../theme';
import {TabSwap, ThemeWipe} from './S06Personalise/Screens';

// Scene 6, "Light or dark, in the colour you like.": the room and its line
// step back, the phone comes to the centre on Vitals, and the same screen
// passes through the colourways a caregiver can pick in Profile. This is
// the only scene where a colourway other than Teal light appears, and only
// inside the phone; the ground stays the ending's light Teal.

const LOOKS = LOOKS_SEQUENCE.map(({id, dark}) => ({p: palette(id, dark), name: `${palette(id, dark).label} · ${dark ? 'Dark' : 'Light'}`}));

/** Where a room point is drawn while the pane itself is moved by CSS
 * (translate, then scale about the pane's centre). */
const movedPoint = (box: PaneBox, point: XY, shift: XY, scale: number): Pt => {
  const [x, y] = roomPoint(box, point);
  const cx = box.x + box.w / 2;
  const cy = box.y + box.h / 2;
  return [cx + shift[0] + (x - cx) * scale, cy + shift[1] + (y - cy) * scale];
};

export const S06Personalise: React.FC<{timing?: SceneTiming}> = ({timing = PLANNED.scenes.personalise}) => {
  const frame = useCurrentFrame();
  const {fps, width, height} = useVideoConfig();
  const stage = useStage();
  const s = (seconds: number) => Math.round(seconds * fps);
  const {beats, duration} = timing;
  const lookAt = LOOKS.map((_, i) => beats[`look${i}`]);

  // The room and its line leave first, faster than they ever came in; the
  // phone glides to the centre behind them.
  const roomGone = tween(frame, 0, s(0.45), EASE.glide);
  const roomShift: XY = stage.vertical ? [0, -36 * roomGone] : [-48 * roomGone, 0];
  const roomScale = 1 - 0.03 * roomGone;
  const glide = tween(frame, s(0.08), s(0.72), EASE.glide);
  // A breath while it stands alone, settled to exactly stage.phoneCenter a
  // few frames before the cut, where scene 7 picks the phone up.
  const still = Math.min(tween(frame, s(0.6), s(1)), leave(frame, duration - s(1.25), s(1)));
  const travel = lerpPlace(stage.phone, stage.phoneCenter, glide);
  const place: Place = {...travel, y: travel.y + breathe(frame, fps, 3, 7) * still};

  // The line reels in toward the phone as the room goes, and fades.
  const band = movedPoint(stage.room, bandAt(0), roomShift, roomScale);
  const route = signalRoute(band, phoneEdge(place, 330, stage.vertical ? 'top' : 'left'), stage.beat, stage.vertical);
  const reel = tween(frame, 0, s(0.38), EASE.glide);
  const lineOpacity = leave(frame, s(0.1), s(0.3));

  // Device hands over to Vitals once the phone is on its way.
  const swap = s(0.2);
  const screen = (() => {
    const current = lookAt.reduce((last, at, i) => (frame >= at ? i : last), 0);
    if (current === 0) {
      return (
        <TabSwap
          p={LOOKS[0].p}
          started={frame >= swap}
          incoming={tween(frame, swap, s(0.3))}
          // AnimatedSwitcher runs the outgoing page's easeIn backwards, so it fades fastest at first.
          outgoing={EASE.leave(1 - interpolate(frame, [swap, swap + s(0.16)], [0, 1], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'}))}
        />
      );
    }
    return <ThemeWipe from={LOOKS[current - 1].p} to={LOOKS[current].p} t={tween(frame, lookAt[current], s(0.33), EASE.glide)} />;
  })();

  // The label names each look with the picker's own words, changing with it,
  // and leaves before the end card takes the phone.
  // The first arrives with Vitals; each later one only once the last has
  // left, so two names are never drawn over each other.
  // The old name is gone in 0.1 s, so the new one can rise at once and hold
  // long enough to read even if the voice's beats come closer together.
  const labelOut = s(0.1);
  const labelsOut = leave(frame, duration - s(0.42), s(0.25));
  const labels = LOOKS.map((look, i) => {
    const start = i === 0 ? lookAt[0] + swap : lookAt[i] + labelOut;
    const shown = tween(frame, start, s(0.24));
    const gone = i < LOOKS.length - 1 ? leave(frame, lookAt[i + 1], labelOut) : labelsOut;
    return {key: i, name: look.name, shown, opacity: shown * gone};
  }).filter((label) => label.opacity > 0.001);

  return (
    <AbsoluteFill>
      <Ground light={1} />
      {roomGone < 1 ? (
        <RoomPane box={stage.room} style={{opacity: 1 - roomGone, translate: `${roomShift[0]}px ${roomShift[1]}px`, scale: String(roomScale)}}>
          <LivingRoom />
        </RoomPane>
      ) : null}
      {lineOpacity > 0 ? (
        <div style={{position: 'absolute', inset: 0, opacity: lineOpacity}}>
          {/* Drawn from the phone's end, so as `draw` falls the line runs back into the phone. */}
          <Signal points={[...route].reverse()} draw={1 - reel} color={lineAt(1)} width={width} height={height} />
        </div>
      ) : null}
      <PhoneAt place={place}>{screen}</PhoneAt>
      {labels.map((label) => (
        <PhoneLabel
          key={label.key}
          place={place}
          // Landscape tucks a slightly smaller label close under the phone, as
          // near the caption-free line (y 900) as a label under it can sit;
          // the phone itself stays at stage.phoneCenter for scene 7.
          size={stage.vertical ? stage.label.size : stage.label.size - 2}
          gap={stage.vertical ? stage.label.gap : 2}
          color={inkAt(1)}
          style={{opacity: label.opacity, translate: `0px ${(1 - label.shown) * 10}px`}}
        >
          {label.name}
        </PhoneLabel>
      ))}
      <Captions chunks={timing.chunks} light={1} />
    </AbsoluteFill>
  );
};

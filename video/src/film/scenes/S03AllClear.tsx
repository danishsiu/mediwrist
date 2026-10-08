import React from 'react';
import {AbsoluteFill, useCurrentFrame, useVideoConfig} from 'remotion';
import {Figure, useReading} from '../app/Figure';
import {VitalsScreen} from '../app/VitalsScreen';
import {breathe, lerp, tween} from '../components/anim';
import {Captions} from '../components/Caption';
import {Ground} from '../components/Ground';
import {type Pt, signalRoute} from '../components/path';
import {PhoneAt, phoneEdge, RoomPane, roomPoint} from '../components/Stage';
import '../fonts';
import {bandAt, LivingRoom} from '../illustration/LivingRoom';
import {phoneSize, PHONE} from '../illustration/Phone';
import {Signal} from '../illustration/Signal';
import {type Place, type XY, useStage} from '../layout';
import {EASE, TEAL} from '../theme';
import {PLANNED, type SceneTiming} from '../timeline';
import {beatAtFor} from './S03AllClear/route';

// Scene 3, "One look tells you": the approved look sample brought to life.
// The room on the left (the strip on top in the vertical cut), the phone on
// Live Vitals, the cyan line between them. The ring redraws, a new heart
// rate and a new oxygen reading arrive along the line and roll in, the phone
// leans in on the two reading windows, then settles back for "All clear".
// It starts and ends in the same still state (room at zoom 1, phone at
// stage.phone, line drawn), which is where scene 2 leaves off and scene 4
// picks up.

/** How far the phone leans in on its reading windows, and where it grows
 * from, so the whole phone stays on the stage and clear of the captions. */
const push = (place: Place, vertical: boolean) => {
  const {height} = phoneSize(place.s);
  const bottom = place.y + height + PHONE.lipDepth;
  // Landscape: the phone already fills the stage's height, so it leans in
  // only a little: its top stays 24 px under the frame's top and its bottom
  // (about y 899) above the caption strip. Vertical: it stays just under
  // the room strip and grows downward, above the captions.
  // So that small lean still reads as a move, landscape also drifts the
  // phone a little to the left, toward the room, as it leans in.
  const k = vertical ? 1.1 : 1.04;
  const top = vertical ? place.y - 16 : 24;
  const drift = vertical ? 0 : -28;
  const oy = (k * place.y - top) / (k - 1);
  const ox = place.x + phoneSize(place.s).width / 2;
  return {k, drift, origin: [ox, oy] as XY, bottom: oy + (bottom - oy) * k};
};

export const S03AllClear: React.FC<{timing?: SceneTiming}> = ({timing = PLANNED.scenes.allClear}) => {
  const frame = useCurrentFrame();
  const {fps, durationInFrames} = useVideoConfig();
  const stage = useStage();
  const s = (seconds: number) => Math.round(seconds * fps);
  const b = timing.beats;
  const end = Math.min(timing.duration, durationInFrames);

  // The status ring: drawn as scene 2 left it, it gathers back to a short
  // arc from the top in a few frames (never empty, so it never reads as
  // another state; too quick to rest as the notched ring) and redraws
  // once, clockwise, the app's own status redraw. It reads as one stroke.
  const ringLow = 0.22;
  const ringGather = s(0.17);
  const ringOut = tween(frame, b.ring, ringGather, EASE.glide);
  const ringBack = tween(frame, b.ring + ringGather, s(0.32));
  const ringDrawn = 1 - (1 - ringLow) * (ringOut - ringBack);

  // Pulses of light along the line: one brings each new reading, landing as
  // its digits roll; then, around "All clear", one every 2.2 s.
  // The last one brings the next reading, back to 72 and 98, so the scene
  // hands scene 4 the same Vitals screen it was handed. It lands once the
  // "All clear." caption has gone (so the digits are still while it reads),
  // and early enough that the roll and the beads have settled before the
  // cut. The others are counted back from it, every 2.2 s, as far as the
  // lean (none overlaps the reading pulses, and none is ever cut off).
  const travel = s(1.3);
  const lastWords = timing.chunks.length > 0 ? timing.chunks[timing.chunks.length - 1].to : b.calm;
  const settle = Math.max(b.oxygen + travel + 1, Math.min(end - s(0.9), Math.max(lastWords + s(0.3), b.calm + s(1))));
  const calmStarts: number[] = [];
  for (let at = settle - travel; at >= Math.max(b.range, b.oxygen + 1); at -= s(2.2)) calmStarts.unshift(at);
  const starts = [b.heart - travel, b.oxygen - travel, ...calmStarts];
  const pulses = starts.filter((at) => frame > at && frame < at + travel).map((at) => tween(frame, at, travel, EASE.glide));

  // New readings, each landing as its pulse of light reaches the phone:
  // heart rate 72 to 73, blood oxygen 98 to 97, both in range, then back.
  const hr = useReading([
    {at: 0, value: 72},
    {at: b.heart, value: 73},
    {at: settle, value: 72},
  ]);
  const spo2 = useReading([
    {at: 0, value: 98},
    {at: b.oxygen, value: 97},
    {at: settle, value: 98},
  ]);
  // The range beads slide to the new values, a little slower than the roll.
  const bead = s(0.45);
  const hrBead = 72 + tween(frame, b.heart, bead) - tween(frame, settle, bead);
  const spo2Bead = 98 - tween(frame, b.oxygen, bead) + tween(frame, settle, bead);

  // The lean in on the reading windows ("both in their safe range"), and
  // back to the whole phone for "All clear".
  const lean = tween(frame, b.range, s(1.2), EASE.glide) * (1 - tween(frame, b.calm, s(1.1), EASE.glide));
  const {k: kMax, drift, origin} = push(stage.phone, stage.vertical);
  const k = lerp(1, kMax, lean);
  const dx = drift * lean;
  // The phone breathes while it holds, and is still at both cuts and while
  // it leans in (so the lean's margins hold).
  const hold = tween(frame, 0, s(1.2), EASE.glide) * (1 - tween(frame, end - s(1.6), s(1.4), EASE.glide)) * (1 - lean);
  const dy = breathe(frame, fps, 3, 7) * hold;

  // A phone point (stage coordinates at rest) where the phone is now.
  const onPhone = ([x, y]: XY): Pt => [origin[0] + (x - origin[0]) * k + dx, origin[1] + (y - origin[1]) * k + dy];

  // The line leaves the band exactly (the room at zoom 1, as scene 2 left
  // it) and enters the phone where scenes 2 and 4 have it enter.
  const from = roomPoint(stage.room, bandAt(0)) as Pt;
  const restEdge = phoneEdge(stage.phone, 330, stage.vertical ? 'top' : 'left') as Pt;
  // The heartbeat stays exactly where scene 2 put it; only the last
  // stretch of the line follows the phone as it leans in and breathes.
  // Vertical: signalRoute places the beat from the band, which never moves
  // here, so it stays put too.
  const points = signalRoute(from, onPhone(restEdge), stage.beat, stage.vertical, beatAtFor(stage));

  return (
    <AbsoluteFill>
      <Ground />
      <RoomPane box={stage.room}>
        <LivingRoom />
      </RoomPane>
      <Signal points={points} draw={1} pulses={pulses} width={stage.width} height={stage.height} />
      <div
        style={{
          position: 'absolute',
          inset: 0,
          transformOrigin: `${origin[0]}px ${origin[1]}px`,
          scale: String(k),
          translate: `${dx}px ${dy}px`,
        }}
      >
        <PhoneAt place={stage.phone}>
          <VitalsScreen
            p={TEAL}
            state="clear"
            hr={hrBead}
            spo2={spo2Bead}
            hrText={<Figure from={hr.from} to={hr.to} t={hr.t} />}
            spo2Text={<Figure from={spo2.from} to={spo2.to} t={spo2.t} />}
            ringDrawn={ringDrawn}
          />
        </PhoneAt>
      </div>
      <Captions chunks={timing.chunks} />
    </AbsoluteFill>
  );
};

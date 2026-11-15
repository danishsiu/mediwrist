import React from 'react';
import {AbsoluteFill, useCurrentFrame, useVideoConfig} from 'remotion';
import {Figure, useReading} from '../app/Figure';
import {VitalsScreen} from '../app/VitalsScreen';
import {breathe, tween} from '../components/anim';
import {camShot, camStyle, lerpCam, REST, shotAnchor} from '../components/Camera';
import {Captions} from '../components/Caption';
import {Ground} from '../components/Ground';
import {type Pt, signalRoute} from '../components/path';
import {PhoneAt, phoneEdge, RoomPane, roomPoint} from '../components/Stage';
import '../fonts';
import {bandAt, LivingRoom} from '../illustration/LivingRoom';
import {Signal} from '../illustration/Signal';
import {useStage} from '../layout';
import {EASE, lineAt, TEAL} from '../theme';
import {PLANNED, type SceneTiming} from '../timeline';
import {beatAtFor} from './S03AllClear/route';

// Scene 3, "One look tells you": the ground brightens to the light Teal of
// "All clear" as the status ring redraws. The room steps away and the camera
// pushes in slowly on the part of the screen that matters, the status panel
// and the two readings, so they read on a phone. A new heart rate and a new
// oxygen reading roll in, in range, then settle back. The words sit in the
// column beside the phone. The scene ends close in, on the calm screen,
// where the fall cuts in.

export const S03AllClear: React.FC<{timing?: SceneTiming}> = ({timing = PLANNED.scenes.allClear}) => {
  const frame = useCurrentFrame();
  const {fps, durationInFrames} = useVideoConfig();
  const stage = useStage();
  const s = (seconds: number) => Math.round(seconds * fps);
  const b = timing.beats;
  const end = Math.min(timing.duration, durationInFrames);

  // The colour arc: the ground lightens as All Clear lands.
  const light = tween(frame, 0, s(1.1), EASE.glide);

  // The status ring: drawn as scene 2 left it, it gathers back to a short
  // arc from the top in a few frames (never empty, so it never reads as
  // another state) and redraws once, clockwise, the app's own status redraw.
  const ringLow = 0.22;
  const ringGather = s(0.17);
  const ringOut = tween(frame, b.ring, ringGather, EASE.glide);
  const ringBack = tween(frame, b.ring + ringGather, s(0.32));
  const ringDrawn = 1 - (1 - ringLow) * (ringOut - ringBack);

  // New readings, heart rate 72 to 73 and blood oxygen 98 to 97, both in
  // range, then back after "All clear.".
  const hr = useReading([
    {at: 0, value: 72},
    {at: b.heart, value: 73},
    {at: b.settle, value: 72},
  ]);
  const spo2 = useReading([
    {at: 0, value: 98},
    {at: b.oxygen, value: 97},
    {at: b.settle, value: 98},
  ]);
  const bead = s(0.45);
  const hrBead = 72 + tween(frame, b.heart, bead) - tween(frame, b.settle, bead);
  const spo2Bead = 98 - tween(frame, b.oxygen, bead) + tween(frame, b.settle, bead);

  // The room and its line step away as the camera starts to push in.
  const roomGone = tween(frame, b.push, s(0.7), EASE.glide);
  const roomShift = stage.vertical ? [0, -36 * roomGone] : [-48 * roomGone, 0];

  // The slow push-in on the status panel and readings.
  const shot = stage.shots.allClear;
  const push = tween(frame, b.push, Math.max(s(3.0), b.heart + s(0.6) - b.push), EASE.glide);
  const cam = lerpCam(REST, camShot(stage.phone, shot), push, shotAnchor(stage.phone, shot));
  // The phone breathes a little while it holds, still at the cut.
  const dy = breathe(frame, fps, 2.5, 7) * tween(frame, 0, s(1.2), EASE.glide) * (1 - tween(frame, end - s(1.2), s(1.0), EASE.glide));

  const from = roomPoint(stage.room, bandAt(0)) as Pt;
  const points = signalRoute(from, phoneEdge(stage.phone, 330, stage.vertical ? 'top' : 'left') as Pt, stage.beat, stage.vertical, beatAtFor(stage));

  return (
    <AbsoluteFill>
      <Ground light={light} />
      {roomGone < 1 ? (
        <>
          <RoomPane box={stage.room} style={{opacity: 1 - roomGone, translate: `${roomShift[0]}px ${roomShift[1]}px`}}>
            <LivingRoom />
          </RoomPane>
          <AbsoluteFill style={{opacity: 1 - roomGone}}>
            <Signal points={points} draw={1} color={lineAt(light)} width={stage.width} height={stage.height} />
          </AbsoluteFill>
        </>
      ) : null}
      <div style={camStyle(cam, {dy})}>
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
      <Captions chunks={timing.chunks} light={light} place={() => 'side'} />
    </AbsoluteFill>
  );
};

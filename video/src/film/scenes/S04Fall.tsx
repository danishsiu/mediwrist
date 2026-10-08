import React from 'react';
import {AbsoluteFill, useCurrentFrame, useVideoConfig} from 'remotion';
import {breathe, buzz, leave, lerp, lerpPlace, tween} from '../components/anim';
import {Captions} from '../components/Caption';
import {Ground} from '../components/Ground';
import {type Pt, signalRoute} from '../components/path';
import {PhoneAt, phoneEdge, PhoneLabel, RoomPane, roomPoint} from '../components/Stage';
import {FALL} from '../constants';
import '../fonts';
import {bandAt, LivingRoom} from '../illustration/LivingRoom';
import {phoneSize} from '../illustration/Phone';
import {Signal} from '../illustration/Signal';
import {type PaneBox, type Place, useStage, type XY} from '../layout';
import {EASE, mix, TEAL} from '../theme';
import {PLANNED, type SceneTiming} from '../timeline';
import {AlarmRings} from './S04Fall/AlarmRings';
import {oneAtATime} from './S04Fall/captions';
import {Pulse} from './S04Fall/Pulse';
import {beatRoute, restBeat} from './S04Fall/route';
import {ClosedPhone, OpenPhone} from './S04Fall/Screens';

// Scene 4, "When it matters": the hero.
//
// The room closes in on the parent's wrist, so the fall itself is never
// shown: only the band's lit edge turning red, the line from it turning red,
// and a pulse running down it to the caregiver's phone. The phone wakes into
// the app's fall state with the countdown dialog over it, buzzes, and the
// siren sounds. The countdown runs in real seconds, then dissolves (visibly)
// to its last three. A second phone, locked (the app closed), slides in
// beside the first with the same alert on the same second. Both reach zero
// and call the patient's own phone; the room pulls back and the parent picks
// it up, calmly. The second phone leaves, the caregiver is back in the app,
// and "Mark as safe" puts everything back to green and cyan: the state
// scene 5 starts from, which is also the state scene 3 handed over.

/** How close the camera comes to the wrist: only the arm and band fill the pane. */
const WRIST_ZOOM = 2.4;

/** The countdown push on the open phone: how far it grows, and where its top
 * edge settles. Landscape: the phone already fills the stage's height, so it
 * grows only as far as keeps its top 24 px under the frame and its foot
 * (about y 950, the nav bar under the dialog's barrier) above the caption
 * text. Vertical: its top stays just under the room strip and it grows
 * downward, its foot (about y 1516) above the captions. The dialog itself
 * sits far above either strip. */
const PUSH = {landscape: {k: 1.08, top: 36}, vertical: {k: 1.11, top: -20}};

const clamp01 = (value: number) => Math.min(1, Math.max(0, value));
const lerpXY = (a: XY, b: XY, t: number): XY => [lerp(a[0], b[0], t), lerp(a[1], b[1], t)];
const lerpBox = (a: PaneBox, b: PaneBox, t: number): PaneBox => ({
  x: lerp(a.x, b.x, t),
  y: lerp(a.y, b.y, t),
  w: lerp(a.w, b.w, t),
  h: lerp(a.h, b.h, t),
  s: lerp(a.s, b.s, t),
  focus: lerpXY(a.focus, b.focus, t),
});

export const S04Fall: React.FC<{timing?: SceneTiming}> = ({timing = PLANNED.scenes.fall}) => {
  const frame = useCurrentFrame();
  const {fps, width, height, durationInFrames} = useVideoConfig();
  const stage = useStage();
  const v = stage.vertical;
  const s = (seconds: number) => Math.round(seconds * fps);
  const b = timing.beats;
  const end = Math.min(timing.duration, durationInFrames);

  // ---- Two phones share the stage from "If you can't, MediWrist calls
  // their phone" until the parent answers: the open phone moves aside, the
  // closed one slides into its place, the room steps back to make room.
  // The open phone waits a moment as the closed one leaves, so they never touch.
  const pair = tween(frame, b.pairIn, s(1.0), EASE.glide) * (1 - tween(frame, b.pairOut + s(0.1), s(0.9), EASE.glide));

  // ---- The room. The camera closes in on the wrist before the band turns
  // red, holds there through the countdown, and pulls back to the whole room
  // once the call goes out, so the parent is seen picking up, calm and well.
  const box = lerpBox(stage.room, stage.roomSmall, pair);
  const near = tween(frame, b.closeIn, Math.max(1, b.red - b.closeIn) + s(0.3), EASE.glide) * (1 - tween(frame, b.roomOut, s(1.2), EASE.glide));
  // Zoom grows geometrically, so the push in (and out) moves at an even pace.
  const zoom = Math.pow(WRIST_ZOOM, near);
  // Closed in on the forearm and band, framed below the shoulder line.
  const focus = lerpXY(box.focus, [bandAt(0)[0] - 10, bandAt(0)[1] + 40], near);
  const alarm = tween(frame, b.red, s(0.35)) * (1 - tween(frame, b.cleared, s(0.4), EASE.glide));
  const ringing = tween(frame, b.ring, s(0.3)) * (1 - tween(frame, b.answered, s(0.2)));
  const lift = tween(frame, b.answer, Math.max(1, b.answered - b.answer), EASE.glide) * (1 - tween(frame, b.lower, s(0.6), EASE.glide));

  // ---- The open phone (A): from beside the room to the left of the pair,
  // and back.
  const placeA = lerpPlace(stage.phone, stage.pairOpen, pair);
  const sizeA = phoneSize(placeA.s);
  // The push, so the dialog reads large while it counts: in from the siren,
  // released as the pair forms.
  const push = v ? PUSH.vertical : PUSH.landscape;
  const pushTop = v ? stage.phone.y + push.top : push.top;
  const pushed = tween(frame, b.siren + s(0.15), s(2.0), EASE.glide) * (1 - tween(frame, b.pairIn - s(0.3), s(0.8), EASE.glide));
  const k = lerp(1, push.k, pushed);
  const originA: XY = [placeA.x + sizeA.width / 2, (push.k * stage.phone.y - pushTop) / (push.k - 1)];
  // It breathes while it holds and is still at both cuts; it buzzes as the
  // fall comes in.
  const hold = tween(frame, 0, s(1.2), EASE.glide) * (1 - tween(frame, end - s(1.6), s(1.4), EASE.glide));
  const dyA = breathe(frame, fps, 3, 7) * hold;
  const dxA = buzz(frame, fps, b.wake);
  const onA = ([x, y]: XY): Pt => [originA[0] + (x - originA[0]) * k + dxA, originA[1] + (y - originA[1]) * k + dyA];

  // ---- The closed phone (B): slides in from the right in step with A (so
  // the two never touch), and leaves faster than it came.
  const bIn = tween(frame, b.pairIn, s(1.0), EASE.glide);
  const bOut = tween(frame, b.pairOut - s(0.2), s(0.45));
  const offRight = width + 24;
  const placeB: Place = {...stage.pairClosed, x: lerp(lerp(offRight, stage.pairClosed.x, bIn), offRight, bOut)};
  // The pair breathes as one, so the two stand level.
  const dyB = dyA;
  const showB = bIn > 0 && bOut < 1;

  // Labels fade and rise in a moment after the phones begin to move; A's
  // fades as the pair parts, B's leaves with its phone.
  const labelA = tween(frame, b.pairIn + s(0.3), s(0.5)) * leave(frame, b.pairOut, s(0.3));
  const labelB = tween(frame, b.pairIn + s(0.3) + 4, s(0.5));

  // ---- The line: it leaves the band exactly, wherever the camera and the
  // arm take it, and enters the open phone wherever that phone is.
  const from = roomPoint(box, bandAt(lift), zoom, focus) as Pt;
  const into = onA(phoneEdge(placeA, 330, v ? 'top' : 'left'));
  // Vertical: the heartbeat stays where the resting band puts it, so when the
  // parent lifts their phone only the lead from the wrist follows the arm.
  const rest = roomPoint(box, bandAt(0), zoom, focus) as Pt;
  const points = v ? signalRoute(from, into, stage.beat, true, [rest[0] + 30, rest[1] + 52]) : beatRoute(from, into, stage.beat, restBeat(stage));

  // It turns red with the band, and back to cyan when the fall is cleared.
  const red = tween(frame, b.red + s(0.1), s(0.5), EASE.glide) * (1 - tween(frame, b.cleared + s(0.05), s(0.5), EASE.glide));
  // A pulse runs down the red line to the phone as scene 3's readings did,
  // over the same 1.3 s, reaching it as the phone wakes.
  const travel = s(1.3);
  const pulseFrom = b.wake - travel;
  const pulse = frame > pulseFrom && frame < b.wake ? tween(frame, pulseFrom, travel, EASE.glide) : 0;

  // ---- The countdown: real seconds from 15, then its last three.
  const run = Math.max(0, frame - b.countdown) / fps;
  const runLast = Math.max(0, frame - b.last) / fps;
  const real = {seconds: Math.max(0, FALL.countdown - Math.floor(run)), fraction: clamp01((FALL.countdown - run) / FALL.countdown)};
  const last = {seconds: Math.max(0, FALL.lastSeconds - Math.floor(runLast)), fraction: clamp01((FALL.lastSeconds - runLast) / FALL.countdown)};
  const calling = frame >= b.zero;
  // The phone's own call screen, on both phones; connected when the parent answers.
  const call = tween(frame, b.callScreen, s(0.25), EASE.glide);
  const countdown =
    frame >= b.wake && call < 1
      ? {
          shown: tween(frame, b.wake, s(0.2)),
          real,
          last,
          dissolve: tween(frame, b.skip, Math.max(1, b.last - b.skip), EASE.glide),
          calling,
          spin: (Math.max(0, frame - b.zero) / fps) * 300,
        }
      : null;
  const answered = tween(frame, b.answered, s(0.25));
  const callSeconds = Math.floor(Math.max(0, frame - b.answered) / fps);
  // The call over, the caregiver is back in the app, still in its fall state.
  const backInApp = tween(frame, b.app, s(0.3), EASE.glide);
  // Vitals: its fall state as the phone wakes; clear again once marked safe,
  // the ring redrawing clockwise.
  const fall = tween(frame, b.wake, s(0.32), EASE.glide) * (1 - tween(frame, b.cleared, s(0.32), EASE.glide));
  const ringDrawn = frame < b.cleared ? 1 : tween(frame, b.cleared, s(0.32));
  const safeDown = tween(frame, b.press, 3) * (1 - tween(frame, b.press + 3, 5, EASE.glide));

  return (
    <AbsoluteFill>
      <Ground />
      <RoomPane box={box} zoom={zoom} focus={focus}>
        <LivingRoom alarm={alarm} alarmColor={TEAL.danger} ringing={ringing} lift={lift} />
        <AlarmRings start={b.red} color={TEAL.danger} />
      </RoomPane>

      {red < 1 ? (
        <AbsoluteFill style={{opacity: 1 - red}}>
          <Signal points={points} draw={1} width={width} height={height} />
        </AbsoluteFill>
      ) : null}
      {red > 0 ? (
        <AbsoluteFill style={{opacity: red}}>
          <Signal points={points} draw={1} color={TEAL.danger} width={width} height={height} />
          <Pulse points={points} t={pulse} color={mix(TEAL.danger, TEAL.face, 0.4)} width={width} height={height} />
        </AbsoluteFill>
      ) : null}

      {showB ? (
        <AbsoluteFill style={{translate: `0px ${dyB}px`}}>
          <PhoneAt place={placeB}>
            <ClosedPhone
              seconds={frame < b.last ? real.seconds : last.seconds}
              calling={calling}
              call={call}
              answered={answered}
              callSeconds={callSeconds}
            />
          </PhoneAt>
          {labelB > 0 ? (
            <PhoneLabel place={placeB} size={stage.label.size} gap={stage.label.gap} style={{opacity: labelB, translate: `0px ${(1 - labelB) * 14}px`}}>
              App closed
            </PhoneLabel>
          ) : null}
        </AbsoluteFill>
      ) : null}

      <AbsoluteFill style={{transformOrigin: `${originA[0]}px ${originA[1]}px`, scale: String(k), translate: `${dxA}px ${dyA}px`}}>
        <PhoneAt place={placeA}>
          <OpenPhone
            fall={fall}
            ringDrawn={ringDrawn}
            safeDown={safeDown}
            countdown={countdown}
            call={call * (1 - backInApp)}
            answered={answered}
            callSeconds={callSeconds}
          />
        </PhoneAt>
        {labelA > 0 ? (
          <PhoneLabel place={placeA} size={stage.label.size} gap={stage.label.gap} style={{opacity: labelA, translate: `0px ${(1 - labelA) * 14}px`}}>
            App open
          </PhoneLabel>
        ) : null}
      </AbsoluteFill>

      <Captions chunks={oneAtATime(timing.chunks)} />
    </AbsoluteFill>
  );
};

import React from 'react';
import {AbsoluteFill, useCurrentFrame, useVideoConfig} from 'remotion';
import {breathe, lerp, tween} from '../components/anim';
import {type Cam, camAt, camPoint, camShot, camStyle, lerpCam, REST, shotAnchor} from '../components/Camera';
import {Captions} from '../components/Caption';
import {Ground} from '../components/Ground';
import {cubic, type Pt, signalRoute} from '../components/path';
import {PhoneAt, phoneEdge, PhoneLabel, RoomPane, roomPoint} from '../components/Stage';
import {FALL} from '../constants';
import '../fonts';
import {bandAt, LivingRoom, ROOM_H, ROOM_W} from '../illustration/LivingRoom';
import {phoneSize} from '../illustration/Phone';
import {alarmShake, PulseRings} from '../illustration/Rings';
import {Signal} from '../illustration/Signal';
import {Workplace} from '../illustration/Workplace';
import {type Place, useStage, type XY} from '../layout';
import {ALARM_RED, EASE, inkAt, lineAt, mix, TEAL} from '../theme';
import {PLANNED, type SceneTiming} from '../timeline';
import {Pulse} from './S04Fall/Pulse';
import {beatRoute, restBeat} from './S04Fall/route';
import {ClosedPhone, OpenPhone} from './S04Fall/Screens';

// Scene 4, "When it matters": the hero, told in hard cuts.
//
// 1. Cut in from the calm of "All clear" to the parent's wrist on the dark
//    ground: the band already red, red rings pulsing out of it, the red line
//    carrying a pulse away toward the caregiver. The fall itself is never
//    shown.
// 2. Cut to the phone alone: Fall Detected, the countdown at 15. The siren is
//    shown, not captioned: red rings leave the phone and it shakes in bursts.
//    The camera pushes in slowly on the countdown ring under the headline.
// 3. Cut away to the caregiver at her desk: the phone buzzing beside her
//    hand, she picks it up. The countdown runs on unseen, so no number is
//    ever seen to jump.
// 4. Back on her screen at 3, 2, 1, then "Calling…". The camera pulls back
//    to two phones, app open and app closed, both calling.
// 5. Cut to the parent's room: their phone rings and they answer, calm.
// 6. Cut to the caregiver's app, close in on the fall status panel; "Mark as
//    safe" sinks, the ring redraws green, and the ground brightens back to
//    light Teal as the camera eases out to the room and the cyan line: the
//    state scene 5 starts from.

/** How close the camera comes to the wrist: only the arm and band fill the pane. */
const WRIST_ZOOM = 2.4;

const clamp01 = (value: number) => Math.min(1, Math.max(0, value));

export const S04Fall: React.FC<{timing?: SceneTiming}> = ({timing = PLANNED.scenes.fall}) => {
  const frame = useCurrentFrame();
  const {fps, width, height} = useVideoConfig();
  const stage = useStage();
  const v = stage.vertical;
  const s = (seconds: number) => Math.round(seconds * fps);
  const b = timing.beats;
  // The rooms run on the film's clock (FilmTime); the alarm is given to
  // them in film frames.
  const film = (sceneFrame: number) => timing.from + sceneFrame;

  type Cut = 'wrist' | 'phone' | 'cutaway' | 'room' | 'app';
  const cut: Cut = frame < b.alarm ? 'wrist' : frame < b.away ? 'phone' : frame < b.back ? 'cutaway' : frame < b.room ? 'phone' : frame < b.app ? 'room' : 'app';

  // ---- The colour arc: dark through the fall, light again once it's clear.
  const light = tween(frame, b.cleared, s(1.2), EASE.glide);
  const siren = {from: b.alarm, to: b.zero};
  const ringPeriod = s(0.6);

  // ---- The countdown: real seconds from 15 until the cutaway, then its last
  // seconds once we're back on her screen.
  const run = Math.max(0, frame - b.alarm) / fps;
  const runLast = Math.max(0, frame - b.back) / fps;
  const calling = frame >= b.zero;
  const countdown =
    frame < b.back
      ? {seconds: Math.max(0, FALL.countdown - Math.floor(run)), fraction: clamp01((FALL.countdown - run) / FALL.countdown), calling: false, spin: 0}
      : {
          seconds: Math.max(0, FALL.lastSeconds - Math.floor(runLast)),
          fraction: clamp01((FALL.lastSeconds - runLast) / FALL.countdown),
          calling,
          spin: (Math.max(0, frame - b.zero) / fps) * 300,
        };

  // ---- The open phone (A) is always drawn at stage.phone; a camera shows
  // it alone in the middle, close in on its ring, beside the closed phone,
  // beside the room, or close in on the fall status panel.
  const base = stage.phone;
  const ring = stage.shots.ring;
  const panel = stage.shots.fallPanel;
  const centreCam = camAt(base, stage.phoneCenter);
  const ringCam = camShot(base, ring);
  const pairCam = camAt(base, stage.pairOpen);
  const panelCam = camShot(base, panel);
  let cam: Cam = REST;
  let tilt = 0;
  if (cut === 'phone' && frame < b.away) {
    cam = lerpCam(centreCam, ringCam, tween(frame, b.push, s(2.2), EASE.glide), shotAnchor(base, ring));
  } else if (cut === 'phone') {
    // Back on her screen: in her hand, a little tilted, then the pull back
    // to the pair once the call goes out.
    const out = tween(frame, b.pairIn, s(0.9), EASE.glide);
    cam = lerpCam(ringCam, pairCam, out, shotAnchor(base, ring));
    tilt = -2 * (1 - out);
  } else if (cut === 'app') {
    // A slow push on the fall status panel, then the ease out to the room
    // once it's clear.
    const pushIn = lerpCam(REST, panelCam, 0.62 + 0.38 * tween(frame, b.app, s(2.4), EASE.glide), shotAnchor(base, panel));
    cam = lerpCam(pushIn, REST, tween(frame, b.cleared + s(0.25), s(1.0), EASE.glide), shotAnchor(base, panel));
  }
  const handSway = cut === 'phone' && frame >= b.back ? breathe(frame, fps, 3, 3.4) * (1 - tween(frame, b.pairIn, s(0.6))) : 0;
  const shake = alarmShake(frame, fps, siren.from, siren.to, frame < b.push ? 5 : 3);
  const phoneBox = phoneSize(base.s);
  const phoneCentre: XY = [base.x + phoneBox.width / 2, base.y + phoneBox.height / 2];
  const [cx, cy] = camPoint(cam, phoneCentre);

  // The screen: Vitals in its fall state from the alarm, the dialog over it,
  // then the call; back in the app, clear again once marked safe.
  const call = cut === 'phone' ? tween(frame, b.zero + s(0.5), s(0.25), EASE.glide) : cut === 'room' ? 1 : 0;
  const answered = tween(frame, b.answered, s(0.25));
  const callSeconds = Math.floor(Math.max(0, frame - b.answered) / fps);
  const fall = 1 - tween(frame, b.cleared, s(0.32), EASE.glide);
  const ringDrawn = frame < b.cleared ? 1 : tween(frame, b.cleared, s(0.32));
  const safeDown = tween(frame, b.press, 3) * (1 - tween(frame, b.press + 3, 5, EASE.glide));

  // ---- The closed phone (B): slides in from the right as the camera pulls
  // back, and leaves with the cut to the room.
  const bIn = tween(frame, b.pairIn, s(1.0), EASE.glide);
  const placeB: Place = {...stage.pairClosed, x: lerp(width + 24, stage.pairClosed.x, bIn)};
  const showPair = cut === 'phone' && frame >= b.pairIn;
  const labels = tween(frame, b.pairIn + s(0.4), s(0.5));

  // ---- The parent's room: close on the wrist for the cut in; the whole
  // room when the call reaches them; back again as the scene settles.
  // The room comes back once "mark them as safe" has left the screen.
  const safeWords = timing.chunks.find((chunk) => chunk.id === '04e');
  const roomBack = cut === 'app' ? tween(frame, Math.max(b.cleared + s(0.35), safeWords ? safeWords.to : 0), s(0.8), EASE.glide) : 1;
  const lift = tween(frame, b.answer, Math.max(1, b.answered - b.answer), EASE.glide);
  const ringing = tween(frame, b.ring, s(0.3)) * (1 - tween(frame, b.answered, s(0.2)));
  const alarm = 1 - tween(frame, b.cleared, s(0.4), EASE.glide);
  const wristFocus: XY = [bandAt(0)[0] - 10, bandAt(0)[1] + 40];

  // ---- The line: red from the band through the fall, back to the ground's
  // line colour once it's clear.
  const red = 1 - tween(frame, b.cleared + s(0.05), s(0.5), EASE.glide);
  const lineColour = mix(lineAt(light), TEAL.danger, red);
  let points: Pt[] = [];
  if (cut === 'wrist') {
    const from = roomPoint(stage.wrist, bandAt(0), WRIST_ZOOM, wristFocus) as Pt;
    // Vertical: the close-up fills the pane, so the line leaves the band as a
    // plain curve out of the right edge, with no heartbeat over the hand.
    const exit: Pt = [width + 60, stage.wrist.y + stage.wrist.h * 0.72];
    points = v ? [from, ...cubic(from, [from[0] + 90, from[1] + 10], [exit[0] - 160, exit[1]], exit)] : beatRoute(from, [width + 60, restBeat(stage)[1]], stage.beat, restBeat(stage));
  } else if (cut === 'room' || (cut === 'app' && roomBack > 0)) {
    const from = roomPoint(stage.room, bandAt(cut === 'room' ? lift : 0)) as Pt;
    const into = camPoint(cam, phoneEdge(base, 330, v ? 'top' : 'left'));
    const rest = roomPoint(stage.room, bandAt(0)) as Pt;
    points = v ? signalRoute(from, into as Pt, stage.beat, true, [rest[0] + 30, rest[1] + 52]) : beatRoute(from, into as Pt, stage.beat, restBeat(stage));
  }
  // The alarm's pulse runs off toward the caregiver just before the cut.
  const pulse = cut === 'wrist' ? tween(frame, b.alarm - s(1.3), s(1.3), EASE.glide) : 0;

  const phoneShown = cut === 'phone' || cut === 'room' || cut === 'app';

  return (
    <AbsoluteFill>
      <Ground light={light} />

      {cut === 'wrist' ? (
        <RoomPane box={stage.wrist} zoom={WRIST_ZOOM} focus={wristFocus}>
          <LivingRoom alarm={1} alarmColor={TEAL.danger} />
          <svg width={ROOM_W} height={ROOM_H} viewBox={`0 0 ${ROOM_W} ${ROOM_H}`} style={{position: 'absolute', inset: 0}}>
            {/* Already pulsing at the cut: the first rings started before it. */}
            <PulseRings
              frame={frame}
              at={[bandAt(0)[0], bandAt(0)[1] + 20]}
              from={-s(1.2)}
              to={b.alarm}
              r0={22}
              r1={100}
              color={ALARM_RED}
              period={ringPeriod}
              life={s(1.5)}
              width={[6, 2]}
            />
          </svg>
        </RoomPane>
      ) : null}

      {cut === 'cutaway' ? (
        <RoomPane box={stage.workBig} zoom={1 + 0.05 * tween(frame, b.away, b.back - b.away)}>
          <Workplace
            headTurn={26 * tween(frame, b.away, s(0.45), EASE.glide)}
            alarm={{from: film(siren.from), to: film(siren.to)}}
            pick={tween(frame, b.away + s(0.35), s(1.4), EASE.glide)}
          />
        </RoomPane>
      ) : null}

      {cut === 'room' || (cut === 'app' && roomBack > 0) ? (
        <RoomPane box={stage.room} style={{opacity: roomBack}}>
          <LivingRoom alarm={alarm} alarmColor={TEAL.danger} ringing={cut === 'room' ? ringing : 0} lift={cut === 'room' ? lift : 0} />
        </RoomPane>
      ) : null}

      {points.length > 0 ? (
        <AbsoluteFill style={{opacity: cut === 'app' ? roomBack : 1}}>
          <Signal points={points} draw={1} color={lineColour} width={width} height={height} />
          <Pulse points={points} t={pulse} color={mix(TEAL.danger, TEAL.face, 0.4)} width={width} height={height} />
        </AbsoluteFill>
      ) : null}

      {/* The siren, seen: red rings leaving the phone while it sounds. */}
      {cut === 'phone' && frame < siren.to + s(1.4) ? (
        <svg width={width} height={height} style={{position: 'absolute', inset: 0}}>
          <PulseRings
            frame={frame}
            at={[cx + shake, cy]}
            from={siren.from}
            to={siren.to}
            r0={(phoneBox.width / 2) * cam.k + 10}
            r1={(phoneBox.width / 2) * cam.k + (v ? 380 : 400)}
            color={ALARM_RED}
            period={ringPeriod}
            life={s(1.8)}
            width={[10, 3]}
            // Quieter once the camera is close in, behind the words.
            opacity={1 - 0.6 * tween(frame, b.push, s(1.2))}
          />
        </svg>
      ) : null}

      {showPair ? (
        <AbsoluteFill>
          <PhoneAt place={placeB}>
            <ClosedPhone call={tween(frame, b.pairIn + s(2.2), s(0.25), EASE.glide)} />
          </PhoneAt>
          <PhoneLabel place={placeB} size={stage.label.size} gap={stage.label.gap} color={inkAt(light)} style={{opacity: labels, translate: `0px ${(1 - labels) * 14}px`}}>
            App closed
          </PhoneLabel>
          <PhoneLabel place={stage.pairOpen} size={stage.label.size} gap={stage.label.gap} color={inkAt(light)} style={{opacity: labels, translate: `0px ${(1 - labels) * 14}px`}}>
            App open
          </PhoneLabel>
        </AbsoluteFill>
      ) : null}

      {phoneShown ? (
        <div style={camStyle(cam, {dx: shake, dy: handSway})}>
          <div style={{position: 'absolute', inset: 0, rotate: `${tilt}deg`, transformOrigin: `${phoneCentre[0]}px ${phoneCentre[1]}px`}}>
            <PhoneAt place={base}>
              <OpenPhone
                fall={cut === 'phone' || cut === 'room' ? 1 : fall}
                ringDrawn={ringDrawn}
                safeDown={safeDown}
                countdown={cut === 'phone' ? countdown : null}
                call={call}
                answered={cut === 'room' ? answered : 0}
                callSeconds={callSeconds}
              />
            </PhoneAt>
          </div>
        </div>
      ) : null}

      <Captions chunks={timing.chunks} light={light} place={(chunk) => (chunk.show === 'headline' || chunk.id === '04c' || chunk.id === '04e' ? 'side' : 'bottom')} />
    </AbsoluteFill>
  );
};

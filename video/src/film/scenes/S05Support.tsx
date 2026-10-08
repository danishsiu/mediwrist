import React from 'react';
import {AbsoluteFill, useCurrentFrame, useVideoConfig} from 'remotion';
import {DeviceScreen} from '../app/DeviceScreen';
import {TrendsScreen} from '../app/TrendsScreen';
import {VitalsScreen} from '../app/VitalsScreen';
import {breathe, lerp, tween} from '../components/anim';
import {Captions} from '../components/Caption';
import {Ground} from '../components/Ground';
import {type Pt, signalRoute} from '../components/path';
import {PhoneAt, phoneEdge, RoomPane, roomPoint} from '../components/Stage';
import '../fonts';
import {bandAt, LivingRoom} from '../illustration/LivingRoom';
import {PHONE, phoneSize} from '../illustration/Phone';
import {Signal} from '../illustration/Signal';
import {type Place, useStage, type XY} from '../layout';
import {PLANNED, type SceneTiming} from '../timeline';
import {EASE, TEAL} from '../theme';
import {AlertsArriving} from './S05Support/AlertsArriving';
import {TAB, TabSwitch} from './S05Support/TabSwitch';

// Scene 5, "More reassurance": "See how their readings have been. Get an
// alert if one leaves its safe range."
//
// The calm after the fall. The room stays as it was (the parent at rest),
// the cyan line keeps carrying readings, and the caregiver's phone moves
// through the app's other tabs the way the app changes them: Trends, the
// chart drawing itself from the left; Alerts, where the two open alerts
// arrive; then Device, its battery ring filling. The phone leans in a
// little while the tabs change (the same grammar as scene 3's lean) and
// settles back, still, for scene 6, which takes it from stage.phone on
// Device with the room at stage.room.

/** How far the phone leans in, and where it grows from, so it stays on the
 * stage and clear of the captions. A lean, gentler than scene 3's, since
 * it holds for the whole scene. */
const lean = (place: Place, vertical: boolean) => {
  const {width, height} = phoneSize(place.s);
  // Landscape: the phone is already nearly the frame's height, so it leans
  // only a little, its top settling 32 px from the frame's top and its lip
  // ending above y 900 (the caption line), breath included. Vertical: it
  // stays just under the room strip and grows downward, with room to spare.
  const k = vertical ? 1.06 : 1.028;
  const top = vertical ? place.y - 10 : 32;
  const oy = (k * place.y - top) / (k - 1);
  const ox = place.x + width / 2;
  return {k, origin: [ox, oy] as XY, bottom: oy + (place.y + height + PHONE.lipDepth - oy) * k};
};

export const S05Support: React.FC<{timing?: SceneTiming}> = ({timing = PLANNED.scenes.support}) => {
  const frame = useCurrentFrame();
  const {fps, width, height, durationInFrames} = useVideoConfig();
  const stage = useStage();
  const s = (seconds: number) => Math.round(seconds * fps);
  const b = timing.beats;
  const end = Math.min(timing.duration, durationInFrames);

  // Tabs: from Vitals, where scene 4 left it, to Trends a moment in; to
  // Alerts on "Get an alert"; to Device after the line.
  const toTrends = b.trends + s(0.2);
  const changes = [
    {at: toTrends, to: TAB.trends},
    {at: b.alerts, to: TAB.alerts},
    {at: b.device, to: TAB.device},
  ];
  const drawn = tween(frame, toTrends + s(0.15), s(1.6), EASE.glide);
  // The "No Open Alerts" line fades first, in place and faster than the
  // alert comes; then the list opens for the alert, unhurried, and the
  // alert fades and rises into it once the space is about half open, so
  // the opening edge only ever cuts through what is still nearly clear.
  // The second follows the same way.
  const cleared = tween(frame, b.alertArrives, s(0.17), EASE.glide);
  const firstAt = b.alertArrives + s(0.17);
  const secondAt = firstAt + s(0.6);
  const opening = s(0.65);
  const settling = s(0.23);
  const opened: [number, number] = [tween(frame, firstAt, opening, EASE.glide), tween(frame, secondAt, opening, EASE.glide)];
  const shown: [number, number] = [
    tween(frame, firstAt + settling, s(0.45), EASE.glide),
    tween(frame, secondAt + settling, s(0.45), EASE.glide),
  ];
  const fill = tween(frame, b.device + s(0.15), s(1.1));

  const page = (index: number) => {
    if (index === TAB.trends) return <TrendsScreen p={TEAL} drawn={drawn} />;
    if (index === TAB.alerts) return <AlertsArriving p={TEAL} cleared={cleared} open={opened} shown={shown} />;
    if (index === TAB.device) return <DeviceScreen p={TEAL} fill={fill} />;
    return <VitalsScreen p={TEAL} state="clear" />;
  };

  // The lean: in slowly over the three tabs, back once the battery has
  // filled, at rest before the cut.
  const leanIn = tween(frame, toTrends, b.device - toTrends, EASE.glide);
  const backFrom = Math.min(Math.max(b.device + s(1.0), end - s(1.4)), end - s(0.8));
  const leanOut = tween(frame, backFrom, end - s(0.15) - backFrom, EASE.glide);
  const {k: kMax, origin} = lean(stage.phone, stage.vertical);
  const k = lerp(1, kMax, leanIn * (1 - leanOut));
  // The phone breathes while it holds, and is still at both cuts.
  const hold = tween(frame, 0, s(1.2), EASE.glide) * (1 - tween(frame, end - s(1.6), s(1.4), EASE.glide));
  const dy = breathe(frame, fps, stage.vertical ? 3 : 2, 7) * hold;
  const onPhone = ([x, y]: XY): Pt => [origin[0] + (x - origin[0]) * k, origin[1] + (y - origin[1]) * k + dy];

  // The line leaves the band and enters the phone where scenes 3, 4 and 6
  // have it; its heartbeat stays put and only its last stretch follows the
  // phone as it leans and breathes.
  const from = roomPoint(stage.room, bandAt(0)) as Pt;
  const restEdge = phoneEdge(stage.phone, 330, stage.vertical ? 'top' : 'left') as Pt;
  const rest = signalRoute(from, restEdge, stage.beat, stage.vertical);
  const beatAt: Pt | undefined = rest.length > 26 ? rest[24] : undefined;
  const points = signalRoute(from, onPhone(restEdge), stage.beat, stage.vertical, beatAt);

  // Readings keep coming: a pulse of light every 2.2 s, one landing as the
  // first alert does. None starts mid-line or is cut off by the end.
  const travel = s(1.3);
  const every = s(2.2);
  const first = b.alertArrives - travel;
  const starts: number[] = [];
  for (let at = first - every * Math.floor((first - s(0.3)) / every); at + travel <= end - 2; at += every) starts.push(at);
  const pulses = starts.filter((at) => frame > at && frame < at + travel).map((at) => tween(frame, at, travel, EASE.glide));

  return (
    <AbsoluteFill>
      <Ground />
      <RoomPane box={stage.room}>
        <LivingRoom />
      </RoomPane>
      <Signal points={points} draw={1} pulses={pulses} width={width} height={height} />
      <div style={{position: 'absolute', inset: 0, transformOrigin: `${origin[0]}px ${origin[1]}px`, scale: String(k), translate: `0px ${dy}px`}}>
        <PhoneAt place={stage.phone}>
          <TabSwitch p={TEAL} frame={frame} fps={fps} first={TAB.vitals} changes={changes} page={page} />
        </PhoneAt>
      </div>
      <Captions chunks={timing.chunks} />
    </AbsoluteFill>
  );
};

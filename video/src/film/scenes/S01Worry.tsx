import React from 'react';
import {AbsoluteFill, interpolate, useCurrentFrame, useVideoConfig} from 'remotion';
import {tween} from '../components/anim';
import {Captions} from '../components/Caption';
import {Ground} from '../components/Ground';
import {RoomPane} from '../components/Stage';
import '../fonts';
import {LivingRoom} from '../illustration/LivingRoom';
import {Workplace} from '../illustration/Workplace';
import {useStage} from '../layout';
import {PLANNED, type SceneTiming} from '../timeline';
import {EASE} from '../theme';

// Scene 1, the hook: the film opens straight on the parent at home and the
// caregiver at work, the same afternoon (the same time on both clocks), with
// "Are they okay?" under them within the first half second. The caregiver
// stops typing and looks toward the phone on her desk; then "You can't be
// with them every minute." The camera closes in on both rooms very slowly.
// The logo comes after this, in scene 2, once the problem is set.
//
// The last frame is scene 2's first: both panes at their places with the
// camera at OUT.zoom, and the caregiver's head turned OUT.headTurn degrees.

/** Where the scene leaves things, for scene 2 to start from. The head turn
 * is large enough to read at full frame as a look down to the desk phone,
 * not a nod; scene 2 reads it from here, so the handover follows. */
export const S01_OUT = {zoom: 1.04, headTurn: 22} as const;

export const S01Worry: React.FC<{timing?: SceneTiming}> = ({timing = PLANNED.scenes.worry}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const stage = useStage();
  const s = (seconds: number) => Math.round(seconds * fps);
  const {beats, duration} = timing;

  // A push-in so slow it reads as attention, not movement; it arrives on the
  // scene's last frame, where scene 2 picks it up. The rooms are already in
  // place on the first frame.
  const zoom = interpolate(frame, [0, duration - 1], [1, S01_OUT.zoom], {
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
    easing: EASE.glide,
  });

  // The caregiver stops typing and looks toward the phone on her desk.
  const headTurn = S01_OUT.headTurn * tween(frame, beats.turn, s(1.4), EASE.glide);

  return (
    <AbsoluteFill>
      <Ground />
      <RoomPane box={stage.home} zoom={zoom}>
        <LivingRoom />
      </RoomPane>
      <RoomPane box={stage.work} zoom={zoom}>
        <Workplace headTurn={headTurn} />
      </RoomPane>
      <Captions chunks={timing.chunks} place={(chunk) => (chunk.show === 'headline' ? 'under' : 'bottom')} />
    </AbsoluteFill>
  );
};

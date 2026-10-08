import React from 'react';
import {AbsoluteFill, interpolate, useCurrentFrame, useVideoConfig} from 'remotion';
import {lerp, tween} from '../components/anim';
import {Captions} from '../components/Caption';
import {Ground} from '../components/Ground';
import {RoomPane} from '../components/Stage';
import '../fonts';
import {LivingRoom} from '../illustration/LivingRoom';
import {Workplace} from '../illustration/Workplace';
import {useStage} from '../layout';
import {type Chunk, PLANNED, type SceneTiming} from '../timeline';
import {EASE} from '../theme';

// Scene 1, the worry: the parent at home and the caregiver at work, the same
// afternoon (the same time on both clocks), with open ground between them.
// Both rooms rise in, the camera closes in on them very slowly, and on "are
// they okay?" the caregiver looks toward the phone on their desk.
//
// The last frame is scene 2's first: both panes at their places with the
// camera at OUT.zoom, and the caregiver's head turned OUT.headTurn degrees.

/** Where the scene leaves things, for scene 2 to start from. The head turn
 * is large enough to read at full frame as a look down to the desk phone,
 * not a nod; scene 2 reads it from here, so the handover follows. */
export const S01_OUT = {zoom: 1.04, headTurn: 22} as const;

// beats.turn is where the question's caption starts, "But you still wonder:
// are they okay?", about 1.5 s before the question itself. The turn belongs
// on the question, so it's placed at the break before it (the colon today),
// sharing out the spoken length by the same weights timeline.ts uses to share
// a line among its captions (a word each, +0.5 for a ':' or ',', +1.2 for the
// sentence end). The caption is found by its '?', not by its index, so a
// re-chunked line still works; without one it falls back to beats.turn. A
// dedicated "question" beat in timeline.ts would replace this.
const words = (text: string) => text.trim().split(/\s+/).filter(Boolean).length;
const pauseAfter = (text: string) => (/[.?!]$/.test(text.trim()) ? 1.2 : /[,:;]$/.test(text.trim()) ? 0.5 : 0);
const questionBreak = (text: string) => {
  const body = text.trimEnd().replace(/[?!.]+$/, '');
  return Math.max(...[':', ';', '—', '–', ',', '.', '?', '!'].map((mark) => body.lastIndexOf(mark)));
};
const questionAt = (timing: SceneTiming, fps: number) => {
  const {beats, chunks, lines} = timing;
  const ask = chunks.find((chunk) => chunk.text.includes('?'));
  if (!ask) return beats.turn;
  // The line the question is spoken in: the one whose span holds the caption.
  const line = Object.values(lines).find((cue) => cue && ask.from >= cue.from && ask.from < cue.from + cue.duration);
  if (!line) return beats.turn;
  // A caption that is only the question starts on it.
  const at = questionBreak(ask.text);
  if (at < 0) return ask.from;
  const lead = ask.text.slice(0, at + 1);
  const before = words(lead) + pauseAfter(lead);
  const rest = ask.text.slice(at + 1);
  const after = words(rest) + pauseAfter(rest);
  const spokenEnd = Math.min(line.from + line.duration, ask.to);
  // A touch early: she turns as the question forms, not after it.
  return Math.round(ask.from + ((spokenEnd - ask.from) * before) / (before + after) - 0.1 * fps);
};

/** The app's own words use the curly apostrophe; the script in constants.ts
 * still has straight ones (a shared change is requested). */
const curly = (chunks: Chunk[]): Chunk[] => chunks.map((chunk) => ({...chunk, text: chunk.text.replace(/'/g, '’')}));

/** How far the home pane is already in on the film's first frame, so a
 * poster or thumbnail taken there hints at the room, not bare ground. */
const FIRST_FRAME_HINT = 0.15;

export const S01Worry: React.FC<{timing?: SceneTiming}> = ({timing = PLANNED.scenes.worry}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const stage = useStage();
  const s = (seconds: number) => Math.round(seconds * fps);
  const {beats, duration} = timing;

  // Each room fades up, rises and settles; the caregiver's a moment later.
  const homeIn = lerp(beats.home <= 0 ? FIRST_FRAME_HINT : 0, 1, tween(frame, beats.home, s(0.9)));
  const workIn = tween(frame, beats.work, s(0.9));

  // A push-in so slow it reads as attention, not movement; it arrives on the
  // scene's last frame, where scene 2 picks it up.
  const zoom = interpolate(frame, [0, duration - 1], [1, S01_OUT.zoom], {
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
    easing: EASE.glide,
  });

  // "are they okay?": the caregiver stops typing and looks toward the phone.
  const headTurn = S01_OUT.headTurn * tween(frame, questionAt(timing, fps), s(1.4), EASE.glide);

  return (
    <AbsoluteFill>
      <Ground />
      <RoomPane box={stage.home} zoom={zoom} enter={homeIn}>
        <LivingRoom />
      </RoomPane>
      <RoomPane box={stage.work} zoom={zoom} enter={workIn}>
        <Workplace headTurn={headTurn} />
      </RoomPane>
      <Captions chunks={curly(timing.chunks)} />
    </AbsoluteFill>
  );
};

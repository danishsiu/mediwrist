import React from 'react';
import {AbsoluteFill, useCurrentFrame, useVideoConfig} from 'remotion';
import {VitalsScreen} from '../app/VitalsScreen';
import {breathe, lerp, tween} from '../components/anim';
import {Captions} from '../components/Caption';
import {Ground} from '../components/Ground';
import {LogoWrite} from '../components/LogoWrite';
import {LOGO} from '../constants';
import {phoneEdge, RoomPane, roomPoint} from '../components/Stage';
import '../fonts';
import {bandAt, LivingRoom, ROOM_H, ROOM_W} from '../illustration/LivingRoom';
import {Phone, PHONE, phoneSize} from '../illustration/Phone';
import {Signal} from '../illustration/Signal';
import {WORK_PHONE, Workplace} from '../illustration/Workplace';
import {type PaneBox, type Place, useStage, type XY} from '../layout';
import {PLANNED, type SceneTiming} from '../timeline';
import {BRAND, EASE, FILM, FONT, TEAL} from '../theme';
import {S01_OUT} from './S01Worry';
import {meetRoute} from './S02Meet/route';
import {MeetTags, type TagRun} from './S02Meet/Tags';

// Scene 2, "Meet MediWrist": now that the problem is set, the rooms dim and
// the logo writes itself in over them, as the app's launch does, with
// "MediWrist" rising under it; both lift away and the rooms come back. Then
// the band on the parent's wrist lights, the room closes in on it, the
// caregiver's phone rises off the desk with the app on it, and the band's
// readings run along the cyan line into the phone, where scene 3 takes over.

const LOGO_ASPECT = 841 / 490;

/** Scene 1 ends with both panes pushed in this far, and the caregiver
 * looking at the desk phone. */
const S01_ZOOM = S01_OUT.zoom;
const S01_HEAD_TURN = S01_OUT.headTurn;
/** How close the camera gets to the wrist on "They wear the wristband".
 * The vertical strip is short and already shows the room larger, so it
 * closes in less: the parent's whole head and the band both stay in it. */
const WRIST_ZOOM = {landscape: 1.6, vertical: 1.16};
/** Room units the shot looks above the band, so the parent's whole head
 * stays inside the pane as well as the wrist. */
const WRIST_LOOK_UP = {landscape: 40, vertical: 85};
/** Where along the line the reading tags show. They fade out short of the
 * line's end, so no ghost pill ever sits half under the phone's edge, and in
 * the short vertical strip they start once clear of the wrist and band. */
const TAG_RUN: {landscape: TagRun; vertical: TagRun} = {
  landscape: {from: 0, fadeIn: 0.08, endClear: 95, fadeOut: 170},
  vertical: {from: 0.12, fadeIn: 0.08, endClear: 60, fadeOut: 120},
};

const lerpXY = (a: XY, b: XY, t: number): XY => [lerp(a[0], b[0], t), lerp(a[1], b[1], t)];

const lerpBox = (a: PaneBox, b: PaneBox, t: number): PaneBox => ({
  x: lerp(a.x, b.x, t),
  y: lerp(a.y, b.y, t),
  w: lerp(a.w, b.w, t),
  h: lerp(a.h, b.h, t),
  s: lerp(a.s, b.s, t),
  focus: lerpXY(a.focus, b.focus, t),
});

/** Two soft cyan rings leaving the band once, drawn in room coordinates so
 * the pane's camera carries them with the wrist. */
const BandRings: React.FC<{start: number}> = ({start}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const [x, y] = bandAt(0);
  return (
    <svg width={ROOM_W} height={ROOM_H} viewBox={`0 0 ${ROOM_W} ${ROOM_H}`} style={{position: 'absolute', inset: 0}}>
      {[0, 1].map((i) => {
        const from = start + i * Math.round(0.45 * fps);
        const length = Math.round(1.8 * fps);
        const t = tween(frame, from, length, EASE.glide);
        if (frame <= from || t >= 1) return null;
        // Fades in over its first few frames, then out as it widens.
        const fade = tween(frame, from, 4) * Math.pow(1 - t, 1.2);
        return <circle key={i} cx={x} cy={y + 20} r={lerp(22, 96, t)} fill="none" stroke={BRAND.rim} strokeWidth={lerp(5, 2.5, t)} opacity={fade * 0.85} />;
      })}
    </svg>
  );
};

export const S02Meet: React.FC<{timing?: SceneTiming}> = ({timing = PLANNED.scenes.meet}) => {
  const frame = useCurrentFrame();
  const {fps, width, height} = useVideoConfig();
  const stage = useStage();
  const s = (seconds: number) => Math.round(seconds * fps);
  const b = timing.beats;
  const last = timing.duration - 1;

  // The home pane: from scene 1's place to the room's, closing in on the
  // wrist, then easing back to the whole room as the readings flow.
  const toRoom = tween(frame, b.wrist, s(1.2), EASE.glide);
  const closeIn = tween(frame, b.wrist, s(1.2), EASE.glide);
  const pullBack = tween(frame, b.readings, s(1.1), EASE.glide);
  const box = lerpBox(stage.home, stage.room, toRoom);
  const zoom = lerp(lerp(S01_ZOOM, stage.vertical ? WRIST_ZOOM.vertical : WRIST_ZOOM.landscape, closeIn), 1, pullBack);
  const wristFocus: XY = [bandAt(0)[0], bandAt(0)[1] - (stage.vertical ? WRIST_LOOK_UP.vertical : WRIST_LOOK_UP.landscape)];
  const focus = lerpXY(lerpXY(stage.home.focus, wristFocus, closeIn), stage.room.focus, pullBack);

  // The work pane steps back while the wrist has the stage, then folds away
  // as its phone rises off the desk.
  const recede = tween(frame, b.wrist, s(0.6), EASE.glide);
  const fold = tween(frame, b.phone, s(0.45), EASE.leave);
  const work = stage.work;
  const workScale = lerp(1, 0.92, recede) * lerp(1, 0.82, fold);
  const workOpacity = lerp(1, 0.55, recede) * (1 - fold);

  // The caregiver's phone grows out of the one lying on the desk.
  const workCentre: XY = [work.x + work.w / 2, work.y + work.h / 2];
  const deskInPane = roomPoint(work, WORK_PHONE, S01_ZOOM);
  const desk: XY = lerpXY(workCentre, deskInPane, lerp(1, 0.92, recede));
  const rise = tween(frame, b.phone, s(1.1), EASE.glide);
  const shown = tween(frame, b.phone, s(0.15));
  const reveal = tween(frame, b.phone + s(0.15), s(0.55));
  // The ring draws while the screen fades up, so it's whole by the time the
  // phone settles: an empty track under "All Clear" isn't a state the app shows.
  const ringDrawn = tween(frame, b.phone + s(0.15), s(0.6));
  const size = phoneSize(stage.phone.s);
  // Breathes once settled; level with scene 3's first frame.
  const place: Place = {...stage.phone, y: stage.phone.y + breathe(frame - timing.duration, fps, 3, 7) * rise};
  const centre: XY = [place.x + size.width / 2, place.y + size.height / 2];
  const startScale = (44 * S01_ZOOM * work.s * 0.92) / size.width;

  // The line, recomputed every frame so it leaves the band exactly while the
  // camera moves.
  const band = roomPoint(box, bandAt(0), zoom, focus);
  const into = stage.vertical ? phoneEdge(place, 330, 'top') : phoneEdge(place);
  const points = meetRoute(stage, band, into);
  const drawFrom = b.readings + s(0.15);
  const drawLength = s(1.3);
  const draw = tween(frame, drawFrom, drawLength, EASE.glide);
  const hrTag = tween(frame, b.readings + s(0.5), s(1.5), EASE.glide);
  const spo2Tag = tween(frame, b.readings + s(1.2), s(1.5), EASE.glide);
  // The light pulse reaches the phone just before the cut to scene 3, and
  // never runs before the line is drawn.
  const pulseEnd = last - 2;
  const pulseFrom = Math.max(drawFrom + drawLength, pulseEnd - s(1.1));
  const pulse = tween(frame, pulseFrom, Math.max(s(0.5), pulseEnd - pulseFrom), EASE.glide);
  const tags = [
    {value: '72', unit: 'bpm', glyph: 'favoriteBorderRounded' as const, t: hrTag},
    {value: '98', unit: '%', glyph: 'waterDropOutlined' as const, t: spo2Tag},
  ].filter((tag) => tag.t > 0 && tag.t < 1);

  const tagRun = stage.vertical ? TAG_RUN.vertical : TAG_RUN.landscape;

  // The logo moment: the rooms dim, the logo writes in over them and the
  // name rises under it; both lift away (growing a little as they fade, as
  // CareLaunchSequence does) and the rooms come back up.
  const logoH = stage.logo.height;
  const logoW = logoH * LOGO_ASPECT;
  const gap = 22;
  const nameSize = stage.vertical ? 100 : 110;
  // The subtitle under the name says what MediWrist is; it follows the name
  // in by a few frames and leaves with it.
  const subSize = stage.vertical ? 44 : 48;
  const subGap = 14;
  const subIn = tween(frame, b.name + s(0.25), s(0.7));
  const top = Math.round((height - (logoH + gap + nameSize * 1.1 + subGap + subSize * 1.2)) / 2);
  const written = tween(frame, b.logo, s(LOGO.write), EASE.glide);
  const named = tween(frame, b.name, s(0.7));
  const lifted = tween(frame, b.lift, s(LOGO.lift), EASE.glide);
  const nameLeave = 1 - tween(frame, b.lift, s(0.35), EASE.glide);
  const dim = tween(frame, 0, s(0.45), EASE.glide) * (1 - tween(frame, b.lift + s(0.1), s(0.6), EASE.glide));

  return (
    <AbsoluteFill>
      <Ground />
      <AbsoluteFill style={{opacity: 1 - 0.78 * dim}}>
        {fold < 1 ? (
          <RoomPane box={work} zoom={S01_ZOOM} style={{opacity: workOpacity, scale: String(workScale), translate: '0px 0px'}}>
            {/* The rooms read the film's own clock (FilmTime), so their
                breath, clock and steam carry straight on from scene 1. */}
            <Workplace headTurn={S01_HEAD_TURN} phoneGone={tween(frame, b.phone, 3)} />
          </RoomPane>
        ) : null}
        <RoomPane box={box} zoom={zoom} focus={focus}>
          <LivingRoom />
          <BandRings start={b.band} />
        </RoomPane>
        <Signal points={points} draw={draw} pulses={pulse > 0 && pulse < 1 ? [pulse] : []} width={width} height={height} />
        <MeetTags points={points} tags={tags} run={tagRun} width={width} height={height} />
        {shown > 0 ? (
          <Phone
            scale={place.s}
            style={{
              left: place.x,
              top: place.y,
              opacity: shown,
              translate: `${(desk[0] - centre[0]) * (1 - rise)}px ${(desk[1] - centre[1]) * (1 - rise)}px`,
              scale: String(lerp(startScale, 1, rise)),
              transformOrigin: `${size.width / 2}px ${size.height / 2}px`,
            }}
          >
            <VitalsScreen p={TEAL} hr={72} spo2={98} ringDrawn={ringDrawn} />
            <div style={{position: 'absolute', inset: 0, background: PHONE.body, opacity: 1 - reveal}} />
          </Phone>
        ) : null}
      </AbsoluteFill>

      {lifted < 1 ? (
        <AbsoluteFill>
          <div style={{position: 'absolute', left: (width - logoW) / 2, top}}>
            <LogoWrite height={logoH} written={written} lift={lifted} />
          </div>
          <div
            style={{
              position: 'absolute',
              left: 0,
              right: 0,
              top: top + logoH + gap,
              textAlign: 'center',
              fontFamily: FONT.display,
              fontWeight: 600,
              fontSize: nameSize,
              lineHeight: 1.1,
              color: FILM.caption,
              opacity: named * nameLeave,
              translate: `0px ${(1 - named) * 26}px`,
              scale: String(1 + 0.14 * lifted),
              // Grows about the logo's centre, so it moves out with the logo.
              transformOrigin: `50% ${-(logoH / 2 + gap)}px`,
            }}
          >
            MediWrist
          </div>
          <div
            style={{
              position: 'absolute',
              left: 0,
              right: 0,
              top: top + logoH + gap + nameSize * 1.1 + subGap,
              textAlign: 'center',
              fontFamily: FONT.text,
              fontWeight: 500,
              fontSize: subSize,
              lineHeight: 1.2,
              letterSpacing: '0.04em',
              color: FILM.caption,
              opacity: 0.88 * subIn * nameLeave,
              translate: `0px ${(1 - subIn) * 20}px`,
              scale: String(1 + 0.14 * lifted),
              transformOrigin: `50% ${-(logoH / 2 + gap + nameSize * 1.1 + subGap)}px`,
            }}
          >
            Healthcare Management System
          </div>
        </AbsoluteFill>
      ) : null}

      <Captions chunks={timing.chunks} />
    </AbsoluteFill>
  );
};

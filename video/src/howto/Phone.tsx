import {Video} from '@remotion/media';
import React from 'react';
import {Easing, Freeze, Img, interpolate, Sequence, staticFile, useCurrentFrame, useVideoConfig} from 'remotion';
import {CLIP_BLUR, clipFile} from './clips';
import type {TargetRef} from './script';
import {SCREENS} from './screens.gen';
import {K, LAYOUT, PHONE, PHONE_SIZE, SCREEN_HEIGHT, TAP} from './theme';
import {type ChapterTiming, PACE, type ResolvedShot} from './timeline';

// The phone: the app's real screens (rendered from the Flutter code by
// test/_render/howto_render_test.dart), or the owner's recordings when
// present, on the right of the frame. The camera moves in on whatever is
// being explained; a tap is a soft Teal circle; something explained but not
// pressed gets a Teal outline. Tall pages scroll between the top bar and the
// navigation bar, as they do in the app.

type Rect = readonly [number, number, number, number];
type ScreenInfo = {height: number; bars?: {top: number; bottom: number}; targets: Record<string, Rect>};

const screenInfo = (name: string): ScreenInfo => {
  const info = (SCREENS as unknown as Record<string, ScreenInfo>)[name];
  if (!info) throw new Error(`No screen “${name}” in screens.gen.ts`);
  return info;
};

const clamp = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'} as const;
const glide = Easing.bezier(0.45, 0, 0.25, 1);
const settle = Easing.bezier(0.16, 1, 0.3, 1);

/** The screen on show at a frame: each shot's own, then any tap's or cut's
 * change within that shot. */
type ScreenEvent = {at: number; screen: string; shot: number};

const screenEvents = (chapter: ChapterTiming, fps: number): ScreenEvent[] => {
  const events: ScreenEvent[] = [];
  chapter.shots.forEach((shot, i) => {
    const within = (at: number) => at >= shot.from && at < shot.to;
    events.push({at: shot.from, screen: shot.screen, shot: i});
    for (const tap of shot.taps) {
      const at = tap.at + Math.round(PACE.tapToScreen * fps);
      if (tap.then && within(at)) events.push({at, screen: tap.then, shot: i});
    }
    for (const cut of shot.cuts) if (within(cut.at)) events.push({at: cut.at, screen: cut.screen, shot: i});
  });
  return events.sort((a, b) => a.at - b.at);
};

const eventAt = (events: ScreenEvent[], frame: number) => {
  let current = events[0];
  for (const event of events) if (event.at <= frame) current = event;
  return current;
};

/** Where a rectangle on a screen sits in the phone's 360x800 view, given how
 * far a tall page is scrolled. */
const toView = (info: ScreenInfo, [x, y, w, h]: Rect, scroll: number): Rect => {
  if (!info.bars) return [x, y, w, h];
  if (y >= info.bars.bottom) return [x, y - (info.height - LAYOUT.screen.logicalHeight), w, h];
  if (y + h <= info.bars.top) return [x, y, w, h];
  return [x, y - scroll, w, h];
};

const union = (rects: Rect[]): Rect => {
  const left = Math.min(...rects.map((r) => r[0]));
  const top = Math.min(...rects.map((r) => r[1]));
  const right = Math.max(...rects.map((r) => r[0] + r[2]));
  const bottom = Math.max(...rects.map((r) => r[1] + r[3]));
  return [left, top, right - left, bottom - top];
};

const targetRect = (screen: string, target: TargetRef): Rect => {
  const info = screenInfo(screen);
  const names = typeof target === 'string' ? [target] : target;
  return union(
    names.map((name) => {
      const rect = info.targets[name];
      if (!rect) throw new Error(`No target “${name}” on screen “${screen}”`);
      return rect;
    }),
  );
};

/** The camera: how far in, which height of the screen at the centre of the
 * frame, and how far a tall page is scrolled. */
type Cam = {scale: number; focus: number; scroll: number};
const REST: Cam = {scale: 1, focus: LAYOUT.screen.logicalHeight / 2, scroll: 0};

const aim = (screen: string, target: TargetRef | null, wanted: number): Cam => {
  if (target === null) return REST;
  const info = screenInfo(screen);
  const rect = targetRect(screen, target);
  let scroll = 0;
  if (info.bars) {
    const bodyTop = info.bars.top;
    const bodyBottom = LAYOUT.screen.logicalHeight - (info.height - info.bars.bottom);
    const centre = rect[1] + rect[3] / 2;
    scroll = Math.min(Math.max(0, centre - (bodyTop + bodyBottom) / 2), info.height - LAYOUT.screen.logicalHeight);
  }
  const view = toView(info, rect, scroll);
  const room = {width: LAYOUT.stage.right - LAYOUT.stage.left - 60, height: 1080 - 120};
  const fit = Math.min(room.width / (view[2] * K + 40), room.height / (view[3] * K + 40));
  const scale = Math.max(1, Math.min(wanted, fit, LAYOUT.maxScale));
  return {scale, focus: view[1] + view[3] / 2, scroll};
};

const mixCam = (a: Cam, b: Cam, t: number): Cam => ({
  scale: a.scale + (b.scale - a.scale) * t,
  focus: a.focus + (b.focus - a.focus) * t,
  scroll: a.scroll + (b.scroll - a.scroll) * t,
});

/** A run of shots that one of the owner's recordings stands in for. */
type ClipRun = {id: string; from: number; to: number; first: number; last: number};

const clipRuns = (chapter: ChapterTiming, clips: Record<string, number>): ClipRun[] => {
  const runs: ClipRun[] = [];
  chapter.shots.forEach((shot, i) => {
    if (!shot.clip || clips[shot.clip] === undefined) return;
    const previous = runs[runs.length - 1];
    if (previous && previous.id === shot.clip && previous.last === i - 1) {
      previous.to = shot.to;
      previous.last = i;
    } else runs.push({id: shot.clip, from: shot.from, to: shot.to, first: i, last: i});
  });
  return runs;
};

const CountdownClip: React.FC<{shot: ResolvedShot}> = ({shot}) => {
  const {fps} = useVideoConfig();
  const config = shot.countdown ?? {from: 0};
  // The clip runs 17 s: the countdown's 15 and the "Calling" state after it.
  const last = Math.round((17 - config.from) * fps) - 2;
  return (
    <Sequence name="Countdown" from={shot.from} durationInFrames={shot.to - shot.from + 8} layout="none">
      <Freeze frame={config.hold ? 0 : last} active={config.hold ? true : (f) => f >= last}>
        <Video
          src={staticFile('howto/screens/countdown.mp4')}
          trimBefore={Math.round(config.from * fps)}
          muted
          objectFit="cover"
          style={{position: 'absolute', inset: 0, width: '100%', height: '100%'}}
        />
      </Freeze>
    </Sequence>
  );
};

/** One screen, drawn into the phone's screen box. */
const ScreenLayer: React.FC<{name: string; shot: ResolvedShot; scroll: number; opacity: number}> = ({name, shot, scroll, opacity}) => {
  const box: React.CSSProperties = {position: 'absolute', inset: 0, opacity};
  if (name === 'countdown') {
    return (
      <div style={box}>
        <CountdownClip shot={shot} />
      </div>
    );
  }
  const info = screenInfo(name);
  const src = staticFile(`howto/screens/${name}.png`);
  if (!info.bars) {
    return (
      <div style={box}>
        <Img src={src} style={{position: 'absolute', left: 0, top: 0, width: LAYOUT.screen.width, height: SCREEN_HEIGHT}} />
      </div>
    );
  }
  const view = LAYOUT.screen.logicalHeight;
  const top = info.bars.top;
  const nav = info.height - info.bars.bottom;
  const region = (y: number, height: number, imageTop: number) => (
    <div style={{position: 'absolute', left: 0, top: y * K, width: LAYOUT.screen.width, height: height * K, overflow: 'hidden'}}>
      <Img src={src} style={{position: 'absolute', left: 0, top: -imageTop * K, width: LAYOUT.screen.width, height: info.height * K}} />
    </div>
  );
  return (
    <div style={box}>
      {region(top, view - top - nav, top + scroll)}
      {region(0, top, 0)}
      {region(view - nav, nav, info.height - nav)}
    </div>
  );
};

/** A tap: a soft Teal circle that lands, holds a moment and lifts, with one
 * ring spreading from it. */
const TapMark: React.FC<{x: number; y: number; age: number}> = ({x, y, age}) => {
  const size = 46;
  const opacity = interpolate(age, [0, 3, 13, 22], [0, 1, 1, 0], clamp);
  const press = interpolate(age, [0, 4, 9], [0.7, 1, 0.9], clamp);
  const spread = interpolate(age, [2, 20], [1, 1.9], {...clamp, easing: settle});
  const spreadFade = interpolate(age, [2, 20], [0.55, 0], clamp);
  const at: React.CSSProperties = {position: 'absolute', left: (x - size / 2) * K, top: (y - size / 2) * K, width: size * K, height: size * K, borderRadius: '50%'};
  return (
    <>
      <div style={{...at, border: `${3 * K}px solid ${TAP}`, opacity: spreadFade, scale: String(spread)}} />
      <div style={{...at, background: TAP, opacity: opacity * 0.32, scale: String(press)}} />
      <div style={{...at, border: `${2.5 * K}px solid ${TAP}`, opacity: opacity * 0.9, scale: String(press)}} />
    </>
  );
};

/** "Look here": a Teal outline round something explained but not pressed. */
const RingMark: React.FC<{rect: Rect; age: number; life: number}> = ({rect, age, life}) => {
  const pad = 5;
  const opacity = interpolate(age, [0, 6, life - 8, life], [0, 1, 1, 0], clamp);
  const grow = interpolate(age, [0, 8], [1.06, 1], {...clamp, easing: settle});
  return (
    <div
      style={{
        position: 'absolute',
        left: (rect[0] - pad) * K,
        top: (rect[1] - pad) * K,
        width: (rect[2] + pad * 2) * K,
        height: (rect[3] + pad * 2) * K,
        borderRadius: 14 * K,
        border: `${3 * K}px solid ${TAP}`,
        opacity,
        scale: String(grow),
      }}
    />
  );
};

export const Phone: React.FC<{chapter: ChapterTiming; clips: Record<string, number>}> = ({chapter, clips}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const events = screenEvents(chapter, fps);
  const runs = clipRuns(chapter, clips);
  const run = runs.find((r) => frame >= r.from && frame < r.to);

  // The camera: a key at each shot's start (the whole phone, unless the shot
  // starts on a target) and at each of its moves; each glides to the next.
  const lookahead = 10;
  const keys: {at: number; cam: Cam}[] = [];
  chapter.shots.forEach((shot, i) => {
    const inRun = runs.some((r) => i >= r.first && i <= r.last);
    const screenFor = (at: number) => eventAt(events, Math.min(at + lookahead, shot.to - 1)).screen;
    if (inRun) {
      keys.push({at: shot.from, cam: REST});
      return;
    }
    if (shot.cams.length === 0 || shot.cams[0].at > shot.from) keys.push({at: shot.from, cam: REST});
    for (const cam of shot.cams) if (cam.at < shot.to) keys.push({at: cam.at, cam: aim(screenFor(cam.at), cam.target, cam.scale)});
  });
  const travel = Math.round(0.7 * fps);
  // `cam` is where the camera is when move i starts; it travels toward that
  // move's aim until the next move starts (or now).
  let cam = keys[0]?.cam ?? REST;
  for (let i = 1; i < keys.length && keys[i].at <= frame; i++) {
    const end = i + 1 < keys.length && keys[i + 1].at <= frame ? keys[i + 1].at : frame;
    cam = mixCam(cam, keys[i].cam, interpolate(end - keys[i].at, [0, travel], [0, 1], {...clamp, easing: glide}));
  }

  const event = eventAt(events, frame);
  const shot = chapter.shots[event.shot];
  const previous = events.filter((e) => e.at <= frame).slice(-2)[0];
  const fade = interpolate(frame - event.at, [0, 6], [0, 1], clamp);
  const scroll = screenInfo(event.screen).bars ? cam.scroll : 0;

  // The phone's place: centred on the stage; moved in, the part being
  // explained comes to the middle of the frame, but the phone never leaves
  // a gap above or below it.
  const s = cam.scale;
  const restTop = (1080 - PHONE_SIZE.height) / 2;
  const half = PHONE_SIZE.height / 2;
  const centre = 540 - (cam.focus - LAYOUT.screen.logicalHeight / 2) * K * s;
  const phoneCentre = Math.min(Math.max(centre, 1080 - restTop - half * s), restTop + half * s);
  const enter = interpolate(frame, [chapter.phoneIn, chapter.phoneIn + 18], [0, 1], {...clamp, easing: settle});
  const shaking = shot.shake && chapter.siren !== null && frame >= chapter.siren && frame < chapter.siren + PACE.siren * fps;
  const shake = shaking ? Math.sin(frame * 2.4) * 5 * interpolate(frame - (chapter.siren ?? 0), [0, 4, PACE.siren * fps - 8, PACE.siren * fps], [0, 1, 1, 0], clamp) : 0;

  const marks: React.ReactNode[] = [];
  if (!run) {
    chapter.shots.forEach((s2) =>
      s2.taps.forEach((tap, t) => {
        const age = frame - tap.at;
        if (age < -1 || age > 24) return;
        const tapScreen = eventAt(events, tap.at).screen;
        const tapInfo = screenInfo(tapScreen);
        const rect = toView(tapInfo, targetRect(tapScreen, tap.target), tapInfo.bars ? cam.scroll : 0);
        marks.push(<TapMark key={`tap-${tap.at}-${t}`} x={rect[0] + rect[2] / 2} y={rect[1] + rect[3] / 2} age={age} />);
      }),
    );
    const life = Math.round(1.8 * fps);
    shot.rings.forEach((ring, r) => {
      const age = frame - ring.at;
      const rect = screenInfo(event.screen).targets[ring.target];
      if (age < 0 || age > life || !rect) return;
      marks.push(<RingMark key={`ring-${r}`} rect={toView(screenInfo(event.screen), rect, scroll)} age={age} life={life} />);
    });
  }

  const blur = run ? (CLIP_BLUR[run.id] ?? []) : [];

  return (
    <div
      style={{
        position: 'absolute',
        left: LAYOUT.stage.centerX - PHONE_SIZE.width / 2,
        top: restTop,
        width: PHONE_SIZE.width,
        height: PHONE_SIZE.height,
        translate: `${shake}px ${phoneCentre - 540 + (1 - enter) * 80}px`,
        scale: String(s),
        opacity: enter,
      }}
    >
      <div style={{position: 'absolute', inset: 0, borderRadius: 56, background: PHONE.body, border: `2px solid ${PHONE.lip}`}} />
      <div
        style={{
          position: 'absolute',
          left: LAYOUT.screen.bezel,
          top: LAYOUT.screen.bezel,
          width: LAYOUT.screen.width,
          height: SCREEN_HEIGHT,
          borderRadius: LAYOUT.screen.radius,
          overflow: 'hidden',
          background: '#E3EDEF',
        }}
      >
        {run ? (
          <Sequence name={`Recording ${run.id}`} from={run.from} durationInFrames={run.to - run.from} layout="none">
            <Freeze frame={Math.max(0, Math.round(clips[run.id] * fps) - 2)} active={(f) => f >= Math.round(clips[run.id] * fps) - 2}>
              <Video src={staticFile(clipFile(run.id))} muted objectFit="cover" style={{position: 'absolute', inset: 0, width: '100%', height: '100%'}} />
            </Freeze>
            {blur.map(([x, y, w, h], i) => (
              <div
                key={i}
                style={{
                  position: 'absolute',
                  left: `${x * 100}%`,
                  top: `${y * 100}%`,
                  width: `${w * 100}%`,
                  height: `${h * 100}%`,
                  backdropFilter: 'blur(14px)',
                  borderRadius: 10,
                }}
              />
            ))}
          </Sequence>
        ) : (
          <>
            {previous && fade < 1 && previous !== event ? <ScreenLayer name={previous.screen} shot={chapter.shots[previous.shot]} scroll={scroll} opacity={1} /> : null}
            <ScreenLayer name={event.screen} shot={shot} scroll={scroll} opacity={previous && previous !== event ? fade : 1} />
            {marks}
          </>
        )}
      </div>
    </div>
  );
};

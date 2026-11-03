import React from 'react';
import {AbsoluteFill, Easing, interpolate, useCurrentFrame, useVideoConfig} from 'remotion';
import {LogoWrite} from '../film/components/LogoWrite';
import {Phone} from './Phone';
import {FONT, LAYOUT, LOOK, type Look, TYPE} from './theme';
import type {ChapterTiming, Timeline} from './timeline';

// One chapter: its title card, then the text column (the chapter's name and
// one to three short step labels) beside the phone.

const clamp = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'} as const;
const settle = Easing.bezier(0.16, 1, 0.3, 1);

/** The video's name or the chapter's, at the top of the text column. */
const Header: React.FC<{chapter: ChapterTiming; look: Look; count: number}> = ({chapter, look, count}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const {column} = LAYOUT;
  if (chapter.intro || chapter.outro) {
    const start = chapter.intro ? 3 : chapter.content;
    return (
      <div style={{position: 'absolute', left: column.left, top: column.headerTop - 40, width: column.width}}>
        <LogoWrite height={120} written={interpolate(frame, [start, start + 1.1 * fps], [0, 1], {...clamp, easing: Easing.bezier(0.45, 0, 0.25, 1)})} />
        <div
          style={{
            marginTop: 34,
            fontFamily: FONT.display,
            fontWeight: 600,
            fontSize: TYPE.introTitle,
            lineHeight: 1.05,
            color: look.ink,
            opacity: interpolate(frame, [start + 0.5 * fps, start + 1.1 * fps], [0, 1], clamp),
            translate: `0px ${interpolate(frame, [start + 0.5 * fps, start + 1.1 * fps], [24, 0], {...clamp, easing: settle})}px`,
          }}
        >
          {chapter.intro ? 'How to use MediWrist' : 'Thanks for Watching'}
        </div>
      </div>
    );
  }
  return (
    <div style={{position: 'absolute', left: column.left, top: column.headerTop, width: column.width}}>
      <div style={{fontFamily: FONT.display, fontWeight: 500, fontSize: TYPE.overline, color: look.accent, letterSpacing: 0.5}}>
        Chapter {chapter.index + 1} of {count}
      </div>
      <div style={{marginTop: 10, fontFamily: FONT.display, fontWeight: 600, fontSize: TYPE.title, lineHeight: 1.05, color: look.ink, textWrap: 'balance'}}>
        {chapter.title}
      </div>
    </div>
  );
};

/** The current shot's step labels: each appears as it's said; the newest is
 * marked and in full ink, the earlier ones step back. When the shot changes,
 * its labels leave before the next ones come. */
const Steps: React.FC<{chapter: ChapterTiming; look: Look}> = ({chapter, look}) => {
  const frame = useCurrentFrame();
  const {column} = LAYOUT;
  const index = chapter.shots.reduce((found, shot, i) => (shot.from <= frame ? i : found), 0);
  const gap = 6;

  const list = (i: number, leaving: number) => {
    const shot = chapter.shots[i];
    const reveal = (at: number) => (i === 0 ? at : Math.max(at, shot.from + gap));
    const shown = shot.steps.filter((step) => reveal(step.at) <= frame);
    return (
      <div key={i} style={{position: 'absolute', left: column.left, top: column.stepsTop, width: column.width, display: 'flex', flexDirection: 'column', gap: 30, opacity: 1 - leaving}}>
        {shot.steps.map((step, s) => {
          const t = interpolate(frame - reveal(step.at), [0, 10], [0, 1], {...clamp, easing: settle});
          const newest = shown.length > 0 && shown[shown.length - 1] === step;
          return (
            <div key={s} style={{display: 'flex', gap: 24, alignItems: 'stretch', opacity: t, translate: `0px ${(1 - t) * 18}px`}}>
              <div style={{width: 7, borderRadius: 4, background: newest ? look.accent : look.hairline, flexShrink: 0}} />
              <div style={{fontFamily: FONT.text, fontWeight: 500, fontSize: TYPE.step, lineHeight: 1.22, color: newest ? look.ink : look.inkSoft, textWrap: 'pretty'}}>
                {step.text}
              </div>
            </div>
          );
        })}
      </div>
    );
  };

  const shot = chapter.shots[index];
  const leaving = index > 0 ? interpolate(frame - shot.from, [0, gap], [0, 1], clamp) : 1;
  return (
    <>
      {index > 0 && leaving < 1 ? list(index - 1, leaving) : null}
      {list(index, 0)}
    </>
  );
};

/** The title card between chapters, with where the viewer is in the video. */
const TitleCard: React.FC<{chapter: ChapterTiming; timeline: Timeline; look: Look}> = ({chapter, timeline, look}) => {
  const frame = useCurrentFrame();
  const out = interpolate(frame, [chapter.card - 8, chapter.card], [1, 0], clamp);
  const rise = interpolate(frame, [0, 14], [0, 1], {...clamp, easing: settle});
  const bar = {left: LAYOUT.column.left, top: 850, width: 1000, gap: 10};
  const usable = bar.width - bar.gap * (timeline.chapters.length - 1);
  return (
    <AbsoluteFill style={{background: look.ground, opacity: out}}>
      <div style={{position: 'absolute', left: LAYOUT.column.left, top: 330, width: 1680, opacity: rise, translate: `0px ${(1 - rise) * 30}px`}}>
        <div style={{fontFamily: FONT.display, fontWeight: 500, fontSize: TYPE.cardOverline, color: look.accent, letterSpacing: 0.5}}>
          Chapter {chapter.index + 1} of {timeline.chapters.length}
        </div>
        <div style={{marginTop: 14, fontFamily: FONT.display, fontWeight: 600, fontSize: TYPE.cardTitle, lineHeight: 1.05, color: look.ink}}>{chapter.title}</div>
      </div>
      <div style={{position: 'absolute', left: bar.left, top: bar.top, display: 'flex', gap: bar.gap, alignItems: 'center'}}>
        {timeline.chapters.map((c) => {
          const current = c.index === chapter.index;
          return (
            <div
              key={c.index}
              style={{
                width: (usable * c.duration) / timeline.total,
                height: current ? 14 : 8,
                borderRadius: 7,
                background: c.index <= chapter.index ? look.accent : look.groove,
                opacity: c.index < chapter.index ? 0.55 : 1,
              }}
            />
          );
        })}
      </div>
    </AbsoluteFill>
  );
};

export const ChapterView: React.FC<{chapter: ChapterTiming; timeline: Timeline; clips: Record<string, number>}> = ({chapter, timeline, clips}) => {
  const look = chapter.dark ? LOOK.dark : LOOK.light;
  return (
    <AbsoluteFill style={{background: look.ground}}>
      <Header chapter={chapter} look={look} count={timeline.chapters.length} />
      <Steps chapter={chapter} look={look} />
      <Phone chapter={chapter} clips={clips} />
      {chapter.card > 0 ? <TitleCard chapter={chapter} timeline={timeline} look={look} /> : null}
    </AbsoluteFill>
  );
};

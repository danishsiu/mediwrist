import React from 'react';
import {AbsoluteFill, useCurrentFrame, useVideoConfig} from 'remotion';
import {VitalsScreen} from '../app/VitalsScreen';
import {breathe, tween} from '../components/anim';
import {Captions} from '../components/Caption';
import {Ground} from '../components/Ground';
import {LogoWrite} from '../components/LogoWrite';
import {heartbeat, type Pt} from '../components/path';
import {PhoneAt} from '../components/Stage';
import {END_CARD, LOGO, LOOKS_SEQUENCE} from '../constants';
import '../fonts';
import {Signal} from '../illustration/Signal';
import {type Stage, useStage} from '../layout';
import {PLANNED, type SceneTiming} from '../timeline';
import {BRAND, EASE, FILM, FONT, palette} from '../theme';

// The end card. The phone from scene 6 steps back, and the film's thread,
// the wristband's cyan line, runs in from the left along the ground through
// one heartbeat and into the logo, which writes itself in from left to
// right as the app's launch does. Then the name, the spoken line and the
// call to action (plain words, not a key: keys mean press).
// The tagline's words rise in across the spoken line, so the card shows the
// words as they're said and nothing here is captioned.

const LOGO_ASPECT = 841 / 490;
/** The look scene 6 ends on, which the receding phone still shows. */
const LAST = LOOKS_SEQUENCE[LOOKS_SEQUENCE.length - 1];
const LAST_LOOK = palette(LAST.id, LAST.dark);
/** In the logo artwork (841 x 490): its heartbeat's baseline sits at 62% of
 * the height, and the outer ring's left edge at 1.6% of the width. The line
 * arrives at that height and stops against the ring. */
const LOGO_BASELINE = 0.62;
const LOGO_LEFT = 0.016;

type Card = {
  logo: {x: number; y: number; h: number; w: number};
  name: {top: number; size: number};
  tagline: {top: number; size: number};
  cta: {top: number; size: number};
  /** Where the heartbeat on the line starts. */
  beatX: number;
};

const cardFor = (stage: Stage): Card => {
  const h = stage.logo.height;
  const w = h * LOGO_ASPECT;
  const x = (stage.width - w) / 2;
  if (!stage.vertical) {
    // The stack (logo, name, line, call to action) sits a little above the
    // middle.
    const y = 250;
    const name = y + h + 22;
    const tagline = name + 150;
    const cta = tagline + 108;
    return {logo: {x, y, h, w}, name: {top: name, size: 110}, tagline: {top: tagline, size: 52}, cta: {top: cta, size: 44}, beatX: x - stage.beat.w - 190};
  }
  // A little below the middle, where the phone stood in scene 6.
  const y = 690;
  const name = y + h + 22;
  const tagline = name + 140;
  const cta = tagline + 104;
  return {logo: {x, y, h, w}, name: {top: name, size: 100}, tagline: {top: tagline, size: 50}, cta: {top: cta, size: 44}, beatX: Math.max(70, x - stage.beat.w - 80)};
};

/** Words rising in one after another, as the captions do elsewhere: the
 * tagline stands in for the caption the voice would otherwise have. The
 * words are spread from `from` to `last` by their length, with a comma
 * counting as a breath, so they keep pace with the voice rather than all
 * landing before it reaches "wherever you are". */
const Words: React.FC<{text: string; from: number; last: number; style: React.CSSProperties}> = ({text, from, last, style}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const words = text.split(' ');
  const weight = (word: string) => word.replace(/[^\p{L}]/gu, '').length + (/,$/.test(word) ? 4 : 0);
  const starts: number[] = [];
  let acc = 0;
  const total = words.slice(0, -1).reduce((sum, word) => sum + weight(word), 0) || 1;
  for (const word of words) {
    starts.push(from + Math.round((Math.max(0, last - from) * acc) / total));
    acc += weight(word);
  }
  return (
    <div style={style}>
      {words.map((word, i) => {
        const t = tween(frame, starts[i], Math.round(fps * 0.5));
        return (
          <span key={i} style={{display: 'inline-block', marginRight: i < words.length - 1 ? '0.28em' : 0, opacity: t, translate: `0px ${(1 - t) * 18}px`}}>
            {word}
          </span>
        );
      })}
    </div>
  );
};

export const S07End: React.FC<{timing?: SceneTiming}> = ({timing = PLANNED.scenes.end}) => {
  const frame = useCurrentFrame();
  const {fps, width, height} = useVideoConfig();
  const stage = useStage();
  const s = (seconds: number) => Math.round(seconds * fps);
  const b = timing.beats;
  const card = cardFor(stage);

  // Scene 6 leaves the phone at the centre on its last look (Rose, dark):
  // it steps back and fades, quicker than anything arrives.
  const phoneGone = tween(frame, b.trace, s(0.5), EASE.glide);
  const phone = stage.phoneCenter;

  // The line: in from beyond the left edge, along the ground, through one
  // heartbeat (the logo's own shape), and up against the logo's ring at the
  // height of the logo's heartbeat, so it reads as one line.
  const lineY = card.logo.y + card.logo.h * LOGO_BASELINE;
  const lineEnd = card.logo.x + card.logo.w * LOGO_LEFT;
  const points: Pt[] = [[-24, lineY], [card.beatX, lineY], ...heartbeat(card.beatX, lineY, stage.beat.w, stage.beat.h), [lineEnd, lineY]];
  // It arrives as the logo starts to write (the line's glide is all but
  // there two or three frames before its end, and the write's soft edge
  // shows a few frames after its start), so the ring's first column grows
  // straight out of the line's tip and the two read as one thread.
  const lineIn = Math.max(s(0.5), b.logo - b.trace + s(0.05));
  const draw = tween(frame, b.trace, lineIn, EASE.glide);
  const writeStart = Math.max(b.logo, b.trace + lineIn - s(0.1));
  const written = tween(frame, writeStart, s(LOGO.write), EASE.glide);
  const writeEnd = writeStart + s(LOGO.write);

  // Once written, a soft pulse of light runs along the line into the logo
  // now and then; none starts that couldn't finish before the film ends.
  const period = s(2.2);
  const run = s(1.2);
  const pulses: number[] = [];
  for (let start = writeEnd + s(0.2); start + run <= timing.duration - s(0.3); start += period) {
    const t = (frame - start) / run;
    if (t > 0 && t < 1) pulses.push(EASE.glide(t));
  }

  const name = tween(frame, b.name, s(0.7));
  const cta = tween(frame, b.cta, s(0.7));
  // One thing at a time: the tagline's last word has settled as the call to
  // action rises.
  // The tagline's last word rises a little before the voice finishes it.
  const spoken = timing.lines['07'];
  const taglineLast = spoken ? spoken.from + spoken.duration - s(0.6) : b.tagline + s(0.5);

  // The card breathes very slightly while it holds, and the whole thing
  // eases a touch closer over the scene.
  const drift = breathe(frame, fps, 2, 6);
  const push = 1 + 0.015 * tween(frame, b.name, timing.duration - b.name, EASE.glide);
  const origin = `${width / 2}px ${card.logo.y + card.logo.h / 2}px`;

  const centred: React.CSSProperties = {position: 'absolute', left: 0, right: 0, textAlign: 'center', whiteSpace: 'nowrap'};

  return (
    <AbsoluteFill>
      <Ground />
      <AbsoluteFill style={{translate: `0px ${drift}px`, scale: String(push), transformOrigin: origin}}>
        <Signal points={points} draw={draw} pulses={pulses} width={width} height={height} />
        <div style={{position: 'absolute', left: card.logo.x, top: card.logo.y}}>
          <LogoWrite height={card.logo.h} written={written} />
        </div>
        <div
          style={{
            ...centred,
            top: card.name.top,
            fontFamily: FONT.display,
            fontWeight: 600,
            fontSize: card.name.size,
            lineHeight: 1.1,
            color: FILM.caption,
            opacity: name,
            translate: `0px ${(1 - name) * 26}px`,
          }}
        >
          MediWrist
        </div>
        <Words
          text={END_CARD.tagline}
          from={b.tagline}
          last={taglineLast}
          style={{...centred, top: card.tagline.top, fontFamily: FONT.text, fontWeight: 500, fontSize: card.tagline.size, lineHeight: 1.3, color: FILM.caption}}
        />
        <div style={{...centred, top: card.cta.top, opacity: cta, translate: `0px ${(1 - cta) * 20}px`}}>
          <div style={{fontFamily: FONT.display, fontWeight: 500, fontSize: card.cta.size, lineHeight: 1.3, color: BRAND.rim}}>{END_CARD.callToAction}</div>
          {END_CARD.contact ? (
            <div style={{marginTop: 8, fontFamily: FONT.text, fontWeight: 500, fontSize: Math.round(card.cta.size * 0.8), lineHeight: 1.3, color: FILM.caption}}>
              {END_CARD.contact}
            </div>
          ) : null}
        </div>
      </AbsoluteFill>
      {phoneGone < 1 ? (
        <PhoneAt place={phone} style={{opacity: 1 - phoneGone, scale: String(1 - 0.1 * phoneGone)}}>
          <VitalsScreen p={LAST_LOOK} />
        </PhoneAt>
      ) : null}
      <Captions chunks={timing.chunks} />
    </AbsoluteFill>
  );
};

import React from 'react';
import {AbsoluteFill, useCurrentFrame, useVideoConfig} from 'remotion';
import {VitalsScreen} from '../app/VitalsScreen';
import {breathe, lerp, tween} from '../components/anim';
import {LogoWrite} from '../components/LogoWrite';
import {Ground} from '../components/Ground';
import {heartbeat, type Pt} from '../components/path';
import {QrCode} from '../components/QrCode';
import {PhoneAt, RoomPane} from '../components/Stage';
import {END_CARD, LOGO, LOOKS_SEQUENCE} from '../constants';
import '../fonts';
import {LivingRoom} from '../illustration/LivingRoom';
import {Signal} from '../illustration/Signal';
import {Workplace} from '../illustration/Workplace';
import {type Stage, useStage} from '../layout';
import {PLANNED, type SceneTiming} from '../timeline';
import {ARC, EASE, FONT, lineAt, palette} from '../theme';

// The ending, on the light Teal of "all clear".
//
// First the film comes back to where it began: the parent at home with their
// tea and the caregiver back at work, typing, her phone quiet on the desk.
// "Peace of mind, wherever you are." rises where "Are they okay?" stood.
// Then the rooms step back, the tagline glides up into the end card, and the
// band's line runs in from the left, through one heartbeat, into the logo as
// it writes itself in. Under it the name, then the call to action, set large
// (plain words, not a key: keys mean press), any contact details and QR code
// given in END_CARD, and any small print. The card holds while the score's
// last chord rings out.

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
  /** The tagline: its size under the rooms and on the card, and the centre
   * line of each. */
  tagline: {underY: number; underSize: number; top: number; size: number; width: number};
  cta: {top: number; size: number; contact: number; qr: number};
  small: {bottom: number; size: number; width: number};
  /** Where the heartbeat on the line starts. */
  beatX: number;
};

/** The card's layout: the logo, name and tagline above, and the call to
 * action lower down, toward the bottom of the frame (the owner's request,
 * 2026-11-03). With contact details or a QR code its block is taller, so it
 * starts higher. */
const cardFor = (stage: Stage, hasContact: boolean): Card => {
  const under = stage.text.under;
  if (!stage.vertical) {
    const h = 170;
    const w = h * LOGO_ASPECT;
    const x = (stage.width - w) / 2;
    const y = hasContact ? 0 : 100;
    return {
      logo: {x, y: 70 + y, h, w},
      name: {top: 252 + y, size: 96},
      tagline: {underY: under.top + under.height / 2, underSize: 96, top: 380 + y, size: 70, width: 1700},
      cta: {top: hasContact ? 700 : 850, size: 88, contact: 46, qr: 270},
      small: {bottom: 56, size: 32, width: 1700},
      beatX: x - stage.beat.w - 190,
    };
  }
  const h = 190;
  const w = h * LOGO_ASPECT;
  const x = (stage.width - w) / 2;
  const y = hasContact ? 0 : 60;
  return {
    logo: {x, y: 300 + y, h, w},
    name: {top: 512 + y, size: 96},
    tagline: {underY: under.top + under.height / 2, underSize: 80, top: 640 + y, size: 72, width: 960},
    // The vertical cut keeps it above y 1680, clear of the platforms' own UI.
    cta: {top: hasContact ? 960 : 1320, size: 80, contact: 44, qr: 300},
    small: {bottom: 270, size: 30, width: 900},
    beatX: Math.max(70, x - stage.beat.w - 80),
  };
};

export const S07End: React.FC<{timing?: SceneTiming}> = ({timing = PLANNED.scenes.end}) => {
  const frame = useCurrentFrame();
  const {fps, width, height} = useVideoConfig();
  const stage = useStage();
  const s = (seconds: number) => Math.round(seconds * fps);
  const b = timing.beats;
  const contactLines = [END_CARD.email, END_CARD.website].filter(Boolean);
  const qr = END_CARD.qr;
  const card = cardFor(stage, contactLines.length > 0 || Boolean(qr));
  const ink = ARC.inkOnLight;
  const soft = ARC.inkSoftOnLight;

  // Scene 6 leaves the phone at the centre on its last look (Rose, dark):
  // it steps back and fades, quicker than anything arrives.
  const phoneGone = tween(frame, 0, s(0.5), EASE.glide);

  // The two rooms rise in, calm, and step back for the card.
  const roomsIn = tween(frame, s(0.15), s(0.9));
  const roomsOut = tween(frame, b.card, s(0.5), EASE.glide);
  const rooms = roomsIn * (1 - roomsOut);

  // The tagline: rises in under the rooms, then glides up into the card.
  const taglineIn = tween(frame, b.tagline, s(0.45));
  const glide = tween(frame, b.card, s(0.8), EASE.glide);
  const tagline = card.tagline;
  const taglineY = lerp(tagline.underY, tagline.top + (tagline.size * 1.1 * (stage.vertical ? 2 : 1)) / 2, glide);
  const taglineScale = lerp(tagline.underSize / tagline.size, 1, glide);

  // The line: in from beyond the left edge, along the ground, through one
  // heartbeat (the logo's own shape), and up against the logo's ring at the
  // height of the logo's heartbeat, so it reads as one line.
  const lineY = card.logo.y + card.logo.h * LOGO_BASELINE;
  const lineEnd = card.logo.x + card.logo.w * LOGO_LEFT;
  const points: Pt[] = [[-24, lineY], [card.beatX, lineY], ...heartbeat(card.beatX, lineY, stage.beat.w, stage.beat.h), [lineEnd, lineY]];
  const draw = tween(frame, b.logo - s(0.5), s(0.6), EASE.glide);
  const written = tween(frame, b.logo, s(LOGO.write), EASE.glide);
  const writeEnd = b.logo + s(LOGO.write);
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
  const small = tween(frame, b.small, s(0.7));
  // The finished card breathes very slightly while it holds.
  const drift = breathe(frame, fps, 2, 6) * tween(frame, b.card, s(1));

  const centred: React.CSSProperties = {position: 'absolute', left: 0, right: 0, textAlign: 'center'};

  // The call to action, the contact details and the QR code: side by side in
  // landscape, stacked in the vertical cut.
  const ctaBlock = (
    <div
      style={{
        position: 'absolute',
        left: 0,
        right: 0,
        top: card.cta.top,
        display: 'flex',
        flexDirection: stage.vertical ? 'column' : 'row',
        alignItems: 'center',
        justifyContent: 'center',
        gap: stage.vertical ? 44 : 72,
        opacity: cta,
        translate: `0px ${(1 - cta) * 20}px`,
      }}
    >
      <div style={{display: 'flex', flexDirection: 'column', alignItems: stage.vertical || !qr ? 'center' : 'flex-start', gap: 14}}>
        <div style={{fontFamily: FONT.display, fontWeight: 600, fontSize: card.cta.size, lineHeight: 1.1, color: ink, whiteSpace: 'nowrap'}}>{END_CARD.callToAction}</div>
        {contactLines.map((line) => (
          <div key={line} style={{fontFamily: FONT.text, fontWeight: 500, fontSize: card.cta.contact, lineHeight: 1.2, color: soft, whiteSpace: 'nowrap'}}>
            {line}
          </div>
        ))}
      </div>
      {qr ? <QrCode text={qr} size={card.cta.qr} ink={ink} radius={18} /> : null}
    </div>
  );

  return (
    <AbsoluteFill>
      <Ground light={1} />

      {rooms > 0 ? (
        <AbsoluteFill style={{opacity: rooms, scale: String(1 - 0.03 * roomsOut)}}>
          <RoomPane box={stage.home} enter={roomsIn}>
            <LivingRoom />
          </RoomPane>
          <RoomPane box={stage.work} enter={roomsIn}>
            <Workplace />
          </RoomPane>
        </AbsoluteFill>
      ) : null}

      <AbsoluteFill style={{translate: `0px ${drift}px`}}>
        {draw > 0 ? <Signal points={points} draw={draw} pulses={pulses} color={lineAt(1)} width={width} height={height} /> : null}
        {written > 0 ? (
          <div style={{position: 'absolute', left: card.logo.x, top: card.logo.y}}>
            <LogoWrite height={card.logo.h} written={written} />
          </div>
        ) : null}
        <div
          style={{
            ...centred,
            top: card.name.top,
            fontFamily: FONT.display,
            fontWeight: 600,
            fontSize: card.name.size,
            lineHeight: 1.1,
            color: ink,
            opacity: name,
            translate: `0px ${(1 - name) * 26}px`,
          }}
        >
          MediWrist
        </div>
        {ctaBlock}
        {END_CARD.smallPrint ? (
          <div
            style={{
              ...centred,
              bottom: card.small.bottom,
              margin: '0 auto',
              width: card.small.width,
              fontFamily: FONT.text,
              fontWeight: 500,
              fontSize: card.small.size,
              lineHeight: 1.3,
              color: soft,
              textWrap: 'balance',
              opacity: small,
            }}
          >
            {END_CARD.smallPrint}
          </div>
        ) : null}
      </AbsoluteFill>

      {/* The tagline, the film's last headline, shown whole. */}
      <div
        style={{
          position: 'absolute',
          left: (width - tagline.width) / 2,
          width: tagline.width,
          top: taglineY,
          translate: `0px calc(-50% + ${(1 - taglineIn) * 22}px)`,
          scale: String(taglineScale),
          textAlign: 'center',
          textWrap: 'balance',
          fontFamily: FONT.display,
          fontWeight: 600,
          fontSize: tagline.size,
          lineHeight: 1.1,
          color: ink,
          opacity: taglineIn,
        }}
      >
        {END_CARD.tagline}
      </div>

      {phoneGone < 1 ? (
        <PhoneAt place={stage.phoneCenter} style={{opacity: 1 - phoneGone, scale: String(1 - 0.1 * phoneGone)}}>
          <VitalsScreen p={LAST_LOOK} />
        </PhoneAt>
      ) : null}
    </AbsoluteFill>
  );
};

import React from 'react';
import {useCurrentFrame, useVideoConfig} from 'remotion';
import {type Stage, useStage} from '../layout';
import {type Chunk} from '../timeline';
import {EASE, FONT, inkAt} from '../theme';
import {tween} from './anim';

// The narration as on-screen words, in step with the voice, so the film
// works with the sound off. Each line is shown whole: it rises in as one
// piece and leaves faster than it came, so no part of a sentence is ever on
// screen on its own. Captions are written words (Public Sans); headlines,
// the film's key lines, are set large in Rubik.
//
// Where a line sits follows the shot:
// - 'bottom': wide shots, a strip along the bottom (as before).
// - 'side': close-ups, the column beside the phone (left in landscape,
//   above it in the vertical cut), so words never sit over the app.
// - 'under': under the two rooms, where the film asks "Are they okay?" and
//   later answers it.

export type Placement = 'bottom' | 'side' | 'under';

/** Where a block of text sits, and how large, for a placement. */
const box = (stage: Stage, place: Placement, headline: boolean): React.CSSProperties => {
  const t = stage.text;
  if (place === 'bottom') {
    return {left: 0, right: 0, bottom: stage.caption.bottom, display: 'flex', justifyContent: 'center', fontSize: headline ? t.side.headline : stage.caption.size};
  }
  if (place === 'under') {
    return {left: 0, right: 0, top: t.under.top, height: t.under.height, display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: t.under.size};
  }
  return {
    left: t.side.left,
    width: t.side.width,
    top: t.side.top,
    height: t.side.height,
    display: 'flex',
    alignItems: 'center',
    justifyContent: stage.vertical ? 'center' : 'flex-start',
    fontSize: headline ? t.side.headline : t.side.caption,
  };
};

/** One block of words in the film's type, risen in as a whole. */
export const TextLine: React.FC<{
  text: string;
  headline: boolean;
  place: Placement;
  from: number;
  to: number;
  light?: number;
  /** Override the ink (the end card's quieter lines). */
  color?: string;
}> = ({text, headline, place, from, to, light = 0, color}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const stage = useStage();
  const shown = tween(frame, from, Math.round(fps * (headline ? 0.45 : 0.35)));
  const leave = 1 - tween(frame, to - Math.round(fps * 0.17), Math.round(fps * 0.17), EASE.leave);
  const centred = place !== 'side' || stage.vertical;
  return (
    <div style={{position: 'absolute', ...box(stage, place, headline), opacity: shown * leave, translate: `0px ${(1 - shown) * (headline ? 22 : 16)}px`}}>
      <div
        style={{
          maxWidth: place === 'bottom' ? stage.caption.maxWidth : '100%',
          textAlign: centred ? 'center' : 'left',
          // Even lines rather than one long line and an orphaned word.
          textWrap: 'balance',
          fontFamily: headline ? FONT.display : FONT.text,
          fontWeight: headline ? 600 : 500,
          lineHeight: headline ? 1.08 : 1.25,
          color: color ?? inkAt(light),
        }}
      >
        {text}
      </div>
    </div>
  );
};

export const Captions: React.FC<{
  chunks: Chunk[];
  /** 0..1: where the ground is on the film's colour arc, for the ink. */
  light?: number;
  /** Where each line sits; by default captions along the bottom and
   * headlines beside the phone. */
  place?: (chunk: Chunk) => Placement;
}> = ({chunks, light = 0, place}) => {
  const frame = useCurrentFrame();
  return (
    <>
      {chunks
        .filter((chunk) => frame >= chunk.from && frame < chunk.to)
        .map((chunk) => (
          <TextLine
            key={`${chunk.from}-${chunk.id}`}
            text={chunk.text}
            headline={chunk.show === 'headline'}
            place={place ? place(chunk) : chunk.show === 'headline' ? 'side' : 'bottom'}
            from={chunk.from}
            to={chunk.to}
            light={light}
          />
        ))}
    </>
  );
};

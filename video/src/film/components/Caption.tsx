import React from 'react';
import {useCurrentFrame, useVideoConfig} from 'remotion';
import {SIREN_CAPTION} from '../constants';
import {useStage} from '../layout';
import {type Chunk} from '../timeline';
import {FILM, FONT} from '../theme';
import {tween} from './anim';

// The narration as large on-screen text, in step with the voice, so the film
// still works with the sound off. Written words, so Public Sans. One chunk
// (at most about eight words) at a time: words rise in one after another,
// and the chunk leaves faster than it came, just before the next arrives.

const Line: React.FC<{chunk: Chunk}> = ({chunk}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const stage = useStage();
  const siren = chunk.text === '__siren__';
  const words = (siren ? SIREN_CAPTION : chunk.text).split(' ');
  const stagger = Math.round(fps * 0.07);
  const leave = 1 - tween(frame, chunk.to - Math.round(fps * 0.17), Math.round(fps * 0.17));
  return (
    <div style={{position: 'absolute', left: 0, right: 0, bottom: stage.caption.bottom, display: 'flex', justifyContent: 'center', opacity: leave}}>
      <div
        style={{
          maxWidth: stage.caption.maxWidth,
          textAlign: 'center',
          // Two even lines rather than one long line and an orphaned word.
          textWrap: 'balance',
          fontFamily: FONT.text,
          fontWeight: 500,
          fontSize: stage.caption.size,
          lineHeight: 1.25,
          color: siren ? FILM.captionSoft : FILM.caption,
        }}
      >
        {words.map((word, i) => {
          const t = tween(frame, chunk.from + i * stagger, Math.round(fps * 0.45));
          return (
            <span
              key={i}
              style={{
                display: 'inline-block',
                marginRight: i < words.length - 1 ? '0.28em' : 0,
                opacity: t,
                translate: `0px ${(1 - t) * 16}px`,
              }}
            >
              {word}
            </span>
          );
        })}
      </div>
    </div>
  );
};

export const Captions: React.FC<{chunks: Chunk[]}> = ({chunks}) => {
  const frame = useCurrentFrame();
  return (
    <>
      {chunks
        .filter((chunk) => frame >= chunk.from && frame < chunk.to)
        .map((chunk) => (
          <Line key={`${chunk.from}-${chunk.text}`} chunk={chunk} />
        ))}
    </>
  );
};

import React from 'react';
import {interpolate} from 'remotion';
import {Glyph} from '../../app/Glyph';
import {polyline, type Pt} from '../../components/path';
import {BRAND, EASE, FONT} from '../../theme';

// The reading tags that ride the cyan line, drawn here rather than through
// Signal's own `tags` so this scene can say where along the line each one
// shows and where it fades: Signal fades a tag right at the line's ends,
// which in landscape leaves a ghost pill half under the phone's bezel and in
// vertical starts it on top of the parent's wrist. The pill is Signal's,
// unchanged.

export type MeetTag = {value: string; unit: string; glyph: 'favoriteBorderRounded' | 'waterDropOutlined'; t: number};

/** Where along the line a tag runs, and where it fades in and out. */
export type TagRun = {
  /** Where it starts on the line, 0..1 from the band. */
  from: number;
  /** How far along the line its fade in lasts. */
  fadeIn: number;
  /** Pixels short of the line's end where it's gone: more than half a pill,
   * so no part of it ever sits under the phone's edge. */
  endClear: number;
  /** Pixels its fade out lasts, ending at `endClear`. */
  fadeOut: number;
};

const clamp = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'} as const;

export const MeetTags: React.FC<{points: Pt[]; tags: MeetTag[]; run: TagRun; width: number; height: number}> = ({points, tags, run, width, height}) => {
  const line = polyline(points);
  return (
    <div style={{position: 'absolute', inset: 0, width, height, pointerEvents: 'none'}}>
      {tags.map((tag) => {
        if (tag.t <= 0 || tag.t >= 1) return null;
        const to = Math.max(run.from + run.fadeIn, 1 - run.endClear / line.total);
        const fadeOutFrom = Math.max(run.from + run.fadeIn, to - run.fadeOut / line.total);
        const along = interpolate(tag.t, [0, 1], [run.from, to], clamp);
        const [x, y] = line.at(along);
        const opacity =
          interpolate(along, [run.from, run.from + run.fadeIn], [0, 1], {...clamp, easing: EASE.settle}) *
          (to > fadeOutFrom ? interpolate(along, [fadeOutFrom, to], [1, 0], {...clamp, easing: EASE.glide}) : 1);
        return (
          <div
            key={tag.unit}
            style={{
              position: 'absolute',
              left: x,
              top: y,
              translate: '-50% -50%',
              opacity,
              display: 'flex',
              alignItems: 'center',
              gap: 8,
              padding: '8px 18px 8px 14px',
              borderRadius: 999,
              background: BRAND.rim,
              whiteSpace: 'nowrap',
            }}
          >
            <Glyph name={tag.glyph} size={26} color={BRAND.ground} />
            <span style={{fontFamily: FONT.display, fontWeight: 500, fontSize: 30, lineHeight: 1, color: BRAND.ground, fontVariantNumeric: 'tabular-nums'}}>
              {tag.value}
            </span>
            <span style={{fontFamily: FONT.text, fontWeight: 500, fontSize: 20, lineHeight: 1, color: BRAND.ground, marginLeft: tag.unit === '%' ? -6 : 0}}>{tag.unit}</span>
          </div>
        );
      })}
    </div>
  );
};

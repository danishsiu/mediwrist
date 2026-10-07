import React from 'react';
import {AbsoluteFill, interpolate, useCurrentFrame, useVideoConfig} from 'remotion';
import {EASE} from '../theme';
import {useLayout} from '../layout';
import type {ScreenLayer} from './Phone';

/**
 * Text beside the phone (landscape: text left, phone right) or above it
 * (vertical: text in the upper third, phone below, inside the safe area).
 */
export const SplitStage: React.FC<{text: React.ReactNode; phone: React.ReactNode}> = ({text, phone}) => {
  const {vertical} = useLayout();
  return (
    <AbsoluteFill>
      <div
        style={
          vertical
            ? {position: 'absolute', left: 90, right: 90, top: 150, height: 380, display: 'flex', flexDirection: 'column', justifyContent: 'center', alignItems: 'center', textAlign: 'center', gap: 28}
            : {position: 'absolute', left: 170, width: 860, top: 0, bottom: 0, display: 'flex', flexDirection: 'column', justifyContent: 'center', gap: 36}
        }
      >
        {text}
      </div>
      <div
        style={
          vertical
            ? {position: 'absolute', left: 0, right: 0, top: 560, bottom: 90, display: 'flex', justifyContent: 'center', alignItems: 'flex-start'}
            : {position: 'absolute', left: 1040, right: 80, top: 0, bottom: 0, display: 'flex', justifyContent: 'center', alignItems: 'center'}
        }
      >
        {phone}
      </div>
    </AbsoluteFill>
  );
};

/**
 * A phone rising into place, then breathing very slightly while it holds,
 * so a held frame never goes dead.
 */
export const PhoneEnter: React.FC<{from: number; children: React.ReactNode; rise?: boolean}> = ({from, children, rise = true}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const t = rise
    ? interpolate(frame, [from, from + Math.round(fps * 0.9)], [0, 1], {
        extrapolateLeft: 'clamp',
        extrapolateRight: 'clamp',
        easing: EASE.settle,
      })
    : 1;
  const breathe = Math.sin((frame / fps) * Math.PI * 0.5) * 4;
  return (
    <div
      style={{
        opacity: t,
        translate: `0px ${(1 - t) * 90 + breathe}px`,
        scale: interpolate(t, [0, 1], [0.94, 1]),
      }}
    >
      {children}
    </div>
  );
};

/**
 * Real screens shown one after another, each cross-fading into the next, so
 * the phone reads as one screen changing. [at] is when each screen has fully
 * arrived.
 */
export const useScreenSequence = (steps: ReadonlyArray<{src: string; at: number}>, fade: number): ScreenLayer[] => {
  const frame = useCurrentFrame();
  return steps.map((step, i) => ({
    src: step.src,
    opacity:
      i === 0
        ? 1
        : interpolate(frame, [step.at - fade, step.at], [0, 1], {
            extrapolateLeft: 'clamp',
            extrapolateRight: 'clamp',
            easing: EASE.move,
          }),
  }));
};

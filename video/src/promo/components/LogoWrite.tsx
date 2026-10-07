import React from 'react';
import {Img, interpolate, staticFile, useCurrentFrame, useVideoConfig} from 'remotion';
import {EASE} from '../theme';

/** The logo artwork's proportions (assets/images/mediwrist_logo.png). */
const LOGO_ASPECT = 841 / 490;

/**
 * The real logo, on its own, writing itself in from left to right behind a
 * soft edge: the same move as the app's launch sequence (_launchMask in
 * lib/care_brand.dart).
 */
export const LogoWrite: React.FC<{height: number; from: number; seconds?: number; style?: React.CSSProperties}> = ({
  height,
  from,
  seconds = 1.8,
  style,
}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const written = interpolate(frame, [from, from + Math.round(fps * seconds)], [0, 1], {
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
    easing: EASE.settle,
  });
  const edge = 18; // percent
  const head = -edge + written * (100 + edge);
  const mask = `linear-gradient(to right, black ${head}%, transparent ${head + edge}%)`;
  return (
    <Img
      src={staticFile('promo/logo.png')}
      style={{
        width: height * LOGO_ASPECT,
        height,
        maskImage: mask,
        WebkitMaskImage: mask,
        scale: interpolate(written, [0, 1], [0.97, 1]),
        ...style,
      }}
    />
  );
};

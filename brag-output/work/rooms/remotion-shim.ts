// Stands in for `remotion` when the earlier film's room illustrations are
// drawn outside Remotion: the rooms read the frame set here.
import React from 'react';

let current = 0;
export const __setFrame = (frame: number) => {
  current = frame;
};
export const useCurrentFrame = () => current;
export const useVideoConfig = () => ({fps: 30, width: 1920, height: 1080, durationInFrames: 900, id: 'brag'});

/** CSS cubic-bezier, solved for x by bisection. */
const bezier = (x1: number, y1: number, x2: number, y2: number) => {
  const at = (a: number, b: number, t: number) => 3 * a * t * (1 - t) ** 2 + 3 * b * t * t * (1 - t) + t ** 3;
  return (x: number) => {
    if (x <= 0) return 0;
    if (x >= 1) return 1;
    let lo = 0;
    let hi = 1;
    for (let i = 0; i < 40; i++) {
      const mid = (lo + hi) / 2;
      if (at(x1, x2, mid) < x) lo = mid;
      else hi = mid;
    }
    return at(y1, y2, (lo + hi) / 2);
  };
};
export const Easing = {bezier, linear: (t: number) => t};
export const staticFile = (path: string) => path;
export const Img: React.FC<React.ImgHTMLAttributes<HTMLImageElement>> = (props) => React.createElement('img', props);

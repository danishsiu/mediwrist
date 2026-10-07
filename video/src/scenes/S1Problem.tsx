import React from 'react';
import {AbsoluteFill, useCurrentFrame} from 'remotion';
import {P, easeInOut, k} from '../theme';
import {Title} from '../components/Headline';
import {Letterbox} from '../components/Stage';

// The heartbeat used by the app's sign-in traces (addHeartbeat in
// lib/mediwrist_logo.dart), one beat per `w` pixels.
const BEAT: [number, number][] = [
  [0, 0],
  [0.14, 0],
  [0.21, -0.14],
  [0.28, 0],
  [0.36, 0],
  [0.41, 0.16],
  [0.49, -1],
  [0.57, 0.48],
  [0.63, 0],
  [0.72, 0],
  [0.81, -0.24],
  [0.9, 0],
  [1, 0],
];

// 0–8s. A single heartbeat trace in the dark. Then the question, and the
// trace stumbles once.
export const S1Problem: React.FC = () => {
  const f = useCurrentFrame();
  const W = 300;
  const head = 140 + f * 7.2; // where the trace is being written
  const jolt = k(f, [196, 204], [0, 1]) * (1 - k(f, [214, 232], [0, 1]));
  const pts: string[] = [];
  for (let x = -W; x < head; x += 3) {
    const beat = Math.floor(x / W);
    const u = (x - beat * W) / W;
    let y = 0;
    for (let i = 1; i < BEAT.length; i++) {
      if (u <= BEAT[i][0]) {
        const [x0, y0] = BEAT[i - 1];
        const [x1, y1] = BEAT[i];
        y = y0 + ((u - x0) / (x1 - x0)) * (y1 - y0);
        break;
      }
    }
    // the stumble: the line shakes where the trace is now
    const near = Math.max(0, 1 - Math.abs(x - head) / 260);
    y += jolt * near * Math.sin(x * 0.21) * 0.9;
    pts.push(`${x},${540 + y * 120}`);
  }
  const color = jolt > 0.05 ? P.danger : P.safe;
  return (
    <AbsoluteFill style={{background: 'radial-gradient(ellipse 70% 60% at 50% 50%, #15171A 0%, #050506 100%)'}}>
      <AbsoluteFill style={{scale: String(k(f, [0, 255], [1.0, 1.12], easeInOut)), opacity: k(f, [0, 24], [0, 1])}}>
        <svg width={1920} height={1080} style={{position: 'absolute', inset: 0, overflow: 'visible'}}>
          <defs>
            <linearGradient id="trail" gradientUnits="userSpaceOnUse" x1={head - 1300} x2={head} y1={0} y2={0}>
              <stop offset="0" stopColor={color} stopOpacity="0" />
              <stop offset="1" stopColor={color} stopOpacity="1" />
            </linearGradient>
            <filter id="glow" x="-10%" y="-50%" width="120%" height="200%">
              <feGaussianBlur stdDeviation="6" />
            </filter>
          </defs>
          <g style={{translate: `${960 - head * 0.82}px 0px`}}>
            <polyline points={pts.join(' ')} fill="none" stroke="url(#trail)" strokeWidth={8} opacity={0.5} filter="url(#glow)" />
            <polyline points={pts.join(' ')} fill="none" stroke="url(#trail)" strokeWidth={3} strokeLinejoin="round" />
            <circle cx={head} cy={Number(pts[pts.length - 1].split(',')[1])} r={7} fill={color} />
            <circle cx={head} cy={Number(pts[pts.length - 1].split(',')[1])} r={18} fill={color} opacity={0.25} filter="url(#glow)" />
          </g>
        </svg>
      </AbsoluteFill>
      <AbsoluteFill style={{background: P.danger, opacity: jolt * 0.12}} />
      <Title at={112} size={92} align="center" style={{left: 0, right: 0, top: 230}} lines={['What if help is needed', 'when no one is around?']} />
      <Letterbox amount={1 - k(f, [235, 255], [0, 1])} />
    </AbsoluteFill>
  );
};

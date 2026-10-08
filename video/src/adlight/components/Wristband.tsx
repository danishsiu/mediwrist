import React from 'react';
import {staticFile} from 'remotion';
import {C, P} from '../theme';

const LOGO_ASPECT = 841 / 490;

// Sensor pod: pearl shell, one status light, the logo engraved. No screen.
const Pod: React.FC<{x: number; y: number; w: number; h: number; led: string; ledGlow: number; sweep: number; id: string}> = ({
  x,
  y,
  w,
  h,
  led,
  ledGlow,
  sweep,
  id,
}) => (
  <g>
    <defs>
      <linearGradient id={`pod-${id}`} x1="0" y1="0" x2="0.3" y2="1">
        <stop offset="0" stopColor="#F7F7FA" />
        <stop offset="0.65" stopColor="#E6E7EE" />
        <stop offset="1" stopColor="#D2D5DF" />
      </linearGradient>
      <linearGradient id={`sweep-${id}`} x1="0" y1="0" x2="1" y2="0.4">
        <stop offset={Math.max(0, sweep - 0.15)} stopColor="#fff" stopOpacity="0" />
        <stop offset={sweep} stopColor="#fff" stopOpacity="0.85" />
        <stop offset={Math.min(1, sweep + 0.15)} stopColor="#fff" stopOpacity="0" />
      </linearGradient>
      {/* The logo artwork as a single flat tone, as if engraved. */}
      <filter id={`engrave-${id}`}>
        <feColorMatrix type="matrix" values="0 0 0 0 0.663  0 0 0 0 0.682  0 0 0 0 0.753  0 0 0 1 0" />
      </filter>
      <radialGradient id={`led-${id}`}>
        <stop offset="0" stopColor={led} stopOpacity="0.7" />
        <stop offset="1" stopColor={led} stopOpacity="0" />
      </radialGradient>
    </defs>
    <rect x={x + 4} y={y + 10} width={w} height={h} rx={w * 0.42} fill="rgba(20,20,40,0.25)" filter="blur(6px)" />
    <rect x={x} y={y} width={w} height={h} rx={w * 0.42} fill={`url(#pod-${id})`} stroke="#C3C7D4" strokeWidth={1.5} />
    {(() => {
      const lw = Math.min(w * 0.62, h * 0.55);
      const lh = lw / LOGO_ASPECT;
      return (
        <image
          href={staticFile('brand/mediwrist_logo.png')}
          x={x + w / 2 - lw / 2}
          y={y + h * 0.59 - lh / 2}
          width={lw}
          height={lh}
          filter={`url(#engrave-${id})`}
          opacity={0.6}
        />
      );
    })()}
    <circle cx={x + w / 2} cy={y + h * 0.2} r={h * 0.18 * ledGlow} fill={`url(#led-${id})`} />
    <circle cx={x + w / 2} cy={y + h * 0.2} r={h * 0.045} fill={led} />
    <rect x={x} y={y} width={w} height={h} rx={w * 0.42} fill={`url(#sweep-${id})`} opacity={0.6} />
  </g>
);

/** The patient's forearm, wrist and hand across the frame, band on the wrist. */
export const WristCloseUp: React.FC<{led?: string; ledGlow?: number; sweep?: number; ripple?: number; rippleColor?: string}> = ({
  led = P.safe,
  ledGlow = 1,
  sweep = -1,
  ripple = -1,
  rippleColor = P.safe,
}) => (
  <svg viewBox="0 0 1920 1080" width={1920} height={1080} style={{position: 'absolute', inset: 0}}>
    <defs>
      <linearGradient id="skin" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stopColor="#F1CBAE" />
        <stop offset="0.45" stopColor={C.skin} />
        <stop offset="1" stopColor="#C38E6C" />
      </linearGradient>
      <linearGradient id="strap" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stopColor="#24272B" />
        <stop offset="0.3" stopColor="#4A4E55" />
        <stop offset="0.7" stopColor="#3A3D43" />
        <stop offset="1" stopColor="#1B1D20" />
      </linearGradient>
      <linearGradient id="strapX" x1="0" y1="0" x2="1" y2="0">
        <stop offset="0" stopColor="#000" stopOpacity="0.25" />
        <stop offset="0.5" stopColor="#000" stopOpacity="0" />
        <stop offset="1" stopColor="#000" stopOpacity="0.25" />
      </linearGradient>
    </defs>
    <ellipse cx={900} cy={790} rx={900} ry={50} fill="rgba(40,30,70,0.10)" filter="blur(18px)" />
    {/* forearm and hand */}
    <path
      d="M -120 395 C 300 405 700 420 1040 445 L 1135 446 C 1200 432 1290 418 1380 420 C 1440 421 1475 440 1482 470 C 1490 500 1478 520 1470 530 C 1492 548 1490 578 1468 592 C 1484 610 1478 640 1452 650 C 1460 668 1440 690 1405 688 C 1330 690 1220 690 1135 680 L 1040 678 C 700 690 300 720 -120 745 Z"
      fill="url(#skin)"
    />
    <g stroke="#B88466" strokeWidth={4} fill="none" strokeLinecap="round" opacity={0.55}>
      <path d="M 1446 532 q 14 -2 26 -2" />
      <path d="M 1444 594 q 14 -2 26 -2" />
      <path d="M 1428 652 q 14 -2 24 -2" />
      <path d="M 1300 455 C 1340 448 1380 450 1420 462" opacity={0.6} />
    </g>
    {/* strap */}
    <rect x={1005} y={418} width={130} height={290} rx={22} fill="url(#strap)" />
    <rect x={1005} y={418} width={130} height={290} rx={22} fill="url(#strapX)" />
    {ripple >= 0 &&
      [0, 0.33, 0.66].map((o) => {
        const p = (ripple + o) % 1;
        return <circle key={o} cx={1070} cy={560} r={90 + p * 420} fill="none" stroke={rippleColor} strokeWidth={6 * (1 - p)} opacity={(1 - p) * 0.8} />;
      })}
    <Pod x={1006} y={466} w={128} h={188} led={led} ledGlow={ledGlow} sweep={sweep} id="close" />
  </svg>
);

/** The band alone, a loop floating as a product shot. */
export const BandProduct: React.FC<{size?: number; led?: string; sweep?: number; tilt?: number}> = ({size = 360, led = P.safe, sweep = -1, tilt = 0}) => (
  <svg viewBox="0 0 400 300" width={size} height={size * 0.75} style={{overflow: 'visible', rotate: `${tilt}deg`}}>
    <defs>
      <linearGradient id="loopBack" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stopColor="#1C1E21" />
        <stop offset="1" stopColor="#303338" />
      </linearGradient>
      <linearGradient id="loopFront" x1="0" y1="0" x2="1" y2="0">
        <stop offset="0" stopColor="#2A2D31" />
        <stop offset="0.5" stopColor="#50545B" />
        <stop offset="1" stopColor="#2A2D31" />
      </linearGradient>
    </defs>
    <ellipse cx={200} cy={268} rx={150} ry={16} fill="rgba(40,30,80,0.18)" filter="blur(8px)" />
    <path d="M 50 150 A 150 70 0 0 1 350 150" fill="none" stroke="url(#loopBack)" strokeWidth={40} />
    <path d="M 50 150 A 150 70 0 0 0 350 150" fill="none" stroke="url(#loopFront)" strokeWidth={44} />
    <Pod x={146} y={160} w={108} h={84} led={led} ledGlow={1} sweep={sweep} id={`prod-${size}`} />
  </svg>
);

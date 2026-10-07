import React from 'react';
import {AbsoluteFill, useCurrentFrame} from 'remotion';
import {P, display, text} from '../theme';
import {Phone} from './Phone';

// The dark product stage: charcoal falling off to black, a soft key light
// from the upper right and a faint floor glow.
export const Studio: React.FC<{children?: React.ReactNode; tint?: string; light?: string}> = ({children, tint, light = 'rgba(174,189,204,0.10)'}) => (
  <AbsoluteFill style={{background: 'radial-gradient(ellipse 75% 85% at 68% 38%, #222428 0%, #141517 45%, #08090A 100%)'}}>
    <AbsoluteFill style={{background: `radial-gradient(ellipse 40% 30% at 70% 92%, ${light} 0%, rgba(0,0,0,0) 100%)`}} />
    {tint && <AbsoluteFill style={{background: tint}} />}
    {children}
  </AbsoluteFill>
);

export const StagePhone: React.FC<{children: React.ReactNode; x?: number; y?: number; scale?: number; rotate?: number; turn?: number; style?: React.CSSProperties}> = ({
  children,
  x = 1340,
  y = 62,
  scale = 1.12,
  rotate = 0,
  turn = 0,
  style,
}) => (
  <div style={{position: 'absolute', left: x, top: y, perspective: 2200, ...style}}>
    <div style={{rotate: `${rotate}deg`, transform: `rotateY(${turn}deg)`, transformOrigin: '50% 50%'}}>
      <Phone scale={scale}>{children}</Phone>
    </div>
    {/* the screen's light on the floor */}
    <div style={{position: 'absolute', left: '10%', right: '10%', bottom: -40, height: 60, borderRadius: '50%', background: 'rgba(174,189,204,0.10)', filter: 'blur(24px)'}} />
  </div>
);

// A point on the left, lit as the narration names it.
export const FeatureRow: React.FC<{icon: React.ReactNode; label: string; on: number; seen: number; appear: number; top: number}> = ({icon, label, on, seen, appear, top}) => (
  <div style={{position: 'absolute', left: 150, top, display: 'flex', alignItems: 'center', gap: 26, opacity: appear, translate: `${(1 - appear) * -30}px 0px`}}>
    <div
      style={{
        width: 84,
        height: 84,
        borderRadius: 24,
        background: on > 0.5 ? P.key : P.window,
        boxShadow: on > 0.5 ? `0 3px 0 ${P.keyLip}` : `inset 0 2.5px 1.5px -0.5px ${P.shade}, inset 0 -1px 0 ${P.glint}`,
        color: on > 0.5 ? P.onKey : seen > 0.5 ? P.ink : P.inkFaint,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        scale: String(1 + on * 0.06),
      }}
    >
      {icon}
    </div>
    <span style={{fontFamily: display, fontWeight: 500, fontSize: 58, letterSpacing: -1, color: seen > 0.5 ? P.ink : P.inkFaint}}>{label}</span>
  </div>
);

export const Chip: React.FC<{color: string; bg: string; children: React.ReactNode; style?: React.CSSProperties}> = ({color, bg, children, style}) => (
  <div
    style={{
      position: 'absolute',
      display: 'flex',
      alignItems: 'center',
      gap: 16,
      padding: '16px 30px 16px 20px',
      borderRadius: 60,
      background: bg,
      color,
      fontFamily: text,
      fontWeight: 700,
      fontSize: 38,
      ...style,
    }}
  >
    {children}
  </div>
);

// Film finish over everything: fine moving grain and a vignette.
export const FilmFinish: React.FC = () => {
  const f = useCurrentFrame();
  return (
    <AbsoluteFill style={{pointerEvents: 'none'}}>
      <AbsoluteFill style={{background: 'radial-gradient(ellipse 85% 85% at 50% 50%, rgba(0,0,0,0) 55%, rgba(0,0,0,0.42) 100%)'}} />
      <svg width={1920} height={1080} style={{position: 'absolute', inset: 0, opacity: 0.07, mixBlendMode: 'overlay'}}>
        <filter id="grain">
          <feTurbulence type="fractalNoise" baseFrequency="0.85" numOctaves={2} seed={f % 24} stitchTiles="stitch" />
          <feColorMatrix type="saturate" values="0" />
        </filter>
        <rect width={1920} height={1080} filter="url(#grain)" />
      </svg>
    </AbsoluteFill>
  );
};

// Letterbox bars for the story moments.
export const Letterbox: React.FC<{amount?: number}> = ({amount = 1}) => (
  <AbsoluteFill style={{pointerEvents: 'none'}}>
    <div style={{position: 'absolute', left: 0, right: 0, top: 0, height: 110 * amount, background: '#000'}} />
    <div style={{position: 'absolute', left: 0, right: 0, bottom: 0, height: 110 * amount, background: '#000'}} />
  </AbsoluteFill>
);

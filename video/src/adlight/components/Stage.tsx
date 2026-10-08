import React from 'react';
import {AbsoluteFill} from 'remotion';
import {P, display, text} from '../theme';
import {Phone} from './Phone';

// The studio set for the app shots: the unit's porcelain body, lit softly
// from the upper right, with the phone standing on the right third.
export const Studio: React.FC<{children?: React.ReactNode; tint?: string}> = ({children, tint}) => (
  <AbsoluteFill style={{background: `radial-gradient(ellipse 70% 80% at 72% 40%, #F7F7F5 0%, ${P.body} 55%, #DEDFDC 100%)`}}>
    {tint && <AbsoluteFill style={{background: tint}} />}
    {children}
  </AbsoluteFill>
);

export const StagePhone: React.FC<{children: React.ReactNode; x?: number; y?: number; scale?: number; rotate?: number; style?: React.CSSProperties}> = ({
  children,
  x = 1340,
  y = 62,
  scale = 1.12,
  rotate = 0,
  style,
}) => (
  <div style={{position: 'absolute', left: x, top: y, rotate: `${rotate}deg`, ...style}}>
    <Phone scale={scale}>{children}</Phone>
  </div>
);

// A point list on the left, each lit as the narration names it.
export const FeatureRow: React.FC<{icon: React.ReactNode; label: string; on: number; seen: number; appear: number; top: number}> = ({icon, label, on, seen, appear, top}) => (
  <div style={{position: 'absolute', left: 150, top, display: 'flex', alignItems: 'center', gap: 26, opacity: appear, translate: `${(1 - appear) * -30}px 0px`}}>
    <div
      style={{
        width: 84,
        height: 84,
        borderRadius: 24,
        background: on > 0.5 ? P.key : P.window,
        boxShadow: on > 0.5 ? `0 3px 0 ${P.keyLip}` : `inset 0 2.5px 1.5px -0.5px ${P.shade}, inset 0 -1px 0 ${P.glint}`,
        color: on > 0.5 ? '#FFFFFF' : seen > 0.5 ? P.ink : P.inkFaint,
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

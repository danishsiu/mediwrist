import React from 'react';
import {text} from '../theme';
import {usePal} from './PalContext';

// The app's screen at its own size in dp: Android status bar on top.
export const SCREEN_W = 360;
export const SCREEN_H = 828;
export const STATUS_H = 28;

/** An Android handset: slim dark frame, punch-hole camera, the screen in dp. */
export const Phone: React.FC<{children: React.ReactNode; scale?: number; style?: React.CSSProperties; statusDark?: boolean; statusBg?: string}> = ({
  children,
  scale = 1,
  style,
  statusDark,
  statusBg,
}) => {
  const P = usePal();
  return (
  <div
    style={{
      width: (SCREEN_W + 20) * scale,
      height: (SCREEN_H + 20) * scale,
      position: 'relative',
      ...style,
    }}
  >
    <div
      style={{
        position: 'absolute',
        left: 0,
        top: 0,
        width: SCREEN_W + 20,
        height: SCREEN_H + 20,
        scale: String(scale),
        transformOrigin: 'top left',
        borderRadius: 46,
        padding: 10,
        boxSizing: 'border-box',
        background: 'linear-gradient(150deg, #3A3E44 0%, #17191C 45%, #2C2F34 100%)',
        boxShadow: '0 50px 90px -40px rgba(20,22,26,0.55), 0 24px 40px -24px rgba(20,22,26,0.4), inset 0 0 0 1.5px rgba(255,255,255,0.10)',
      }}
    >
      <div style={{width: SCREEN_W, height: SCREEN_H, borderRadius: 37, overflow: 'hidden', position: 'relative', background: P.body, fontFamily: text}}>
        <div style={{position: 'absolute', left: 0, right: 0, top: STATUS_H, bottom: 0}}>{children}</div>
        <StatusBar dark={statusDark ?? P.dark} bg={statusBg ?? P.body} />
        <div style={{position: 'absolute', top: 9, left: SCREEN_W / 2 - 6, width: 12, height: 12, borderRadius: 6, background: '#0B0C0E'}} />
      </div>
    </div>
  </div>
  );
};

const StatusBar: React.FC<{dark?: boolean; bg: string}> = ({dark, bg}) => {
  const c = dark ? '#FFFFFF' : '#1A1C1D';
  return (
    <div
      style={{
        position: 'absolute',
        top: 0,
        left: 0,
        right: 0,
        height: STATUS_H,
        background: bg,
        display: 'flex',
        justifyContent: 'space-between',
        alignItems: 'center',
        padding: '2px 22px 0 24px',
        boxSizing: 'border-box',
        color: c,
        fontFamily: text,
        fontWeight: 500,
        fontSize: 13,
      }}
    >
      <span>9:36</span>
      <div style={{display: 'flex', gap: 5, alignItems: 'center'}}>
        <svg width={14} height={11} viewBox="0 0 14 11">
          <path d="M7 11L0 3.2A10 10 0 0 1 14 3.2z" fill={c} />
        </svg>
        <svg width={11} height={11} viewBox="0 0 11 11">
          <path d="M11 0v11H0z" fill={c} />
        </svg>
        <div style={{width: 8, height: 13, borderRadius: 2, border: `1.5px solid ${c}`, position: 'relative', boxSizing: 'border-box'}}>
          <div style={{position: 'absolute', left: 1, right: 1, bottom: 1, height: '62%', background: c, borderRadius: 1}} />
        </div>
      </div>
    </div>
  );
};

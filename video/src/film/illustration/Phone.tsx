import React from 'react';
import {PHONE_BODY} from '../theme';

// The caregiver's phone: a plain raised body (a hard lip, no shadow) with
// the app's screen set into it. The screen is the real 360 x 800 dp layout,
// scaled.

export const PHONE = {
  bezel: 18,
  radius: 56,
  body: PHONE_BODY.body,
  lip: PHONE_BODY.lip,
  lipDepth: 6,
} as const;

export const phoneSize = (scale: number) => ({
  width: 360 * scale + PHONE.bezel * 2,
  height: 800 * scale + PHONE.bezel * 2,
});

export const Phone: React.FC<{
  scale: number;
  style?: React.CSSProperties;
  children: React.ReactNode;
}> = ({scale, style, children}) => {
  const {width, height} = phoneSize(scale);
  return (
    <div style={{position: 'absolute', width, height: height + PHONE.lipDepth, ...style}}>
      <div style={{position: 'absolute', left: 0, right: 0, top: PHONE.lipDepth, height, borderRadius: PHONE.radius, background: PHONE.lip}} />
      <div style={{position: 'absolute', left: 0, right: 0, top: 0, height, borderRadius: PHONE.radius, background: PHONE.body}} />
      <div
        style={{
          position: 'absolute',
          left: PHONE.bezel,
          top: PHONE.bezel,
          width: 360 * scale,
          height: 800 * scale,
          borderRadius: PHONE.radius - PHONE.bezel,
          overflow: 'hidden',
        }}
      >
        <div style={{width: 360, height: 800, scale: String(scale), transformOrigin: '0 0'}}>{children}</div>
      </div>
    </div>
  );
};

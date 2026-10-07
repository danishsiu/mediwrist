import React from 'react';
import {AbsoluteFill, useCurrentFrame} from 'remotion';
import {Band3D} from '../components/Band3D';

export const BandCheck: React.FC = () => {
  const f = useCurrentFrame();
  return (
    <AbsoluteFill style={{background: 'radial-gradient(ellipse at 50% 45%, #2A2C30 0%, #0D0E10 70%)'}}>
      <Band3D width={1920} height={1080} spin={-0.5 + f * 0.01} tilt={0.42} sweep={0.6} />
    </AbsoluteFill>
  );
};

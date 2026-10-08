import React from 'react';
import {AbsoluteFill, useCurrentFrame} from 'remotion';
import {easeInOut, k} from '../theme';
import {HomeRoom} from '../components/Home';
import {Elder} from '../components/Person';
import {Headline} from '../components/Headline';

// 0–8s. An ordinary morning at home, alone; a moment of unsteadiness.
export const S1Problem: React.FC = () => {
  const f = useCurrentFrame();
  const stride = 1 - k(f, [150, 178], [0, 1], easeInOut);
  const walked = k(f, [0, 178], [0, 1], (t) => t - 0.12 * t * t);
  const sway = Math.sin((f - 172) * 0.21) * 6.5 * k(f, [168, 182], [0, 1]) * (1 - k(f, [222, 250], [0, 1]));
  return (
    <AbsoluteFill style={{background: '#000'}}>
      <AbsoluteFill
        style={{
          scale: String(k(f, [0, 255], [1.02, 1.12], easeInOut)),
          translate: `${k(f, [0, 255], [30, -40], easeInOut)}px 0px`,
          transformOrigin: '32% 72%',
          opacity: k(f, [0, 18], [0, 1]),
        }}
      >
        <HomeRoom>
          <Elder x={330 + walked * 400} y={930} scale={1.15} phase={f * 0.16} stride={stride} tilt={sway} reach={k(f, [176, 192], [0, 0.35]) * (1 - k(f, [226, 250], [0, 1]))} />
        </HomeRoom>
      </AbsoluteFill>
      {/* the room cools and closes in as the moment turns */}
      <AbsoluteFill
        style={{
          background: 'radial-gradient(ellipse at 35% 60%, rgba(0,0,0,0) 35%, rgba(18,16,34,0.55) 100%)',
          opacity: k(f, [150, 200], [0.35, 1]),
        }}
      />
      <AbsoluteFill style={{background: 'linear-gradient(180deg, rgba(0,0,0,0) 62%, rgba(14,12,26,0.62) 100%)', opacity: k(f, [100, 125], [0, 1])}} />
      <Headline at={112} size={78} color="#FFFFFF" style={{right: 130, bottom: 110, textAlign: 'right', fontWeight: 500}}>
        What if help is needed
        <br />
        when no one is around?
      </Headline>
    </AbsoluteFill>
  );
};

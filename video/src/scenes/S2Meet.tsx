import React from 'react';
import {AbsoluteFill, useCurrentFrame} from 'remotion';
import {P, easeInOut, k} from '../theme';
import {Band3D} from '../components/Band3D';
import {Launch, VitalsScreen} from '../components/App';
import {Tile, Wordmark} from '../components/Logo';
import {Headline, Title} from '../components/Headline';
import {StagePhone, Studio} from '../components/Stage';

// 8–16s. On the hit: the band turns into the light. Then the name, the app.
export const S2Meet: React.FC = () => {
  const f = useCurrentFrame();
  const b = k(f, [100, 126], [0, 1], easeInOut);
  const hit = k(f, [0, 12], [1, 0]);
  return (
    <Studio>
      {/* hero: the band alone */}
      <AbsoluteFill style={{opacity: 1 - b, scale: String(1 + hit * 0.05)}}>
        <Band3D
          width={1920}
          height={1080}
          spin={k(f, [0, 125], [-1.5, -0.25], easeInOut)}
          tilt={k(f, [0, 125], [0.75, 0.42], easeInOut)}
          scale={k(f, [0, 125], [1.25, 1.05], easeInOut)}
          sweep={k(f, [20, 90], [-0.6, 1.8], easeInOut)}
          y={-0.55}
        />
      </AbsoluteFill>
      <AbsoluteFill style={{background: '#FFFFFF', opacity: hit * 0.55}} />
      <Title at={14} out={94} size={128} align="center" style={{left: 0, right: 0, top: 56}} lines={['Meet MediWrist.']} />

      {/* the lockup and the app */}
      <AbsoluteFill style={{opacity: b}}>
        <div style={{position: 'absolute', left: 150, top: 330, display: 'flex', alignItems: 'center', gap: 34}}>
          <div style={{scale: String(k(f, [110, 138], [0.7, 1])), opacity: k(f, [110, 124], [0, 1])}}>
            <Tile size={132} draw={k(f, [112, 154], [0, 1], easeInOut)} />
          </div>
          <div style={{opacity: k(f, [126, 144], [0, 1]), translate: `${k(f, [126, 154], [-28, 0])}px 0px`}}>
            <Wordmark size={136} />
          </div>
        </div>
        <Headline at={146} kind="body" size={50} color={P.inkSoft} style={{left: 150, top: 520, width: 860}}>
          Smart wearable health monitoring for safer, connected care.
        </Headline>
        <div style={{position: 'absolute', left: 760, top: 560, width: 760, height: 520, opacity: k(f, [112, 134], [0, 1])}}>
          <Band3D width={760} height={520} spin={k(f, [100, 255], [0.2, 0.9], easeInOut)} tilt={0.45} scale={0.95} y={-0.15} />
        </div>
        <StagePhone y={62 + k(f, [104, 146], [90, 0])} turn={k(f, [104, 255], [-22, -8], easeInOut)} style={{opacity: k(f, [104, 120], [0, 1])}}>
          <VitalsScreen hr={72} spo2={98} ringDrawn={k(f, [176, 196], [0, 1])} />
          <div style={{position: 'absolute', inset: 0, opacity: 1 - k(f, [166, 178], [0, 1])}}>
            <Launch draw={k(f, [116, 160], [0, 1], easeInOut)} />
          </div>
        </StagePhone>
      </AbsoluteFill>
    </Studio>
  );
};

import React from 'react';
import {AbsoluteFill, useCurrentFrame} from 'remotion';
import {P, easeInOut, k} from '../theme';
import {BandProduct, WristCloseUp} from '../components/Wristband';
import {Launch, VitalsScreen} from '../components/LatestApp';
import {Wordmark} from '../components/Logo';
import {LogoWrite} from '../../film/components/LogoWrite';
import {Headline} from '../components/Headline';
import {StagePhone, Studio} from '../components/Stage';

// 8–16s. On the beat: the band on the wrist, then the band, the app and the name.
export const S2Meet: React.FC = () => {
  const f = useCurrentFrame();
  const b = k(f, [104, 128], [0, 1], easeInOut);
  const hit = k(f, [0, 10], [1, 0]);
  return (
    <Studio>
      <AbsoluteFill
        style={{
          opacity: 1 - b,
          scale: String(k(f, [0, 125], [1.22, 1.02], easeInOut) * (1 + hit * 0.04)),
          rotate: `${k(f, [0, 125], [-5, 0], easeInOut)}deg`,
          translate: `${k(f, [0, 125], [-80, 0], easeInOut)}px 0px`,
        }}
      >
        <WristCloseUp sweep={k(f, [16, 80], [-0.2, 1.2], easeInOut)} ledGlow={0.75 + 0.25 * Math.sin(f * 0.15)} />
      </AbsoluteFill>
      <AbsoluteFill style={{background: '#FFFFFF', opacity: hit * 0.7}} />
      <Headline at={10} out={100} size={128} style={{left: 150, top: 120}}>
        Meet MediWrist.
      </Headline>

      <AbsoluteFill style={{opacity: b}}>
        <Studio />
        <div style={{position: 'absolute', left: 150, top: 330, display: 'flex', alignItems: 'center', gap: 34}}>
          <div style={{scale: String(k(f, [112, 140], [0.85, 1])), opacity: k(f, [112, 126], [0, 1])}}>
            <LogoWrite height={116} written={k(f, [114, 156], [0, 1], easeInOut)} />
          </div>
          <div style={{opacity: k(f, [128, 146], [0, 1]), translate: `${k(f, [128, 156], [-28, 0])}px 0px`}}>
            <Wordmark size={136} />
          </div>
        </div>
        <Headline at={148} kind="body" size={50} color={P.inkSoft} style={{left: 150, top: 520, width: 860}}>
          Smart wearable health monitoring for safer, connected care.
        </Headline>
        <div style={{position: 'absolute', left: 1000, top: 700, translate: `${k(f, [116, 170], [-70, 0])}px 0px`, opacity: k(f, [116, 136], [0, 1])}}>
          <BandProduct size={330} tilt={k(f, [110, 255], [-8, 2], easeInOut)} sweep={k(f, [160, 220], [-0.2, 1.2], easeInOut)} />
        </div>
        <StagePhone y={62 + k(f, [108, 150], [90, 0])} rotate={k(f, [108, 255], [4, 0], easeInOut)} style={{opacity: k(f, [108, 124], [0, 1])}}>
          <VitalsScreen hr={72} spo2={98} ringDrawn={k(f, [176, 196], [0, 1])} />
          {f < 182 ? <Launch draw={k(f, [118, 160], [0, 1], easeInOut)} lift={k(f, [164, 180], [0, 1], easeInOut)} /> : null}
        </StagePhone>
      </AbsoluteFill>
    </Studio>
  );
};


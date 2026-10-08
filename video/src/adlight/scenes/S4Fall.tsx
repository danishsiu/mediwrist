import React from 'react';
import {AbsoluteFill, useCurrentFrame} from 'remotion';
import {P, easeIn, easeInOut, k, text} from '../theme';
import {HomeRoom, Kitchen} from '../components/Home';
import {Carer, Elder} from '../components/Person';
import {WristCloseUp} from '../components/Wristband';
import {HeadsUp, VitalsScreen} from '../components/LatestApp';
import {Headline} from '../components/Headline';
import {StagePhone, Studio} from '../components/Stage';

export const NOTIFY = 150; // the push reaches the caregiver's phone
export const FALL_UI = 255; // Vitals turns to its fall face

// 29–41s. The fall, the band feeling it, the caregiver's phone lighting up.
export const S4Fall: React.FC = () => {
  const f = useCurrentFrame();
  const fall = k(f, [48, 72], [0, 0.42], easeIn);
  const shake = f > 62 && f < 74 ? Math.sin(f * 2.3) * 6 : 0;
  const wrist = k(f, [70, 74], [0, 1]) * (1 - k(f, [138, 148], [0, 1]));
  const kitchen = k(f, [138, 148], [0, 1]) * (1 - k(f, [228, 240], [0, 1]));
  const phone = k(f, [228, 240], [0, 1]);
  const alarm = k(f, [NOTIFY, NOTIFY + 10], [0, 1]);
  return (
    <AbsoluteFill style={{background: '#000'}}>
      <AbsoluteFill
        style={{
          scale: String(k(f, [0, 75], [1.08, 1.18], easeInOut)),
          transformOrigin: '50% 75%',
          translate: `${shake}px ${shake * 0.6}px`,
          filter: `blur(${k(f, [58, 72], [0, 5], easeIn)}px)`,
        }}
      >
        <HomeRoom light={0.8}>
          <Elder
            x={700 + k(f, [0, 50], [0, 140], (t) => t)}
            y={930}
            scale={1.15}
            phase={Math.min(f, 50) * 0.17}
            stride={1 - k(f, [38, 50], [0, 1])}
            tilt={-6 * k(f, [34, 48], [0, 1], easeInOut) * (1 - fall)}
            fall={fall}
            reach={k(f, [44, 66], [0, 1])}
            bandLight={f > 64 ? P.danger : P.safe}
          />
        </HomeRoom>
      </AbsoluteFill>
      <AbsoluteFill style={{background: 'radial-gradient(ellipse at 50% 60%, rgba(0,0,0,0) 40%, rgba(40,8,12,0.5) 100%)', opacity: k(f, [54, 70], [0, 1])}} />

      {/* the band registers the impact */}
      <AbsoluteFill style={{opacity: wrist, background: 'radial-gradient(ellipse at 55% 50%, #FFFFFF 0%, #F2E6E5 75%)'}}>
        <AbsoluteFill style={{scale: String(k(f, [70, 148], [1.3, 1.08], easeInOut))}}>
          <WristCloseUp led={P.danger} ledGlow={1.2 + 0.3 * Math.sin(f * 0.6)} ripple={((((f - 72) / 34) % 1) + 1) % 1} rippleColor={P.danger} />
        </AbsoluteFill>
        <Headline at={80} size={124} color={P.dangerInk} style={{left: 150, top: 110}}>
          Fall Detected
        </Headline>
        <div
          style={{
            position: 'absolute',
            left: 150,
            top: 262,
            display: 'flex',
            alignItems: 'center',
            gap: 16,
            fontFamily: text,
            fontWeight: 600,
            fontSize: 40,
            color: P.ink,
            opacity: k(f, [92, 106], [0, 1]),
          }}
        >
          <span style={{width: 16, height: 16, borderRadius: 8, background: P.danger}} />
          Sudden impact on the wristband
        </div>
      </AbsoluteFill>

      {/* meanwhile, the caregiver */}
      <AbsoluteFill style={{opacity: kitchen}}>
        <AbsoluteFill style={{scale: String(k(f, [138, 240], [1.0, 1.22], easeInOut)), transformOrigin: '60% 45%'}}>
          <Kitchen>
            <circle cx={1185} cy={420} r={160} fill="#FFFFFF" opacity={alarm * 0.3 * (0.8 + 0.2 * Math.sin(f * 0.5))} filter="blur(30px)" />
            <Carer x={1000} y={1010} scale={1.45} look={k(f, [NOTIFY + 4, NOTIFY + 16], [0, 1])} alarm={alarm} screenGlow={alarm > 0.5 ? '#FFFFFF' : '#C9D3DD'} />
          </Kitchen>
        </AbsoluteFill>
        <Headline at={NOTIFY + 6} size={112} color={P.dangerInk} style={{left: 150, top: 110}}>
          Emergency Alert
        </Headline>
      </AbsoluteFill>

      {/* the caregiver's phone */}
      <AbsoluteFill style={{opacity: phone}}>
        <Studio>
          <Headline at={232} size={112} color={P.dangerInk} style={{left: 150, top: 330}}>
            Emergency Alert
          </Headline>
          <Headline at={248} kind="body" size={48} color={P.ink} style={{left: 150, top: 470, width: 860}}>
            Fall detected — Patient requires attention.
          </Headline>
          <StagePhone rotate={k(f, [228, 375], [-2, 0.5], easeInOut)} style={{scale: String(k(f, [228, 250], [0.96, 1]))}}>
            <VitalsScreen hr={73} spo2={98} fall={k(f, [FALL_UI, FALL_UI + 10], [0, 1])} />
            <HeadsUp slide={k(f, [234, 248], [0, 1]) * (1 - k(f, [330, 344], [0, 1], easeIn))} />
          </StagePhone>
        </Studio>
      </AbsoluteFill>
    </AbsoluteFill>
  );
};

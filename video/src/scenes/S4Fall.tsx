import React from 'react';
import {AbsoluteFill, useCurrentFrame} from 'remotion';
import {P, easeIn, easeInOut, k, text} from '../theme';
import {Band3D} from '../components/Band3D';
import {HeadsUp, VitalsScreen} from '../components/App';
import {Headline, Title} from '../components/Headline';
import {StagePhone, Studio} from '../components/Stage';

export const JOLT = 52; // the impact
export const NOTIFY = 150; // the push reaches the caregiver's phone
export const FALL_UI = 255; // Vitals turns to its fall face
const RED = '#EF675D';

// 29–41s. The band feels the fall; the alert crosses to the caregiver.
export const S4Fall: React.FC = () => {
  const f = useCurrentFrame();
  const hitAmt = k(f, [JOLT, JOLT + 3], [0, 1]) * (1 - k(f, [JOLT + 3, JOLT + 26], [0, 1]));
  const shake = Math.sin(f * 2.1) * hitAmt;
  const red = f >= JOLT + 2;
  const toSide = k(f, [128, 158], [0, 1], easeInOut);
  const phone = k(f, [140, 166], [0, 1], easeInOut);
  const signal = k(f, [132, 150], [0, 1]);
  const ring = (o: number) => ((((f - JOLT - 2) / 36 + o) % 1) + 1) % 1;
  return (
    <Studio light={red ? 'rgba(239,103,93,0.10)' : undefined}>
      {/* the band, calm, then the impact */}
      <AbsoluteFill
        style={{
          translate: `${-toSide * 600}px ${toSide * 300}px`,
          scale: String(1 - toSide * 0.6),
          filter: `blur(${hitAmt * 4}px)`,
        }}
      >
        {red &&
          [0, 0.33, 0.66].map((o) => (
            <div
              key={o}
              style={{
                position: 'absolute',
                left: 960 - 160,
                top: 470 - 160,
                width: 320,
                height: 320,
                borderRadius: 160,
                border: `4px solid ${RED}`,
                scale: String(1 + ring(o) * 2.4),
                opacity: (1 - ring(o)) * 0.6,
              }}
            />
          ))}
        <Band3D
          width={1920}
          height={1080}
          spin={k(f, [0, 128], [-0.7, -0.35], easeInOut) + shake * 0.25}
          tilt={0.48 + shake * 0.12}
          shake={shake}
          scale={k(f, [0, JOLT], [1.05, 1.18], easeInOut)}
          led={red ? RED : P.safe}
          ledPower={red ? 1.4 + 0.4 * Math.sin(f * 0.7) : 1}
          y={-0.45}
        />
      </AbsoluteFill>
      <AbsoluteFill style={{background: RED, opacity: hitAmt * 0.18}} />

      <Title at={JOLT + 14} out={126} size={128} color={RED} align="center" style={{left: 0, right: 0, top: 50}} lines={['Fall Detected']} />
      <div
        style={{
          position: 'absolute',
          left: 0,
          right: 0,
          top: 900,
          textAlign: 'center',
          fontFamily: text,
          fontWeight: 500,
          fontSize: 40,
          color: P.ink,
          opacity: k(f, [JOLT + 30, JOLT + 44], [0, 1]) * (1 - k(f, [124, 134], [0, 1])),
        }}
      >
        Sudden impact detected by the wristband
      </div>

      {/* the alert travels to the caregiver's phone */}
      <svg width={1920} height={1080} style={{position: 'absolute', inset: 0, opacity: signal * (1 - k(f, [190, 210], [0, 1]))}}>
        <path d="M 380 760 C 800 640, 1100 420, 1360 480" fill="none" stroke={RED} strokeOpacity={0.35} strokeWidth={3} strokeDasharray="2 14" strokeLinecap="round" />
        {[0, 0.25, 0.5, 0.75].map((o) => {
          const t = ((f - 132) / 26 + o) % 1;
          const x = (1 - t) ** 3 * 380 + 3 * (1 - t) ** 2 * t * 800 + 3 * (1 - t) * t * t * 1100 + t ** 3 * 1360;
          const y = (1 - t) ** 3 * 760 + 3 * (1 - t) ** 2 * t * 640 + 3 * (1 - t) * t * t * 420 + t ** 3 * 480;
          return <circle key={o} cx={x} cy={y} r={9} fill={RED} opacity={Math.sin(Math.PI * t)} />;
        })}
      </svg>
      <AbsoluteFill style={{opacity: phone}}>
        <div style={{position: 'absolute', left: 1340, top: 18, width: 425, textAlign: 'center', fontFamily: text, fontWeight: 600, fontSize: 22, letterSpacing: 4, color: P.inkFaint}}>
          CAREGIVER’S PHONE
        </div>
        <Title at={NOTIFY + 4} size={112} color={RED} style={{left: 150, top: 290}} lines={['Emergency Alert']} />
        <Headline at={NOTIFY + 22} kind="body" size={48} color={P.ink} style={{left: 150, top: 440, width: 860}}>
          Fall detected — Patient requires attention.
        </Headline>
        <StagePhone y={62 + (1 - phone) * 80} turn={k(f, [140, 375], [-16, -6], easeInOut)}>
          <VitalsScreen hr={73} spo2={98} fall={k(f, [FALL_UI, FALL_UI + 10], [0, 1])} />
          <HeadsUp slide={k(f, [NOTIFY, NOTIFY + 14], [0, 1]) * (1 - k(f, [330, 344], [0, 1], easeIn))} />
        </StagePhone>
      </AbsoluteFill>
    </Studio>
  );
};

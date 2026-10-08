import React from 'react';
import {AbsoluteFill, useCurrentFrame} from 'remotion';
import {P, easeInOut, k} from '../theme';
import {BandProduct} from '../components/Wristband';
import {TrendsScreen, VitalsScreen} from '../components/LatestApp';
import {Headline} from '../components/Headline';
import {FeatureRow, StagePhone, Studio} from '../components/Stage';
import {FavoriteBorder, MotionGlyph, WaterDrop} from '../components/Icons';

// Frames where the narration names each one: "heart rate", "blood oxygen",
// "…watching for sudden falls".
const LIT = {hr: [62, 100], spo2: [100, 140], motion: [165, 216]} as const;
// Readings as they arrive: [frame, heart rate, blood oxygen].
const READINGS: [number, number, number][] = [
  [0, 72, 98],
  [128, 74, 98],
  [168, 74, 97],
  [196, 73, 98],
];
const TAP = 222;

// The band's pod → the phone: readings travel as a stream of soft dots.
const Stream: React.FC<{f: number; on: number}> = ({f, on}) => {
  const a = {x: 1010, y: 905};
  const c = {x: 1180, y: 640};
  const b = {x: 1370, y: 560};
  const at = (t: number) => ({
    x: (1 - t) * (1 - t) * a.x + 2 * (1 - t) * t * c.x + t * t * b.x,
    y: (1 - t) * (1 - t) * a.y + 2 * (1 - t) * t * c.y + t * t * b.y,
  });
  return (
    <svg width={1920} height={1080} style={{position: 'absolute', inset: 0, opacity: on}}>
      <path d={`M ${a.x} ${a.y} Q ${c.x} ${c.y} ${b.x} ${b.y}`} stroke={P.accent} strokeOpacity={0.3} strokeWidth={3} strokeDasharray="2 12" strokeLinecap="round" fill="none" />
      {Array.from({length: 10}, (_, i) => {
        const t = (((f * 0.016 + i / 10) % 1) + 1) % 1;
        const p = at(t);
        return <circle key={i} cx={p.x} cy={p.y} r={i % 3 === 0 ? 8 : 5.5} fill={i % 3 === 0 ? P.safe : P.accent} opacity={Math.sin(Math.PI * t) * 0.9} />;
      })}
    </svg>
  );
};

const span = (f: number, [a, b]: readonly [number, number]) => k(f, [a, a + 8], [0, 1]) * (1 - k(f, [b, b + 8], [0, 1]));

// 16–29s. Live readings from the band; the Trend key opens their history.
export const S3Monitor: React.FC = () => {
  const f = useCurrentFrame();
  const idx = READINGS.filter(([at]) => f >= at).length - 1;
  const [at, hr, spo2] = READINGS[idx];
  const prev = READINGS[Math.max(0, idx - 1)];
  const roll = idx === 0 ? 1 : k(f, [at, at + 7], [0, 1], easeInOut);
  const lit = (Object.keys(LIT) as (keyof typeof LIT)[]).find((key) => span(f, LIT[key]) > 0.01) ?? null;
  const trends = k(f, [TAP + 6, TAP + 18], [0, 1], easeInOut);
  const beyond = k(f, [300, 318], [0, 1]);
  return (
    <Studio>
      <AbsoluteFill style={{scale: String(k(f, [0, 300], [1.0, 1.035], easeInOut)), transformOrigin: '75% 55%'}}>
        <Stream f={f} on={k(f, [20, 46], [0, 1]) * (1 - trends)} />
        <div style={{position: 'absolute', left: 820, top: 770, opacity: k(f, [0, 20], [0, 1]) * (1 - trends * 0.6), translate: `0px ${Math.sin(f * 0.05) * 6}px`}}>
          <BandProduct size={290} tilt={-6} />
        </div>
        <StagePhone rotate={k(f, [0, 300], [-1.5, 0.5], easeInOut)}>
          <div style={{position: 'absolute', inset: 0, translate: `${-trends * 70}px 0px`, opacity: 1 - trends}}>
            <VitalsScreen
              hr={hr}
              hrPrev={prev[1]}
              spo2={spo2}
              spo2Prev={prev[2]}
              roll={roll}
              lit={lit}
              litAmount={lit ? span(f, LIT[lit]) : 0}
              trendDown={k(f, [TAP - 4, TAP], [0, 1]) * (1 - k(f, [TAP + 4, TAP + 8], [0, 1]))}
            />
          </div>
          {trends > 0 && (
            <div style={{position: 'absolute', inset: 0, translate: `${(1 - trends) * 70}px 0px`, opacity: trends}}>
              <TrendsScreen draw={k(f, [TAP + 14, TAP + 80], [0.05, 1], easeInOut)} />
            </div>
          )}
          {/* the caregiver's tap on Trend */}
          <div
            style={{
              position: 'absolute',
              left: 103,
              top: 372,
              width: 44,
              height: 44,
              borderRadius: 22,
              background: 'rgba(26,28,29,0.18)',
              border: '2px solid rgba(255,255,255,0.8)',
              opacity: k(f, [TAP - 10, TAP - 4], [0, 1]) * (1 - k(f, [TAP + 4, TAP + 14], [0, 1])),
              scale: String(k(f, [TAP - 10, TAP], [1.4, 1]) + k(f, [TAP, TAP + 14], [0, 0.6])),
            }}
          />
        </StagePhone>
      </AbsoluteFill>

      <div style={{opacity: 1 - beyond}}>
        <Headline at={4} size={80} style={{left: 150, top: 150, whiteSpace: 'nowrap'}}>
          Real-Time Health Monitoring
        </Headline>
        <Headline at={22} kind="body" size={44} color={P.inkSoft} style={{left: 150, top: 262, width: 960}}>
          Monitor vital health information in real time.
        </Headline>
        <FeatureRow top={430} icon={<FavoriteBorder size={42} color="currentColor" />} label="Heart Rate" on={span(f, LIT.hr)} seen={k(f, [LIT.hr[0], LIT.hr[0] + 6], [0, 1])} appear={k(f, [44, 64], [0, 1])} />
        <FeatureRow top={550} icon={<WaterDrop size={42} color="currentColor" />} label="Blood Oxygen" on={span(f, LIT.spo2)} seen={k(f, [LIT.spo2[0], LIT.spo2[0] + 6], [0, 1])} appear={k(f, [50, 70], [0, 1])} />
        <FeatureRow top={670} icon={<MotionGlyph size={42} color="currentColor" />} label="Fall Detection" on={span(f, LIT.motion)} seen={k(f, [LIT.motion[0], LIT.motion[0] + 6], [0, 1])} appear={k(f, [56, 76], [0, 1])} />
      </div>
      <Headline at={304} size={104} style={{left: 150, top: 380, width: 900}}>
        But MediWrist goes
        <br />
        <span style={{color: P.accent}}>beyond monitoring.</span>
      </Headline>
    </Studio>
  );
};

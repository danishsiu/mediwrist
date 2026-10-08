import React from 'react';
import {AbsoluteFill, useCurrentFrame} from 'remotion';
import {P, display, easeInOut, k, text} from '../theme';
import {Avatar} from '../components/Person';
import {BandProduct} from '../components/Wristband';
import {Phone} from '../components/Phone';
import {VitalsScreen} from '../components/LatestApp';
import {Wordmark} from '../components/Logo';
import {LogoWrite} from '../../film/components/LogoWrite';
import {Headline} from '../components/Headline';
import {Call} from '../components/Icons';
import {Studio} from '../components/Stage';

const XS = [250, 605, 960, 1315, 1670];
const Y = 480;
const R = 125;
export const LOGO = 105; // on the score's final impact

const Node: React.FC<{f: number; i: number; label: string; children: React.ReactNode}> = ({f, i, label, children}) => {
  const a = k(f, [i * 10, i * 10 + 18], [0, 1]);
  return (
    <div style={{position: 'absolute', left: XS[i] - R, top: Y - R, width: R * 2, opacity: a, scale: String(0.85 + 0.15 * a)}}>
      <div
        style={{
          width: R * 2,
          height: R * 2,
          borderRadius: R,
          background: P.window,
          boxShadow: `inset 0 4px 3px -1px ${P.shade}, inset 0 -1.5px 0 ${P.glint}`,
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          overflow: 'hidden',
        }}
      >
        {children}
      </div>
      <div style={{marginTop: 26, textAlign: 'center', fontFamily: display, fontWeight: 500, fontSize: 38, color: P.ink, whiteSpace: 'nowrap', marginLeft: -80, marginRight: -80}}>
        {label}
      </div>
    </div>
  );
};

// 51–60s. Patient → band → app → caregiver → call; then the name.
export const S6Final: React.FC = () => {
  const f = useCurrentFrame();
  const out = k(f, [LOGO - 6, LOGO + 12], [0, 1], easeInOut);
  const line = k(f, [8, 64], [0, 1], easeInOut);
  const pulse = ((f - 16) / 46) % 1;
  return (
    <Studio>
      <AbsoluteFill style={{opacity: 1 - out, scale: String(1 - out * 0.06), filter: `blur(${out * 10}px)`}}>
        <svg width={1920} height={1080} style={{position: 'absolute', inset: 0}}>
          <line x1={XS[0]} y1={Y} x2={XS[0] + (XS[4] - XS[0]) * line} y2={Y} stroke={P.accent} strokeWidth={5} strokeLinecap="round" />
          {f > 16 && <circle cx={XS[0] + (XS[4] - XS[0]) * pulse} cy={Y} r={13} fill={P.safe} opacity={Math.sin(Math.PI * pulse)} />}
        </svg>
        <Node f={f} i={0} label="Patient">
          <Avatar size={R * 2} kind="patient" />
        </Node>
        <Node f={f} i={1} label="MediWrist Band">
          <BandProduct size={190} />
        </Node>
        <Node f={f} i={2} label="Mobile App">
          <div style={{marginTop: 6}}>
            <Phone scale={0.25}>
              <VitalsScreen hr={73} spo2={98} />
            </Phone>
          </div>
        </Node>
        <Node f={f} i={3} label="Caregiver">
          <Avatar size={R * 2} kind="caregiver" />
        </Node>
        <Node f={f} i={4} label="Emergency Call">
          <div style={{width: 150, height: 150, borderRadius: 75, background: P.dangerKey, boxShadow: `0 3px 0 ${P.dangerLip}`, display: 'flex', alignItems: 'center', justifyContent: 'center'}}>
            <Call size={70} color="#FFFFFF" />
          </div>
        </Node>
        <Headline at={2} kind="eyebrow" size={30} color={P.inkSoft} style={{left: 0, right: 0, top: 190, textAlign: 'center'}}>
          Always connected
        </Headline>
      </AbsoluteFill>

      <AbsoluteFill style={{alignItems: 'center', justifyContent: 'center', opacity: k(f, [LOGO, LOGO + 10], [0, 1])}}>
        <div style={{display: 'flex', alignItems: 'center', gap: 40, translate: `0px ${k(f, [LOGO, LOGO + 50], [20, -40])}px`, scale: String(k(f, [LOGO, LOGO + 30], [0.92, 1]))}}>
          <LogoWrite height={150} written={k(f, [LOGO + 2, LOGO + 42], [0, 1], easeInOut)} />
          <div style={{opacity: k(f, [LOGO + 10, LOGO + 26], [0, 1]), translate: `${k(f, [LOGO + 10, LOGO + 36], [-30, 0])}px 0px`}}>
            <Wordmark size={172} />
          </div>
        </div>
        <div
          style={{
            position: 'absolute',
            top: 650,
            fontFamily: text,
            fontWeight: 500,
            fontSize: 60,
            color: P.inkSoft,
            opacity: k(f, [150, 170], [0, 1]),
            translate: `0px ${k(f, [150, 174], [20, 0])}px`,
          }}
        >
          Peace of mind, wherever you are.
        </div>
      </AbsoluteFill>
      <AbsoluteFill style={{background: '#FFFFFF', opacity: k(f, [236, 266], [0, 1], easeInOut)}} />
    </Studio>
  );
};

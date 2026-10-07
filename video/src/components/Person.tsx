import React from 'react';
import {C, P} from '../theme';

const D = Math.PI / 180;
const HAIR = '#D9D8DE';
const HAIR_SHADE = '#BDBCC6';
const TOP = '#A9745D';
const TOP_SHADE = '#8C5C48';
const TROUSER = '#4F566B';
const TROUSER_SHADE = '#3B4155';
const SHOE = '#2C2F3B';

type Pt = [number, number];
const add = (a: Pt, len: number, ang: number): Pt => [a[0] + len * Math.sin(ang), a[1] + len * Math.cos(ang)];

/**
 * An elderly patient seen side-on, facing right, feet on the ground at (x, y).
 * phase drives the walk cycle; tilt sways the whole body about the feet;
 * fall (0..1) folds them gently down onto the floor; reach lifts the arms to
 * brace. bandColor lights the wristband's sensor.
 */
export const Elder: React.FC<{
  x: number;
  y: number;
  scale?: number;
  phase: number;
  stride?: number;
  tilt?: number;
  fall?: number;
  reach?: number;
  bandLight?: string;
}> = ({x, y, scale = 1, phase, stride = 1, tilt = 0, fall = 0, reach = 0, bandLight = P.safe}) => {
  const T = 118;
  const S = 112;
  const H: Pt = [0, 0];
  const leg = (ph: number) => {
    const a = 20 * stride * Math.sin(ph) * D + fall * 35 * D;
    const bend = (6 + 24 * stride * Math.max(0, Math.sin(ph - 1.1))) * D + fall * 80 * D;
    const knee = add(H, T, a);
    const ankle = add(knee, S, a - bend);
    return {knee, ankle, footAng: Math.max(-0.4, Math.min(0.3, -(a - bend) * 0.4))};
  };
  const front = leg(phase);
  const back = leg(phase + Math.PI);
  const lift = Math.max(front.ankle[1], back.ankle[1]);

  const shoulder: Pt = [10, -146];
  const arm = (ph: number) => {
    const a = (-16 * stride * Math.sin(ph) + 8) * D + reach * 70 * D;
    const elbow = add(shoulder, 92, a);
    const wrist = add(elbow, 84, a + (22 - reach * 10) * D);
    return {elbow, wrist};
  };
  const fArm = arm(phase + Math.PI);
  const bArm = arm(phase);

  const limb = (pts: Pt[], color: string, w: number) => (
    <polyline points={pts.map((p) => p.join(',')).join(' ')} fill="none" stroke={color} strokeWidth={w} strokeLinecap="round" strokeLinejoin="round" />
  );
  const shoe = (ankle: Pt, ang: number, color: string) => (
    <g transform={`translate(${ankle[0]} ${ankle[1]}) rotate(${ang / D})`}>
      <rect x={-12} y={-6} width={46} height={20} rx={10} fill={color} />
    </g>
  );
  const head: Pt = [30, -212];
  const wristAng = Math.atan2(fArm.wrist[0] - fArm.elbow[0], fArm.wrist[1] - fArm.elbow[1]);
  const bandAt: Pt = add(fArm.elbow, 66, wristAng);

  return (
    <g transform={`translate(${x} ${y}) scale(${scale}) rotate(${tilt + fall * 76} 10 0) translate(0 ${-lift})`}>
      {/* soft contact shadow stays on the floor plane */}
      <ellipse cx={14} cy={lift + 6} rx={90 * (1 - fall * 0.3)} ry={10} fill="rgba(60,40,20,0.14)" transform={`rotate(${-(tilt + fall * 76)} 10 ${lift})`} />
      {limb([shoulder, bArm.elbow, bArm.wrist], TOP_SHADE, 26)}
      <circle cx={bArm.wrist[0]} cy={bArm.wrist[1]} r={11} fill={C.skinShade} />
      {limb([H, back.knee, back.ankle], TROUSER_SHADE, 32)}
      {shoe(back.ankle, back.footAng, '#20232D')}
      {limb([H, front.knee, front.ankle], TROUSER, 32)}
      {shoe(front.ankle, front.footAng, SHOE)}
      {/* cardigan */}
      <path
        d="M -24 -160 Q 12 -176 40 -152 Q 52 -100 40 -40 L 36 14 Q 0 22 -34 12 Q -44 -60 -40 -120 Q -36 -150 -24 -160 Z"
        fill={TOP}
      />
      <path d="M 26 -150 Q 36 -100 30 -40 L 28 12" stroke={TOP_SHADE} strokeWidth={3} fill="none" opacity={0.6} />
      {[-120, -88, -56].map((yy) => (
        <circle key={yy} cx={33 - (yy + 120) * 0.02} cy={yy} r={3} fill="#EADBC8" />
      ))}
      {/* neck and head */}
      <rect x={14} y={-186} width={22} height={26} rx={8} fill={C.skinShade} />
      <circle cx={head[0]} cy={head[1]} r={36} fill={C.skin} />
      <path d={`M ${head[0] + 30} ${head[1] - 20} Q ${head[0] + 10} ${head[1] - 48} ${head[0] - 22} ${head[1] - 34} Q ${head[0] - 42} ${head[1] - 14} ${head[0] - 34} ${head[1] + 18} Q ${head[0] - 20} ${head[1] + 10} ${head[0] - 14} ${head[1] - 6} Q ${head[0] + 8} ${head[1] - 26} ${head[0] + 30} ${head[1] - 20} Z`} fill={HAIR} />
      <circle cx={head[0] - 30} cy={head[1] - 22} r={12} fill={HAIR_SHADE} />
      <ellipse cx={head[0] - 6} cy={head[1] + 2} rx={6} ry={9} fill={C.skinShade} />
      <path d={`M ${head[0] + 34} ${head[1] - 2} l 8 10 l -8 2`} fill={C.skin} />
      <rect x={head[0] + 14} y={head[1] - 8} width={18} height={11} rx={4} fill="none" stroke="#5A4E4A" strokeWidth={2.5} />
      <line x1={head[0] - 2} y1={head[1] - 4} x2={head[0] + 14} y2={head[1] - 3} stroke="#5A4E4A" strokeWidth={2.5} />
      <path d={`M ${head[0] + 26} ${head[1] + 18} q 6 2 10 -2`} stroke="#9C6B57" strokeWidth={2.5} fill="none" strokeLinecap="round" />
      {/* near arm, with the MediWrist band */}
      {limb([shoulder, fArm.elbow, fArm.wrist], TOP, 27)}
      <circle cx={fArm.wrist[0]} cy={fArm.wrist[1]} r={12} fill={C.skin} />
      <g transform={`translate(${bandAt[0]} ${bandAt[1]}) rotate(${-wristAng / D})`}>
        <rect x={-15} y={-7} width={30} height={14} rx={6} fill={C.band} />
        <circle cx={6} cy={0} r={3.2} fill={bandLight} />
      </g>
    </g>
  );
};

// Head-and-shoulders portrait in a circle, for the app and the closing shot.
export const Avatar: React.FC<{size: number; kind: 'patient' | 'caregiver'}> = ({size, kind}) => {
  const patient = kind === 'patient';
  return (
    <svg width={size} height={size} viewBox="0 0 100 100" style={{display: 'block'}}>
      <defs>
        <clipPath id={`av-${kind}`}>
          <circle cx={50} cy={50} r={50} />
        </clipPath>
      </defs>
      <g clipPath={`url(#av-${kind})`}>
        <rect width={100} height={100} fill={patient ? '#EFE6DC' : '#E2E6EA'} />
        <path d="M 12 104 Q 14 72 50 70 Q 86 72 88 104 Z" fill={patient ? TOP : '#3F5C80'} />
        {!patient && <path d="M 40 70 L 50 84 L 60 70 Z" fill="#E9EEF8" />}
        <rect x={42} y={56} width={16} height={16} rx={6} fill={C.skinShade} />
        {!patient && <ellipse cx={50} cy={34} rx={25} ry={27} fill="#2F2622" />}
        <ellipse cx={50} cy={42} rx={20} ry={22} fill={patient ? C.skin : '#C98E6B'} />
        {patient ? (
          <path d="M 30 42 Q 26 20 46 17 Q 66 14 72 34 Q 70 28 58 27 Q 42 26 34 36 Z" fill={HAIR} />
        ) : (
          <path d="M 29 42 Q 28 20 50 18 Q 72 20 71 42 Q 66 28 50 27 Q 36 28 29 42 Z" fill="#2F2622" />
        )}
        {patient && (
          <g stroke="#5A4E4A" strokeWidth={1.8} fill="none">
            <rect x={36} y={39} width={11} height={8} rx={3} />
            <rect x={53} y={39} width={11} height={8} rx={3} />
            <line x1={47} y1={42} x2={53} y2={42} />
          </g>
        )}
        <circle cx={41.5} cy={43} r={1.7} fill="#3A2E2A" />
        <circle cx={58.5} cy={43} r={1.7} fill="#3A2E2A" />
        <path d="M 44 53 Q 50 57 56 53" stroke="#9C6B57" strokeWidth={2} fill="none" strokeLinecap="round" />
      </g>
    </svg>
  );
};

/**
 * The caregiver, side-on and facing right at a kitchen counter, phone in
 * hand. `look` tips the head down to the screen; `alarm` lifts the phone
 * closer and straightens the shoulders as the alert lands.
 */
export const Carer: React.FC<{x: number; y: number; scale?: number; look?: number; alarm?: number; screenGlow?: string}> = ({
  x,
  y,
  scale = 1,
  look = 0,
  alarm = 0,
  screenGlow = '#DDE6F2',
}) => {
  const TOPC = '#3F5C80';
  const TOPC_SHADE = '#324A68';
  const TR = '#2F3440';
  const TR_SHADE = '#262A34';
  const SKIN = '#C98E6B';
  const SKIN_SHADE = '#B07A59';
  const HAIRC = '#2B211D';
  const H: Pt = [0, -250];
  const shoulder: Pt = [6, -398 + alarm * -4];
  const limb = (pts: Pt[], color: string, w: number) => (
    <polyline points={pts.map((p) => p.join(',')).join(' ')} fill="none" stroke={color} strokeWidth={w} strokeLinecap="round" strokeLinejoin="round" />
  );
  const legA = add(H, 122, 4 * D);
  const legB = add(H, 122, -5 * D);
  const footA = add(legA, 118, 2 * D);
  const footB = add(legB, 118, -3 * D);
  const ua = (18 + alarm * 6) * D;
  const elbow = add(shoulder, 98, ua);
  const wrist = add(elbow, 88, ua + (128 + alarm * 14) * D);
  const head: Pt = [22 + look * 4, -448 + look * 4];
  return (
    <g transform={`translate(${x} ${y}) scale(${scale})`}>
      <ellipse cx={4} cy={6} rx={80} ry={9} fill="rgba(30,30,50,0.12)" />
      {limb([shoulder, add(shoulder, 96, -10 * D), add(add(shoulder, 96, -10 * D), 86, 20 * D)], TOPC_SHADE, 26)}
      {limb([H, legB, footB], TR_SHADE, 32)}
      <rect x={footB[0] - 12} y={footB[1] - 8} width={46} height={18} rx={9} fill="#1E2028" />
      {limb([H, legA, footA], TR, 32)}
      <rect x={footA[0] - 12} y={footA[1] - 8} width={46} height={18} rx={9} fill="#24262F" />
      <path d="M -30 -410 Q 8 -424 36 -404 Q 46 -330 36 -240 L -36 -236 Q -44 -330 -30 -410 Z" fill={TOPC} />
      <rect x={10} y={-430} width={22} height={26} rx={8} fill={SKIN_SHADE} />
      <g transform={`rotate(${look * 16} ${head[0] - 10} ${head[1] + 30})`}>
        <circle cx={head[0]} cy={head[1]} r={35} fill={SKIN} />
        <path d={`M ${head[0] + 28} ${head[1] - 18} Q ${head[0] + 6} ${head[1] - 46} ${head[0] - 24} ${head[1] - 32} Q ${head[0] - 42} ${head[1] - 10} ${head[0] - 34} ${head[1] + 22} L ${head[0] - 14} ${head[1] + 6} Q ${head[0] + 4} ${head[1] - 22} ${head[0] + 28} ${head[1] - 18} Z`} fill={HAIRC} />
        <circle cx={head[0] - 40} cy={head[1] - 18} r={16} fill={HAIRC} />
        <ellipse cx={head[0] - 6} cy={head[1] + 4} rx={6} ry={9} fill={SKIN_SHADE} />
        <path d={`M ${head[0] + 33} ${head[1]} l 7 9 l -7 2`} fill={SKIN} />
        <circle cx={head[0] + 20} cy={head[1] - 2} r={2.6} fill="#2B211D" />
        <path d={`M ${head[0] + 22} ${head[1] + 18} q 6 ${2 - alarm * 4} 10 -1`} stroke="#8A5A45" strokeWidth={2.5} fill="none" strokeLinecap="round" />
      </g>
      {limb([shoulder, elbow, wrist], TOPC, 27)}
      <g transform={`translate(${wrist[0]} ${wrist[1]}) rotate(${-20 - alarm * 8})`}>
        <rect x={-6} y={-46} width={30} height={60} rx={6} fill="#1B1D21" />
        <rect x={-3} y={-43} width={24} height={54} rx={4} fill={screenGlow} />
        <circle cx={0} cy={4} r={12} fill={SKIN} />
      </g>
    </g>
  );
};

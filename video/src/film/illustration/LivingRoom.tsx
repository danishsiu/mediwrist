import React from 'react';
import {useVideoConfig} from 'remotion';
import {useFilmFrame} from '../components/FilmTime';
import {BRAND, KIT, LOOKS} from '../theme';
import {BandOnWrist, Clock, Engraved, Head, Limb, Raised, Recess, Steam, type XY} from './kit';

// The parent at home, in the afternoon: an armchair by the window, a side
// table with a lamp and their tea, a clock on the wall, and their own phone
// on the arm of the chair. Drawn in a ROOM_W x ROOM_H box, facing right
// toward the window. The near arm carries the wristband; it can lift the
// phone to the parent's ear (`lift`) when the app calls them.

export const ROOM_W = 780;
export const ROOM_H = 660;

const look = LOOKS.parent;
const SHOULDER: XY = [408, 286];

type Pose = {elbow: XY; wrist: XY; hand: XY};

/** The near arm resting on the armrest, reaching for the phone, and holding
 * it to the ear. `lift` 0..1 moves through them in order. */
const POSES: [number, Pose][] = [
  [0, {elbow: [418, 398], wrist: [522, 403], hand: [546, 404]}],
  [0.3, {elbow: [438, 396], wrist: [552, 404], hand: [576, 408]}],
  [1, {elbow: [458, 322], wrist: [430, 246], hand: [414, 226]}],
];

const mixXY = (a: XY, b: XY, t: number): XY => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t];

const poseAt = (lift: number): Pose => {
  const t = Math.min(1, Math.max(0, lift));
  let i = 0;
  while (i < POSES.length - 2 && t > POSES[i + 1][0]) i++;
  const [t0, a] = POSES[i];
  const [t1, b] = POSES[i + 1];
  const u = (t - t0) / (t1 - t0);
  return {elbow: mixXY(a.elbow, b.elbow, u), wrist: mixXY(a.wrist, b.wrist, u), hand: mixXY(a.hand, b.hand, u)};
};

const forearmAngle = (pose: Pose) => (Math.atan2(pose.wrist[1] - pose.elbow[1], pose.wrist[0] - pose.elbow[0]) * 180) / Math.PI;

/** The band's centre on the wrist, a little back from the hand. */
const bandCentre = (pose: Pose): XY => mixXY(pose.wrist, pose.elbow, 0.02);

/** Where the band's lit edge is, in room coordinates, for a given `lift`:
 * the point the signal leaves from. */
export const bandAt = (lift = 0): XY => {
  const pose = poseAt(lift);
  const [cx, cy] = bandCentre(pose);
  const a = (forearmAngle(pose) * Math.PI) / 180;
  // The lit edge is 20 above the centre when the forearm lies flat.
  return [cx + Math.sin(a) * 20, cy - Math.cos(a) * 20];
};

/** Where the parent's phone lies on the arm of the chair. */
export const ROOM_PHONE: XY = [588, 420];

/** The parent's phone: a slab seen almost edge-on, its screen a lit line
 * along the top while it rings. In the hand it turns with the forearm. */
const ParentPhone: React.FC<{at: XY; angle: number; lit: number}> = ({at, angle, lit}) => (
  <g transform={`translate(${at[0]} ${at[1]}) rotate(${angle})`}>
    <rect x={-21} y={-5} width={42} height={10} rx={4} fill={KIT.dark} />
    <rect x={-17} y={-5} width={34} height={3} rx={1.5} fill={BRAND.rim} opacity={lit} />
  </g>
);

/** Three soft arcs over the ringing phone, rising and fading on a slow
 * cycle: a ring you can see, not a flash. */
const Ringing: React.FC<{at: XY; ringing: number; frame: number; fps: number}> = ({at, ringing, frame, fps}) => {
  if (ringing <= 0) return null;
  return (
    <g fill="none" stroke={BRAND.rim} strokeWidth={4} strokeLinecap="round">
      {[0, 1, 2].map((i) => {
        const t = (frame / (0.9 * fps) + i / 3) % 1;
        const r = 16 + t * 34;
        return <path key={i} d={`M ${at[0] - r * 0.7} ${at[1] - 12 - r * 0.55} A ${r} ${r} 0 0 1 ${at[0] + r * 0.7} ${at[1] - 12 - r * 0.55}`} opacity={(1 - t) * ringing * 0.85} />;
      })}
    </g>
  );
};

export const LivingRoom: React.FC<{
  /** 0..1: the band's lit edge turns red. */
  alarm?: number;
  alarmColor?: string;
  /** 0..1: the parent's phone rings on the arm of the chair. */
  ringing?: number;
  /** 0..1: the parent reaches for the phone and holds it to their ear. */
  lift?: number;
}> = ({alarm = 0, alarmColor, ringing = 0, lift = 0}) => {
  // The film's clock, so breathing, steam and the clock carry on across cuts.
  const frame = useFilmFrame();
  const {fps} = useVideoConfig();
  // A slow breath: the parent rises and settles by a pixel or two.
  const breath = Math.sin((frame / fps / 4.5) * Math.PI * 2) * 1.6;
  const pose = poseAt(lift);
  const angle = forearmAngle(pose);
  const held = lift > POSES[1][0] - 0.02;
  // In the hand it sits between the palm and the cheek, so it shows.
  const phoneAt: XY = held ? [pose.hand[0] - 10 * Math.min(1, (lift - 0.28) / 0.4), pose.hand[1] + 2] : ROOM_PHONE;
  const phoneAngle = held ? Math.max(-78, angle - 8) * Math.min(1, (lift - 0.28) / 0.4) : 0;
  return (
    <svg width={ROOM_W} height={ROOM_H} viewBox={`0 0 ${ROOM_W} ${ROOM_H}`} style={{display: 'block'}}>
      <rect width={ROOM_W} height={ROOM_H} fill={KIT.wall} />

      {/* The window, recessed, with the afternoon outside. */}
      <Recess id="window" x={476} y={70} w={240} h={244} r={22} fill={KIT.sky} shade={KIT.recessShade} glint={KIT.sun}>
        <circle cx={652} cy={140} r={34} fill={KIT.sun} />
        <path d="M 476 270 Q 540 236 600 258 T 716 246 L 716 314 L 476 314 Z" fill={KIT.skyFar} />
        <rect x={591} y={70} width={10} height={244} fill={KIT.wall} />
        <rect x={476} y={188} width={240} height={10} fill={KIT.wall} />
      </Recess>
      <Raised x={460} y={314} w={272} h={16} r={8} fill={KIT.wood} lip={KIT.woodLip} depth={5} />
      {/* A plant on the sill. */}
      <g>
        <ellipse cx={510} cy={262} rx={13} ry={30} fill={KIT.leafDark} transform="rotate(-24 510 262)" />
        <ellipse cx={536} cy={256} rx={13} ry={32} fill={KIT.leaf} transform="rotate(18 536 256)" />
        <ellipse cx={522} cy={250} rx={11} ry={30} fill={KIT.leaf} />
        <Raised x={500} y={282} w={46} h={32} r={10} fill={KIT.porcelain} lip={KIT.porcelainLip} depth={4} />
      </g>

      <Clock at={[150, 148]} frame={frame} fps={fps} />

      {/* Floor, rug and the skirting line engraved where they meet. */}
      <rect x={0} y={544} width={ROOM_W} height={ROOM_H - 544} fill={KIT.floor} />
      <Engraved x1={0} x2={ROOM_W} y={542} />
      <rect x={196} y={606} width={500} height={22} rx={11} fill={KIT.rug} />

      {/* The side table: the lamp and the tea. */}
      <rect x={70} y={420} width={10} height={126} rx={4} fill={KIT.woodLip} />
      <rect x={206} y={420} width={10} height={126} rx={4} fill={KIT.woodLip} />
      <Raised x={52} y={404} w={182} h={16} r={8} fill={KIT.wood} lip={KIT.woodLip} depth={5} />
      <rect x={100} y={322} width={7} height={70} fill={KIT.porcelainLip} />
      <Raised x={80} y={388} w={46} h={14} r={7} fill={KIT.porcelain} lip={KIT.porcelainLip} depth={3} />
      <path d="M 74 266 L 134 266 L 152 326 L 56 326 Z" fill={KIT.porcelain} />
      <rect x={56} y={326} width={96} height={6} rx={3} fill={KIT.porcelainLip} />
      <Raised x={168} y={372} w={26} h={30} r={7} fill={KIT.porcelain} lip={KIT.porcelainLip} depth={3} />
      <path d="M 194 380 a 8 8 0 0 1 0 14" fill="none" stroke={KIT.porcelain} strokeWidth={4} />
      <Steam x={181} y={364} frame={frame} fps={fps} />

      {/* The armchair's back and seat, behind the parent. */}
      <Raised x={262} y={226} w={104} h={330} r={48} fill={KIT.chair} lip={KIT.chairLip} depth={8} />
      <Raised x={262} y={468} w={296} h={88} r={36} fill={KIT.chair} lip={KIT.chairLip} depth={8} />
      <rect x={284} y={560} width={22} height={26} rx={6} fill={KIT.shoe} />
      <rect x={516} y={560} width={22} height={26} rx={6} fill={KIT.shoe} />

      {/* The parent, seated, breathing. */}
      <g transform={`translate(0 ${breath.toFixed(2)})`}>
        <Head id="parent" at={[392, 208]} r={38} look={look} bun />
        <rect x={378} y={236} width={24} height={30} rx={8} fill={look.skin} />
        <path d="M 340 304 C 340 270 356 258 382 258 L 400 258 C 424 258 436 272 436 300 L 442 480 L 336 480 Z" fill={look.top} />
        <path d="M 380 258 L 402 258 L 391 282 Z" fill={look.collar} />
      </g>
      <Limb from={[372, 488]} to={[516, 488]} width={62} fill={look.trousers} />
      <Limb from={[516, 488]} to={[522, 590]} width={50} fill={look.trousers} />
      <rect x={502} y={584} width={86} height={28} rx={14} fill={look.shoe} />
      <Raised x={332} y={424} w={276} h={50} r={25} fill={KIT.chairArm} lip={KIT.chairLip} depth={7} />
      {held ? null : <ParentPhone at={ROOM_PHONE} angle={0} lit={ringing} />}
      <Ringing at={held ? phoneAt : ROOM_PHONE} ringing={held ? 0 : ringing} frame={frame} fps={fps} />
      <g transform={`translate(0 ${(breath * 0.5).toFixed(2)})`}>
        <Limb from={SHOULDER} to={pose.elbow} width={44} fill={look.sleeve} />
        <Limb from={pose.elbow} to={pose.wrist} width={38} fill={look.sleeve} />
        <circle cx={pose.hand[0]} cy={pose.hand[1]} r={19} fill={look.skin} />
        {held ? <ParentPhone at={phoneAt} angle={phoneAngle} lit={0} /> : null}
        <g transform={`rotate(${angle} ${bandCentre(pose)[0]} ${bandCentre(pose)[1]})`}>
          <BandOnWrist at={bandCentre(pose)} alarm={alarm} alarmColor={alarmColor} />
        </g>
      </g>
    </svg>
  );
};

/** The band's resting point (the signal's origin while the arm is still). */
export const ROOM_BAND: XY = bandAt(0);

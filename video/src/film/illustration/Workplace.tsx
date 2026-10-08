import React from 'react';
import {useVideoConfig} from 'remotion';
import {useFilmFrame} from '../components/FilmTime';
import {KIT, LOOKS} from '../theme';
import {Clock, Engraved, Head, Limb, Raised, Recess, Steam, type XY} from './kit';
import {ROOM_H, ROOM_W} from './LivingRoom';

// The caregiver at work, the same afternoon: a desk with a laptop and a mug,
// a window onto the town, the same clock on the wall as at the parent's, and
// their phone lying on the desk beside them. Drawn in the same box as the
// living room, facing left, toward the parent's room beside it.

/** Where the caregiver's phone lies on the desk, in room coordinates: the
 * point the big phone rises from in scene 2. */
export const WORK_PHONE: XY = [196, 394];

const look = LOOKS.carer;

export const Workplace: React.FC<{
  /** Degrees the caregiver's head tips toward the phone on the desk. */
  headTurn?: number;
  /** 0..1: the phone on the desk lifts away (scene 2 takes it over). */
  phoneGone?: number;
}> = ({headTurn = 0, phoneGone = 0}) => {
  // The film's clock, so breathing, steam and the clock carry on across cuts.
  const frame = useFilmFrame();
  const {fps} = useVideoConfig();
  const breath = Math.sin((frame / fps / 4.5) * Math.PI * 2 + 1.7) * 1.6;
  // Typing: the hand rests on the keys and lifts a pixel now and then.
  const typing = Math.max(0, Math.sin((frame / fps) * Math.PI * 2 * 1.6)) * 2 * (1 - Math.min(1, headTurn / 6));
  return (
    <svg width={ROOM_W} height={ROOM_H} viewBox={`0 0 ${ROOM_W} ${ROOM_H}`} style={{display: 'block'}}>
      <rect width={ROOM_W} height={ROOM_H} fill={KIT.wall} />

      {/* The window onto the town, recessed. */}
      <Recess id="office-window" x={64} y={70} w={280} h={230} r={22} fill={KIT.sky} shade={KIT.recessShade} glint={KIT.sun}>
        <circle cx={118} cy={132} r={30} fill={KIT.sun} />
        <rect x={150} y={176} width={54} height={124} rx={6} fill={KIT.skyFar} />
        <rect x={212} y={150} width={46} height={150} rx={6} fill={KIT.recessShade} />
        <rect x={266} y={196} width={62} height={104} rx={6} fill={KIT.skyFar} />
        <rect x={72} y={226} width={70} height={74} rx={6} fill={KIT.recessShade} />
        <rect x={200} y={70} width={10} height={230} fill={KIT.wall} />
      </Recess>

      <Clock at={[632, 140]} frame={frame} fps={fps} />

      <rect x={0} y={544} width={ROOM_W} height={ROOM_H - 544} fill={KIT.floor} />
      <Engraved x1={0} x2={ROOM_W} y={542} />

      {/* The desk: a drawer unit, a leg, the top. */}
      <Raised x={78} y={420} w={120} h={124} r={12} fill={KIT.chair} lip={KIT.chairLip} depth={6} />
      <rect x={96} y={460} width={84} height={6} rx={3} fill={KIT.chairLip} />
      <rect x={96} y={500} width={84} height={6} rx={3} fill={KIT.chairLip} />
      <rect x={444} y={414} width={12} height={132} rx={4} fill={KIT.woodLip} />
      <Raised x={60} y={398} w={410} h={18} r={9} fill={KIT.wood} lip={KIT.woodLip} depth={6} />

      {/* The laptop, side on: its base on the desk, its lid open toward the
          caregiver; a plant and a mug of tea. */}
      <rect x={236} y={388} width={130} height={10} rx={4} fill={KIT.porcelainLip} />
      <Limb from={[242, 392]} to={[220, 294]} width={10} fill={KIT.porcelain} />
      <g>
        <ellipse cx={86} cy={346} rx={12} ry={28} fill={KIT.leafDark} transform="rotate(-20 86 346)" />
        <ellipse cx={108} cy={340} rx={12} ry={30} fill={KIT.leaf} transform="rotate(16 108 340)" />
        <Raised x={76} y={364} w={42} h={34} r={9} fill={KIT.porcelain} lip={KIT.porcelainLip} depth={3} />
      </g>
      <Raised x={128} y={370} w={26} h={28} r={7} fill={KIT.porcelain} lip={KIT.porcelainLip} depth={3} />
      <Steam x={141} y={362} frame={frame} fps={fps} />

      {/* The caregiver's phone, lying on the desk. */}
      <g opacity={1 - phoneGone}>
        <rect x={WORK_PHONE[0] - 22} y={WORK_PHONE[1] - 4} width={44} height={8} rx={4} fill={KIT.dark} />
      </g>

      {/* The office chair, behind the caregiver. */}
      <Raised x={560} y={248} w={64} h={226} r={30} fill={KIT.chair} lip={KIT.chairLip} depth={7} />
      <Raised x={446} y={466} w={182} h={46} r={23} fill={KIT.chair} lip={KIT.chairLip} depth={7} />
      <rect x={530} y={518} width={14} height={60} fill={KIT.chairLip} />
      <rect x={470} y={578} width={136} height={10} rx={5} fill={KIT.chairLip} />

      {/* The caregiver, seated at the desk, breathing. */}
      <g transform={`translate(0 ${breath.toFixed(2)})`}>
        <g style={{rotate: `${-headTurn}deg`, transformOrigin: '520px 252px', transformBox: 'view-box'}}>
          <Head id="carer" at={[516, 206]} r={36} look={look} bun facing="left" />
        </g>
        <rect x={504} y={232} width={22} height={30} rx={8} fill={look.skin} />
        <path d="M 572 302 C 572 270 556 258 532 258 L 514 258 C 490 258 478 272 478 300 L 472 480 L 576 480 Z" fill={look.top} />
        <path d="M 512 258 L 534 258 L 523 280 Z" fill={look.collar} />
      </g>
      <Limb from={[540, 488]} to={[404, 488]} width={58} fill={look.trousers} />
      <Limb from={[404, 488]} to={[398, 590]} width={48} fill={look.trousers} />
      <rect x={334} y={584} width={84} height={28} rx={14} fill={look.shoe} />
      <g transform={`translate(0 ${(breath * 0.5).toFixed(2)})`}>
        <Limb from={[504, 286]} to={[488, 372]} width={42} fill={look.sleeve} />
        <Limb from={[488, 378]} to={[378, 380 - typing]} width={36} fill={look.sleeve} />
        <circle cx={356} cy={380 - typing} r={18} fill={look.skin} />
      </g>
    </svg>
  );
};

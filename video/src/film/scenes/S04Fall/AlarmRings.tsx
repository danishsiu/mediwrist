import React from 'react';
import {useCurrentFrame, useVideoConfig} from 'remotion';
import {lerp, tween} from '../../components/anim';
import {bandAt, ROOM_H, ROOM_W} from '../../illustration/LivingRoom';
import {EASE} from '../../theme';

/** Two soft rings leaving the band once as it senses the fall: scene 2's
 * cyan rings ("Meet MediWrist"), now in the fall's red. Drawn in room
 * coordinates so the pane's camera carries them with the wrist. Once, and
 * slow: a signal, never a flash. */
export const AlarmRings: React.FC<{start: number; color: string}> = ({start, color}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const [x, y] = bandAt(0);
  return (
    <svg width={ROOM_W} height={ROOM_H} viewBox={`0 0 ${ROOM_W} ${ROOM_H}`} style={{position: 'absolute', inset: 0}}>
      {[0, 1].map((i) => {
        const from = start + i * Math.round(0.45 * fps);
        const length = Math.round(1.8 * fps);
        const t = tween(frame, from, length, EASE.glide);
        if (frame <= from || t >= 1) return null;
        // Fades in over its first few frames, then out as it widens.
        const fade = tween(frame, from, 4) * Math.pow(1 - t, 1.2);
        return <circle key={i} cx={x} cy={y + 20} r={lerp(24, 78, t)} fill="none" stroke={color} strokeWidth={lerp(4, 2, t)} opacity={fade * 0.8} />;
      })}
    </svg>
  );
};

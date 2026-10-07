import React from 'react';
import {useCurrentFrame} from 'remotion';
import {k, text} from '../theme';

// Burned-in subtitles of the narration, in short phrases, so the film reads
// with the sound off. Lines the screen already shows as a title are left out.
const CUES: [number, number, string][] = [
  [30, 100, 'When someone you care about needs constant monitoring…'],
  [100, 170, 'every moment matters.'],
  [258, 300, 'Meet MediWrist!'],
  [300, 368, 'A wearable health monitoring system,'],
  [368, 440, 'designed to keep patients and caregivers connected.'],
  [498, 610, 'MediWrist continuously monitors heart rate and blood oxygen,'],
  [610, 704, 'in real time, while watching for sudden falls.'],
  [930, 990, 'When a sudden fall is detected,'],
  [990, 1075, 'the system immediately triggers an emergency alert,'],
  [1075, 1168, 'and initiates a call within approximately thirty seconds.'],
  [1404, 1462, 'Giving caregivers the information they need,'],
  [1462, 1518, 'when it matters most.'],
];

export const Captions: React.FC = () => {
  const f = useCurrentFrame();
  const cue = CUES.find(([a, b]) => f >= a && f < b);
  if (!cue) return null;
  const [a, b, line] = cue;
  const o = k(f, [a, a + 4], [0, 1]) * (1 - k(f, [b - 4, b], [0, 1]));
  return (
    <div style={{position: 'absolute', left: 0, right: 0, bottom: 58, display: 'flex', justifyContent: 'center', opacity: o}}>
      <span
        style={{
          fontFamily: text,
          fontWeight: 500,
          fontSize: 34,
          lineHeight: 1.3,
          color: '#FFFFFF',
          background: 'rgba(0,0,0,0.58)',
          padding: '8px 20px',
          borderRadius: 10,
          maxWidth: 1500,
          textAlign: 'center',
        }}
      >
        {line}
      </span>
    </div>
  );
};

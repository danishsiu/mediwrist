import React from 'react';
import {useCurrentFrame} from 'remotion';
import {P, easeInOut, k} from '../theme';
import {CountdownDialog, InCall, VitalsScreen} from '../components/LatestApp';
import {Headline} from '../components/Headline';
import {Chip, StagePhone, Studio} from '../components/Stage';
import {CheckCircle} from '../components/Icons';

export const CALLING = 135; // the countdown reaches zero
export const IN_CALL = 165; // the phone's own call screen
export const CONNECTED = 225;

// The app's countdown is 15 seconds (kFallCountdown). The dialog shows 15,
// 14, 13 in real time, then 12 → 0 quickly. The score's clock ticks land on
// the same frames.
const COUNTDOWN = 15;
const secondsLeft = (f: number) => {
  if (f < 90) return {shown: COUNTDOWN - Math.floor(f / 30), fraction: 1 - f / (30 * COUNTDOWN)};
  const u = Math.min(1, (f - 90) / 45);
  const v = (COUNTDOWN - 3) * (1 - u * u);
  return {shown: Math.ceil(v - 1e-6), fraction: v / COUNTDOWN};
};

// 41–51s. The countdown, the automatic call, the patient answering.
export const S5Call: React.FC = () => {
  const f = useCurrentFrame();
  const {shown, fraction} = secondsLeft(f);
  const calling = f >= CALLING;
  const inCall = k(f, [IN_CALL - 6, IN_CALL + 6], [0, 1]);
  const connected = k(f, [CONNECTED, CONNECTED + 6], [0, 1]);
  return (
    <Studio tint={`rgba(217,239,225,${connected * 0.35})`}>
      <Headline at={6} out={IN_CALL - 4} size={92} color={P.dangerInk} style={{left: 150, top: 300, whiteSpace: 'nowrap'}}>
        15-Second Countdown
      </Headline>
      <Headline at={20} out={IN_CALL - 4} kind="body" size={46} color={P.ink} style={{left: 150, top: 430, width: 860}}>
        Emergency response will be triggered in 15 seconds.
      </Headline>
      <Headline at={44} out={IN_CALL - 4} kind="body" size={34} color={P.inkSoft} style={{left: 150, top: 560, width: 820}}>
        A false alarm? “Mark as safe” cancels the call.
      </Headline>

      <Headline at={IN_CALL + 2} out={CONNECTED + 2} size={112} style={{left: 150, top: 380}}>
        Call Initiated
      </Headline>
      <Headline at={IN_CALL + 14} out={CONNECTED + 2} kind="body" size={46} color={P.inkSoft} style={{left: 150, top: 520, width: 820}}>
        MediWrist calls the patient automatically.
      </Headline>

      <Headline at={CONNECTED + 6} size={118} style={{left: 150, top: 290}}>
        Fast Alerts.
        <br />
        <span style={{color: P.safeInk}}>Faster Response.</span>
      </Headline>
      <Chip
        color={P.safeInk}
        bg={P.safeWash}
        style={{left: 150, top: 590, opacity: k(f, [CONNECTED + 24, CONNECTED + 40], [0, 1]), translate: `0px ${k(f, [CONNECTED + 24, CONNECTED + 44], [20, 0])}px`}}
      >
        <CheckCircle size={44} color={P.safe} />
        Caregiver responding
      </Chip>

      <StagePhone rotate={k(f, [0, 315], [0.5, -1], easeInOut)}>
        <VitalsScreen hr={73} spo2={98} fall={1} />
        <div style={{opacity: 1 - inCall}}>
          <CountdownDialog seconds={shown} fraction={fraction} calling={calling} appear={k(f, [0, 10], [0, 1])} />
        </div>
        {inCall > 0 && (
          <div style={{position: 'absolute', inset: 0, opacity: inCall}}>
            <InCall connected={connected} seconds={Math.max(1, Math.floor((f - CONNECTED) / 30) + 1)} ring={(f / 40) % 1} />
          </div>
        )}
      </StagePhone>
    </Studio>
  );
};

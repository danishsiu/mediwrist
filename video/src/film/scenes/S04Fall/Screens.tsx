import React from 'react';
import {CountdownDialog} from '../../app/CountdownDialog';
import {CallScreen, LockScreen, Notification} from '../../app/System';
import {VitalsScreen} from '../../app/VitalsScreen';
import {PATIENT} from '../../constants';
import {TEAL} from '../../theme';

// What the two phones show through scene 4. Every screen is one of the app's
// own ports (app/*); this file only stacks them and fades between them.

const Layer: React.FC<{opacity?: number; children: React.ReactNode}> = ({opacity = 1, children}) => (
  <div style={{position: 'absolute', inset: 0, opacity}}>{children}</div>
);

export type Countdown = {
  /** The whole seconds shown in the ring. Never seen to skip: the film cuts
   * away to the caregiver while it runs down to its last seconds. */
  seconds: number;
  /** 0..1: how much of the ring is still lit (it drains continuously). */
  fraction: number;
  /** The countdown has run out: "Calling" lights. */
  calling: boolean;
  /** Degrees the busy key's spinner has turned. */
  spin: number;
};

/** The phone with the app open: Vitals (clear, then its fall state), the
 * countdown dialog over it, and the phone's own call screen. */
export const OpenPhone: React.FC<{
  /** 0..1: Vitals in its fall state over Vitals clear. */
  fall: number;
  /** The clear screen's ring, redrawn when the fall is cleared. */
  ringDrawn: number;
  safeDown: number;
  countdown: Countdown | null;
  /** 0..1: the call screen over the app. */
  call: number;
  answered: number;
  callSeconds: number;
}> = ({fall, ringDrawn, safeDown, countdown, call, answered, callSeconds}) => (
  <div style={{position: 'relative', width: 360, height: 800}}>
    {/* Under a settled call screen nothing else is drawn, so no light edge
        of the app can show round the dark screen. */}
    {call < 1 && fall < 1 ? <VitalsScreen p={TEAL} state="clear" ringDrawn={ringDrawn} /> : null}
    {call < 1 && fall > 0 ? (
      <Layer opacity={fall}>
        <VitalsScreen p={TEAL} state="fall" safeDown={safeDown} />
      </Layer>
    ) : null}
    {call < 1 && countdown ? (
      <CountdownDialog
        p={TEAL}
        seconds={countdown.calling ? 0 : countdown.seconds}
        fraction={countdown.calling ? 0 : countdown.fraction}
        calling={countdown.calling}
        spin={countdown.spin}
      />
    ) : null}
    {call > 0 ? (
      <Layer opacity={call}>
        <CallScreen patient={PATIENT} answered={answered} seconds={callSeconds} />
      </Layer>
    ) : null}
  </div>
);

/** The phone with the app closed: its lock screen with the "Calling" note
 * below the clock (where Android posts it), as the same call goes out; then
 * the phone's own call screen. */
export const ClosedPhone: React.FC<{call: number}> = ({call}) => (
  <div style={{position: 'relative', width: 360, height: 800}}>
    <LockScreen lit={1} />
    <Notification notice={{mode: 'calling', seconds: 0, patient: PATIENT}} style={{top: 236}} />
    {call > 0 ? (
      <Layer opacity={call}>
        <CallScreen patient={PATIENT} answered={0} seconds={0} />
      </Layer>
    ) : null}
  </div>
);

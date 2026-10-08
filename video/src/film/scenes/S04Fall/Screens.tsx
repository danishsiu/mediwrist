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
  /** 0..1: the dialog rising over Vitals as the fall comes in. */
  shown: number;
  /** The countdown in real seconds, as the app runs it. */
  real: {seconds: number; fraction: number};
  /** Its last seconds, dissolving in over the real ones (`dissolve` 0..1),
   * so the film never pretends the whole countdown has run. */
  last: {seconds: number; fraction: number};
  dissolve: number;
  /** The countdown has run out: "Calling" lights. */
  calling: boolean;
  /** Degrees the busy key's spinner has turned. */
  spin: number;
};

/** The dialog in real seconds, then its last seconds dissolving in over it.
 * The second dialog brings no barrier of its own until the first is gone,
 * so the screen behind is never darkened twice. */
const Dialogs: React.FC<{c: Countdown}> = ({c}) => {
  const first = c.dissolve < 1;
  return (
    <>
      {first ? <CountdownDialog p={TEAL} seconds={c.real.seconds} fraction={c.real.fraction} shown={c.shown} /> : null}
      {c.dissolve > 0 ? (
        <Layer opacity={c.dissolve}>
          <CountdownDialog
            p={TEAL}
            seconds={c.calling ? 0 : c.last.seconds}
            fraction={c.calling ? 0 : c.last.fraction}
            calling={c.calling}
            spin={c.spin}
            scrim={!first}
          />
        </Layer>
      ) : null}
    </>
  );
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
    {call < 1 && countdown ? <Dialogs c={countdown} /> : null}
    {call > 0 ? (
      <Layer opacity={call}>
        <CallScreen patient={PATIENT} answered={answered} seconds={callSeconds} />
      </Layer>
    ) : null}
  </div>
);

/** The phone with the app closed: its lock screen with the fall
 * notification below the clock (where Android posts it), counting down on
 * the same second as the open app; then the same call going out. */
export const ClosedPhone: React.FC<{seconds: number; calling: boolean; call: number; answered: number; callSeconds: number}> = ({
  seconds,
  calling,
  call,
  answered,
  callSeconds,
}) => (
  <div style={{position: 'relative', width: 360, height: 800}}>
    <LockScreen lit={1} />
    <Notification notice={{mode: calling ? 'calling' : 'countdown', seconds, patient: PATIENT}} style={{top: 236}} />
    {call > 0 ? (
      <Layer opacity={call}>
        <CallScreen patient={PATIENT} answered={answered} seconds={callSeconds} />
      </Layer>
    ) : null}
  </div>
);

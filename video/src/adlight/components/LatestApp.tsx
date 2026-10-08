// The ad's app screens, on the latest app: thin wrappers around ../film/app
// (the port of lib/theme and lib/caregiver), in Teal by night, with the
// props the scenes already drive. Each fills the phone's screen below its
// status bar (360 x 800 dp).
import React from 'react';
import {useCurrentFrame} from 'remotion';
import {CountdownDialog as Countdown} from '../../film/app/CountdownDialog';
import {Figure} from '../../film/app/Figure';
import {LaunchOverlay, Notification} from '../../film/app/System';
import {TrendsScreen as Trends} from '../../film/app/TrendsScreen';
import {VitalsScreen as Vitals} from '../../film/app/VitalsScreen';
import {APP, SYSTEM_DARK, display, text} from '../theme';
import {CallEnd, Dialpad, Mic, VolumeUp} from './Icons';

const Fill: React.FC<{opacity?: number; children: React.ReactNode}> = ({opacity = 1, children}) => (
  <div style={{position: 'absolute', inset: 0, opacity}}>{children}</div>
);

export type VitalsProps = {
  /** 0 clear, 1 fall; the two faces cross-fade between. */
  fall?: number;
  hr: number;
  hrPrev?: number;
  spo2: number;
  spo2Prev?: number;
  /** 0..1: the changed digits rolling from the previous reading. */
  roll?: number;
  ringDrawn?: number;
  lit?: 'hr' | 'spo2' | 'motion' | null;
  litAmount?: number;
  trendDown?: number;
  updated?: string;
};

export const VitalsScreen: React.FC<VitalsProps> = ({fall = 0, hr, hrPrev, spo2, spo2Prev, roll = 1, ringDrawn = 1, lit = null, litAmount = 1, trendDown = 0, updated}) => {
  const face = (state: 'clear' | 'fall') => (
    <Vitals
      p={APP}
      state={state}
      hr={hr}
      spo2={spo2}
      hrText={<Figure from={String(hrPrev ?? hr)} to={String(hr)} t={roll} />}
      spo2Text={<Figure from={String(spo2Prev ?? spo2)} to={String(spo2)} t={roll} />}
      updated={updated}
      ringDrawn={ringDrawn}
      lit={lit}
      litAmount={litAmount}
      trendDown={trendDown}
    />
  );
  return (
    <>
      {fall < 1 ? <Fill>{face('clear')}</Fill> : null}
      {fall > 0 ? <Fill opacity={fall}>{face('fall')}</Fill> : null}
    </>
  );
};

export const TrendsScreen: React.FC<{draw: number}> = ({draw}) => (
  <Fill>
    <Trends p={APP} drawn={draw} />
  </Fill>
);

/** The fall notification as the app posts it, dropping in over the screen.
 * Its timer reads the full 15 seconds; the dialog counts them down next. */
export const HeadsUp: React.FC<{slide: number}> = ({slide}) => (
  <Notification
    notice={{mode: 'countdown', seconds: 15, patient: 'Margaret Tan'}}
    system={SYSTEM_DARK}
    style={{
      left: 8,
      right: 8,
      top: 4,
      boxShadow: '0 12px 28px -10px rgba(0,0,0,0.6), inset 0 0 0 1px rgba(255,255,255,0.07)',
      translate: `0px ${(1 - slide) * -150}px`,
      opacity: Math.min(1, slide * 1.5),
    }}
  />
);

export const CountdownDialog: React.FC<{seconds: number; fraction: number; calling: boolean; appear: number}> = ({seconds, fraction, calling, appear}) => {
  const f = useCurrentFrame();
  return <Countdown p={APP} seconds={seconds} fraction={fraction} calling={calling} shown={appear} spin={f * 14} />;
};

/** The app opening (CareLaunchSequence): the logo writes itself in, then
 * lifts away as the app settles in. */
export const Launch: React.FC<{draw: number; lift?: number}> = ({draw, lift = 0}) => <LaunchOverlay p={APP} written={draw} lift={lift} />;

// The phone's own in-call screen (the system dialer, not MediWrist), in dark mode.
const S = SYSTEM_DARK;

export const InCall: React.FC<{connected: number; seconds: number; ring: number}> = ({connected, seconds, ring}) => (
  <div style={{position: 'absolute', inset: 0, background: `linear-gradient(180deg, ${APP.body} 0%, ${S.wallpaper} 55%)`, fontFamily: text, color: S.text, textAlign: 'center'}}>
    <div style={{marginTop: 40, fontSize: 15, color: connected > 0.5 ? APP.safeInk : S.textSoft, fontWeight: 500}}>
      {connected > 0.5 ? `00:${String(seconds).padStart(2, '0')}` : 'Calling…'}
    </div>
    <div style={{fontFamily: display, fontSize: 34, fontWeight: 500, marginTop: 10}}>Margaret Tan</div>
    <div style={{fontSize: 14, color: S.textSoft, marginTop: 6}}>Mobile · Patient</div>
    <div style={{display: 'flex', justifyContent: 'center', marginTop: 54, position: 'relative'}}>
      {[0, 0.5].map((o) => {
        const p = (ring + o) % 1;
        return (
          <div
            key={o}
            style={{
              position: 'absolute',
              top: 0,
              width: 120,
              height: 120,
              borderRadius: 60,
              border: `2px solid ${APP.accent}`,
              scale: String(1 + p * 0.6),
              opacity: (1 - p) * 0.5 * (1 - connected),
            }}
          />
        );
      })}
      <div
        style={{
          width: 120,
          height: 120,
          borderRadius: 60,
          background: S.avatar,
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          fontFamily: display,
          fontSize: 52,
          fontWeight: 500,
          color: APP.onAccentWash,
        }}
      >
        M
      </div>
    </div>
    <div style={{position: 'absolute', left: 0, right: 0, bottom: 150, display: 'flex', justifyContent: 'space-evenly'}}>
      {[
        [<Mic size={26} color={S.text} />, 'Mute'],
        [<Dialpad size={26} color={S.text} />, 'Keypad'],
        [<VolumeUp size={26} color={S.text} />, 'Speaker'],
      ].map(([icon, label], i) => (
        <div key={i} style={{display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 8}}>
          <div style={{width: 64, height: 64, borderRadius: 32, background: S.card, display: 'flex', alignItems: 'center', justifyContent: 'center'}}>{icon}</div>
          <span style={{fontSize: 13, color: S.textSoft}}>{label}</span>
        </div>
      ))}
    </div>
    <div style={{position: 'absolute', left: 0, right: 0, bottom: 52, display: 'flex', justifyContent: 'center'}}>
      <div style={{width: 96, height: 60, borderRadius: 30, background: S.endCall, display: 'flex', alignItems: 'center', justifyContent: 'center'}}>
        <CallEnd size={30} color="#FFFFFF" />
      </div>
    </div>
  </div>
);

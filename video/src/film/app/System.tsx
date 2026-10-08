import React from 'react';
import {type AppPalette, FONT, SYSTEM_UI, type SystemUI, WHITE} from '../theme';
import {Logo} from './Chrome';
import {Glyph} from './Glyph';

// What the phone shows outside the app: its launch, the lock screen, the fall
// notification, and the call the app places. The notification's words and
// buttons are the app's own (notification_service.dart); the rest is the
// phone's own plain UI, drawn neutrally.

/** CareLaunchSequence: the logo writes itself in from left to right on the
 * body, then lifts away (scale 1 to 1.14, fading) as the app settles in. */
export const LaunchOverlay: React.FC<{p: AppPalette; written: number; lift: number}> = ({p, written, lift}) => {
  const edge = 0.18;
  const head = -edge + written * (1 + edge);
  const mask = `linear-gradient(90deg, #000 ${Math.max(0, head) * 100}%, transparent ${Math.min(1, head + edge) * 100}%)`;
  return (
    <div style={{position: 'absolute', inset: 0, background: p.body, opacity: 1 - lift, display: 'flex', alignItems: 'center', justifyContent: 'center'}}>
      <div style={{scale: String(1 + 0.14 * lift), maskImage: mask, WebkitMaskImage: mask}}>
        <Logo height={76} />
      </div>
    </div>
  );
};

const SYSTEM = SYSTEM_UI;

const sans = (size: number, weight: number, color: string): React.CSSProperties => ({fontFamily: FONT.text, fontSize: size, fontWeight: weight, lineHeight: 1.3, color});

/** The phone idle with the app closed: the lock screen's clock. */
export const LockScreen: React.FC<{lit?: number}> = ({lit = 1}) => (
  <div style={{position: 'absolute', inset: 0, background: SYSTEM.wallpaper}}>
    <div style={{position: 'absolute', top: 120, left: 0, right: 0, textAlign: 'center', opacity: 0.35 + 0.65 * lit}}>
      <div style={{...sans(78, 400, SYSTEM.text), lineHeight: 1, fontVariantNumeric: 'tabular-nums'}}>9:41</div>
      <div style={{...sans(16, 500, SYSTEM.textSoft), marginTop: 10}}>Thursday, 24 September</div>
    </div>
  </div>
);

export type FallNotice = {mode: 'countdown' | 'calling'; seconds: number; patient: string};

/** The fall notification as the app posts it (CareAlerts.showFall and
 * showFallCalled), in Android's expanded layout: a header row with the app's
 * name and the countdown timer (the chronometer; the "Calling" note has
 * none), then the title, the body and the two buttons. */
export const Notification: React.FC<{notice: FallNotice; style?: React.CSSProperties; system?: SystemUI}> = ({notice, style, system = SYSTEM_UI}) => {
  const SYSTEM = system;
  const calling = notice.mode === 'calling';
  const timer = `00:${String(Math.max(0, notice.seconds)).padStart(2, '0')}`;
  return (
    <div style={{position: 'absolute', left: 10, right: 10, top: 12, borderRadius: 24, background: SYSTEM.card, padding: '12px 16px 6px 16px', ...style}}>
      <div style={{display: 'flex', alignItems: 'center', gap: 10}}>
        <div style={{width: 28, height: 28, borderRadius: 14, background: SYSTEM.accent, display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0}}>
          <Logo height={11} style={{filter: 'brightness(0) invert(1)'}} />
        </div>
        <div style={{flex: 1, display: 'flex', alignItems: 'center', gap: 6, minWidth: 0}}>
          <span style={sans(12, 500, SYSTEM.cardSoft)}>MediWrist</span>
          {calling ? null : (
            <>
              <span style={sans(12, 500, SYSTEM.cardSoft)}>•</span>
              <span style={{...sans(12, 500, SYSTEM.cardSoft), fontVariantNumeric: 'tabular-nums'}}>{timer}</span>
            </>
          )}
        </div>
        <Glyph name="chevronRightRounded" size={20} color={SYSTEM.cardSoft} style={{rotate: '90deg'}} />
      </div>
      <div style={{marginLeft: 38, marginTop: 2}}>
        <div style={{...sans(15, 700, SYSTEM.cardInk), whiteSpace: 'nowrap'}}>{calling ? `Calling ${notice.patient}` : `Fall Detected: ${notice.patient}`}</div>
        <div style={{...sans(13, 400, SYSTEM.cardSoft), marginTop: 4}}>
          {calling
            ? 'MediWrist is calling the patient. Tap “Mark as safe” once they’re okay.'
            : 'MediWrist will call the patient when the timer runs out. Tap “Call patient” to call now, or “Mark as safe” if this was a false alarm.'}
        </div>
      </div>
      <div style={{display: 'flex', gap: 22, marginLeft: 38, marginTop: 4, height: 40, alignItems: 'center'}}>
        <span style={sans(14, 600, SYSTEM.action)}>Call patient</span>
        <span style={sans(14, 600, SYSTEM.action)}>Mark as safe</span>
      </div>
    </div>
  );
};

/** The phone's own call screen while the app's call goes out. */
export const CallScreen: React.FC<{patient: string; answered: number; seconds?: number}> = ({patient, answered, seconds = 0}) => (
  <div style={{position: 'absolute', inset: 0, background: SYSTEM.wallpaper, display: 'flex', flexDirection: 'column', alignItems: 'center'}}>
    <div style={{height: 150}} />
    <div style={{position: 'relative', height: 22}}>
      <span style={{...sans(16, 500, SYSTEM.textSoft), opacity: 1 - answered}}>Calling…</span>
      <span style={{...sans(16, 500, SYSTEM.textSoft), position: 'absolute', left: '50%', translate: '-50% 0px', opacity: answered, fontVariantNumeric: 'tabular-nums'}}>
        00:0{seconds}
      </span>
    </div>
    <div style={{...sans(40, 400, SYSTEM.text), marginTop: 8}}>{patient}</div>
    <div style={{marginTop: 36, width: 96, height: 96, borderRadius: 48, background: SYSTEM.avatar, display: 'flex', alignItems: 'center', justifyContent: 'center'}}>
      <span style={sans(40, 500, SYSTEM.text)}>{patient[0]}</span>
    </div>
    <div style={{flex: 1}} />
    <div style={{width: 72, height: 72, borderRadius: 36, background: SYSTEM.endCall, display: 'flex', alignItems: 'center', justifyContent: 'center', marginBottom: 90}}>
      <Glyph name="callEndRounded" size={34} color={WHITE} />
    </div>
  </div>
);

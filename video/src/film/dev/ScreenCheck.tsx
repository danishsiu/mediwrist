import React from 'react';
import {AbsoluteFill} from 'remotion';
import {AlertsScreen} from '../app/AlertsScreen';
import {CountdownDialog} from '../app/CountdownDialog';
import {DeviceScreen} from '../app/DeviceScreen';
import {TrendsScreen} from '../app/TrendsScreen';
import {VitalsScreen} from '../app/VitalsScreen';
import '../fonts';
import {type ColourwayId, palette} from '../theme';

// A rebuilt screen at the reference renders' size (360 x 800 dp at 2x), for
// side-by-side checks against ../.impeccable/review/render/<name>.png.

export type CheckScreen =
  | 'vitals-clear'
  | 'vitals-check'
  | 'vitals-fall'
  | 'countdown'
  | 'trends-heart'
  | 'alerts-list'
  | 'device-healthy'
  | 'theme-indigo'
  | 'theme-rose'
  | 'theme-graphite';

export const ScreenCheck: React.FC<{screen: CheckScreen; dark: boolean}> = ({screen, dark}) => {
  const theme = (screen.startsWith('theme-') ? screen.slice(6) : 'teal') as ColourwayId;
  const p = palette(theme, dark);
  const body = (() => {
    switch (screen) {
      case 'vitals-check':
        return <VitalsScreen p={p} state="check" hr={131} spo2={96} />;
      case 'vitals-fall':
        return <VitalsScreen p={p} state="fall" hr={112} spo2={96} />;
      case 'countdown':
        // The reference renders the dialog over an empty body.
        return (
          <div style={{position: 'relative', width: 360, height: 800, background: p.body}}>
            <CountdownDialog p={p} seconds={12} fraction={12 / 15} />
          </div>
        );
      case 'trends-heart':
        return <TrendsScreen p={p} />;
      case 'alerts-list':
        return <AlertsScreen p={p} />;
      case 'device-healthy':
        return <DeviceScreen p={p} />;
      default:
        return <VitalsScreen p={p} />;
    }
  })();
  return (
    <AbsoluteFill style={{background: '#000'}}>
      <div style={{width: 360, height: 800, scale: '2', transformOrigin: '0 0'}}>{body}</div>
    </AbsoluteFill>
  );
};

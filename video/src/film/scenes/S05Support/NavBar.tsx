import React from 'react';
import {EngravedRule, recess, role} from '../../app/ui';
import {Glyph, type GlyphName} from '../../app/Glyph';
import {type AppPalette, FONT} from '../../theme';

// A scene-local copy of app/Chrome.tsx's NavBar that draws the selected
// tab's own filled icon, as MwNavigationBar does (navigation.dart:161-165):
// notifications_rounded for Alerts and watch for Device, which the shared
// port still draws outlined (alerts-list-light.png, device-healthy-light.png).
// Everything else is the shared bar, unchanged.

/** Material's notifications_rounded, watch and person_rounded. */
const FILLED = {
  alerts:
    'M12 22c1.1 0 2-.9 2-2h-4c0 1.1.89 2 2 2zm6-6v-5c0-3.07-1.64-5.64-4.5-6.32V4c0-.83-.67-1.5-1.5-1.5s-1.5.67-1.5 1.5v.68C7.63 5.36 6 7.92 6 11v5l-1.29 1.29c-.63.63-.19 1.71.7 1.71h13.17c.89 0 1.34-1.08.71-1.71L18 16z',
  device:
    'M20 12c0-2.54-1.19-4.81-3.04-6.27L16 0H8l-.95 5.73C5.19 7.19 4 9.45 4 12s1.19 4.81 3.05 6.27L8 24h8l.96-5.73C18.81 16.81 20 14.54 20 12zM6 12c0-3.31 2.69-6 6-6s6 2.69 6 6-2.69 6-6 6-6-2.69-6-6z',
  profile:
    'M12 12c2.21 0 4-1.79 4-4s-1.79-4-4-4-4 1.79-4 4 1.79 4 4 4zm0 2c-2.67 0-8 1.34-8 4v1c0 .55.45 1 1 1h14c.55 0 1-.45 1-1v-1c0-2.66-5.33-4-8-4z',
} as const;

const NAV = ['Vitals', 'Trends', 'Alerts', 'Device', 'Profile'] as const;

const navGlyphs: [GlyphName, GlyphName | keyof typeof FILLED][] = [
  ['monitorHeartOutlined', 'monitorHeart'],
  ['showChartRounded', 'showChartRounded'],
  ['notificationsNoneRounded', 'alerts'],
  ['watchOutlined', 'device'],
  ['personOutlineRounded', 'profile'],
];

const Icon: React.FC<{name: GlyphName | keyof typeof FILLED; color: string}> = ({name, color}) =>
  name in FILLED ? (
    <svg width={24} height={24} viewBox="0 0 24 24" style={{display: 'block', flexShrink: 0}}>
      <path d={FILLED[name as keyof typeof FILLED]} fill={color} fillRule="evenodd" />
    </svg>
  ) : (
    <Glyph name={name as GlyphName} size={24} color={color} />
  );

export const NavBar: React.FC<{p: AppPalette; selected: number}> = ({p, selected}) => {
  const t = role(p);
  return (
    <div style={{background: p.body, flexShrink: 0}}>
      <EngravedRule p={p} height={2} onBody />
      <div style={{display: 'flex', padding: '4px 8px 8px 8px'}}>
        {NAV.map((label, i) => {
          const on = i === selected;
          const color = on ? p.onAccentWash : p.inkSoft;
          return (
            <div
              key={label}
              style={{
                flex: 1,
                margin: '0 3px',
                minHeight: 64,
                borderRadius: 16,
                background: on ? p.accentWash : p.body,
                boxShadow: on ? recess(p) : undefined,
                display: 'flex',
                flexDirection: 'column',
                alignItems: 'center',
                padding: '8px 2px 6px 2px',
              }}
            >
              <Icon name={navGlyphs[i][on ? 1 : 0]} color={color} />
              <div style={{height: 4}} />
              <span style={{...t.labelSmall, fontFamily: FONT.display, fontWeight: on ? 600 : 500, color, whiteSpace: 'nowrap'}}>{label}</span>
              <div style={{height: 4}} />
              <div style={{width: 18, height: 3, borderRadius: 1.5, background: p.onAccentWash, opacity: on ? 1 : 0}} />
            </div>
          );
        })}
      </div>
    </div>
  );
};

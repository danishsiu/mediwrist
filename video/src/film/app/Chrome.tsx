import React from 'react';
import {Img, staticFile} from 'remotion';
import {type AppPalette} from '../theme';
import {Glyph, type GlyphName} from './Glyph';
import {EngravedRule, recess, role} from './ui';

const LOGO_ASPECT = 841 / 490;

/** MediWristLogo: the owner's artwork, on its own, never on a tile. */
export const Logo: React.FC<{height: number; style?: React.CSSProperties}> = ({height, style}) => (
  <Img src={staticFile('brand/mediwrist_logo.png')} style={{height, width: height * LOGO_ASPECT, display: 'block', ...style}} />
);

/** MwTopBar: the logo and the page title on the body, an engraved seam below. */
export const TopBar: React.FC<{p: AppPalette; title: string; fall?: boolean}> = ({p, title, fall = false}) => {
  const t = role(p);
  return (
    <div style={{position: 'relative', height: 64, background: p.body, flexShrink: 0}}>
      <div style={{position: 'absolute', inset: '0 16px', display: 'flex', alignItems: 'center', gap: 12}}>
        <Logo height={30} />
        {fall ? (
          <div style={{display: 'flex', alignItems: 'center', gap: 8}}>
            <Glyph name="errorOutlineRounded" size={24} color={p.dangerInk} />
            <span style={{...t.titleLarge, color: p.dangerInk}}>Fall Detected</span>
          </div>
        ) : (
          <span style={{...t.titleLarge, color: p.ink}}>{title}</span>
        )}
      </div>
      <div style={{position: 'absolute', left: 0, right: 0, bottom: 0}}>
        <EngravedRule p={p} height={2} onBody />
      </div>
    </div>
  );
};

export const NAV = ['Vitals', 'Trends', 'Alerts', 'Device', 'Profile'] as const;

const navGlyphs: [GlyphName, GlyphName][] = [
  ['monitorHeartOutlined', 'monitorHeart'],
  ['showChartRounded', 'showChartRounded'],
  ['notificationsNoneRounded', 'notificationsRounded'],
  ['watchOutlined', 'watch'],
  ['personOutlineRounded', 'personRounded'],
];

/** MwNavigationBar: five labelled keys; the current one latched into a
 * well with its lamp; a red dot on Alerts during a fall. */
export const NavBar: React.FC<{p: AppPalette; selected: number; alertLit?: boolean}> = ({p, selected, alertLit = false}) => {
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
              <div style={{position: 'relative'}}>
                <Glyph name={navGlyphs[i][on ? 1 : 0]} size={24} color={color} />
                {i === 2 && alertLit ? (
                  <div style={{position: 'absolute', right: -2, top: -1, width: 10, height: 10, borderRadius: 5, background: p.danger}} />
                ) : null}
              </div>
              <div style={{height: 4}} />
              <span style={{...t.labelSmall, fontFamily: 'Rubik', fontWeight: on ? 600 : 500, color, whiteSpace: 'nowrap'}}>{label}</span>
              <div style={{height: 4}} />
              <div style={{width: 18, height: 3, borderRadius: 1.5, background: p.onAccentWash, opacity: on ? 1 : 0}} />
            </div>
          );
        })}
      </div>
    </div>
  );
};

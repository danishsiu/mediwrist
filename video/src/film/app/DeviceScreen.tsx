import React from 'react';
import {type AppPalette} from '../theme';
import {NavBar, TopBar} from './Chrome';
import {Glyph} from './Glyph';
import {EngravedRule, figure, Led, role, unit, Window} from './ui';

// lib/caregiver/device_view.dart at 360 x 800 dp: battery as a ring gauge
// moulded like the status ring, with Updated and Refresh in its footer, then
// signal. `fill` 0..1 fills the ring to its charge clockwise from the top.

const BatteryRing: React.FC<{p: AppPalette; percent: number; fill: number}> = ({p, percent, fill}) => {
  const size = 116;
  const channel = 14;
  const c = size / 2;
  const r = size / 2 - channel / 2 - 1;
  const sweep = (percent / 100) * fill;
  const end = sweep * 2 * Math.PI - Math.PI / 2;
  const large = sweep > 0.5 ? 1 : 0;
  const shadeR = r + channel / 2 - 0.75;
  // The arc fills to the charge; the figure states the measured value only
  // (a figure never counts through values that weren't measured).
  const shown = percent;
  return (
    <div style={{position: 'relative', width: size, height: size, flexShrink: 0}}>
      <svg width={size} height={size} style={{position: 'absolute', inset: 0}}>
        <circle cx={c} cy={c} r={r} fill="none" stroke={p.groove} strokeWidth={channel} />
        <path
          d={`M ${c + shadeR * Math.cos(Math.PI * 1.1)} ${c + shadeR * Math.sin(Math.PI * 1.1)} A ${shadeR} ${shadeR} 0 0 1 ${c + shadeR * Math.cos(Math.PI * 1.9)} ${c + shadeR * Math.sin(Math.PI * 1.9)}`}
          fill="none"
          stroke={p.shade}
          strokeWidth={1.5}
        />
        {sweep > 0.002 ? (
          <path
            d={`M ${c} ${c - r} A ${r} ${r} 0 ${large} 1 ${c + r * Math.cos(end)} ${c + r * Math.sin(end)}`}
            fill="none"
            stroke={p.safe}
            strokeWidth={channel - 5}
            strokeLinecap="round"
          />
        ) : null}
      </svg>
      <div style={{position: 'absolute', inset: 22, display: 'flex', alignItems: 'baseline', justifyContent: 'center', paddingTop: 20}}>
        <span style={figure(p, 32)}>{shown}</span>
        <span style={{width: 2}} />
        <span style={unit(p)}>%</span>
      </div>
    </div>
  );
};

export const DeviceScreen: React.FC<{p: AppPalette; fill?: number}> = ({p, fill = 1}) => {
  const t = role(p);
  return (
    <div style={{width: 360, height: 800, background: p.body, display: 'flex', flexDirection: 'column'}}>
      <TopBar p={p} title="Device" />
      <div style={{padding: '8px 16px 32px 16px', display: 'flex', flexDirection: 'column', gap: 12, flex: 1}}>
        <Window p={p} padding="16px 8px 4px 16px">
          <div style={{display: 'flex', alignItems: 'center', paddingRight: 12}}>
            <BatteryRing p={p} percent={84} fill={fill} />
            <div style={{width: 20}} />
            <div>
              <div style={{display: 'flex', alignItems: 'center', gap: 8}}>
                <Glyph name="battery" size={22} color={p.inkSoft} />
                <span style={t.titleSmall}>Battery</span>
              </div>
              <div style={{height: 8}} />
              <div style={{...t.bodyMedium, color: p.safeInk}}>Battery level is good.</div>
            </div>
          </div>
          <div style={{height: 12}} />
          <div style={{paddingRight: 12}}>
            <EngravedRule p={p} />
          </div>
          <div style={{display: 'flex', alignItems: 'center', minHeight: 48}}>
            <span style={{...t.bodySmall, flex: 1}}>Updated Today, 9:36 AM</span>
            <Glyph name="syncRounded" size={20} color={p.accent} />
            <span style={{...t.labelLarge, color: p.accent, marginLeft: 8, marginRight: 12}}>Refresh</span>
          </div>
        </Window>
        <Window p={p}>
          <div style={{display: 'flex', alignItems: 'center'}}>
            <div style={{flex: 1}}>
              <div style={{display: 'flex', alignItems: 'center', gap: 8}}>
                <Glyph name="signal" size={22} color={p.inkSoft} />
                <span style={t.titleSmall}>Signal</span>
              </div>
              <div style={{height: 8}} />
              <div style={{display: 'flex', alignItems: 'center', gap: 8}}>
                <Led p={p} state="safe" size={9} />
                <span style={t.labelMedium}>Connected</span>
              </div>
            </div>
            <span style={figure(p, 22)}>Excellent</span>
          </div>
        </Window>
      </div>
      <NavBar p={p} selected={3} />
    </div>
  );
};

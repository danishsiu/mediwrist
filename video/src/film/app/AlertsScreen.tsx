import React from 'react';
import {alpha, type AppPalette} from '../theme';
import {NavBar, TopBar} from './Chrome';
import {Glyph} from './Glyph';
import {figure, Key, RangeGroove, recess, role, unit, Window} from './ui';

// lib/caregiver/alerts_view.dart at 360 x 800 dp, with the two open alerts
// the reference render shows (test/_render). Each open alert can be brought
// in on its own: `shown` 0..1 per alert.

type OpenAlert = {headline: string; time: string; value: number; unitText: string; range: string; groove: {min: number; max: number; safeMin: number; safeMax: number}};

const OPEN: OpenAlert[] = [
  {headline: 'Heart Rate High', time: 'Today, 9:31 AM', value: 131, unitText: 'bpm', range: 'Safe 50–120 bpm', groove: {min: 18.5, max: 151.5, safeMin: 50, safeMax: 120}},
  {headline: 'Blood Oxygen Low', time: 'Today, 8:56 AM', value: 89, unitText: '%', range: 'Safe 92% and above', groove: {min: 82, max: 100, safeMin: 92, safeMax: 100}},
];

const AlertWindow: React.FC<{p: AppPalette; alert: OpenAlert}> = ({p, alert}) => {
  const t = role(p);
  return (
    <Window p={p} padding="12px 16px 12px 16px" tint={p.warnWash} edge={alpha(p.warn, 0.6)}>
      <div style={{display: 'flex', alignItems: 'center'}}>
        <Glyph name="warningAmberRounded" size={20} color={p.warnInk} />
        <span style={{...t.labelMedium, color: p.warnInk, marginLeft: 8}}>Warning</span>
        <div style={{flex: 1}} />
        <span style={t.bodySmall}>{alert.time}</span>
      </div>
      <div style={{height: 8}} />
      <div style={{display: 'flex', alignItems: 'baseline'}}>
        <span style={t.headlineSmall}>{alert.headline}</span>
        <div style={{flex: 1}} />
        <span style={figure(p, 32, p.warnInk)}>{alert.value}</span>
        <span style={{width: alert.unitText === '%' ? 2 : 5}} />
        <span style={unit(p)}>{alert.unitText}</span>
      </div>
      <div style={{height: 12}} />
      <RangeGroove p={p} width={296} value={alert.value} state="warn" {...alert.groove} />
      <div style={{height: 12}} />
      <div style={{display: 'flex', alignItems: 'center', gap: 12}}>
        <span style={{...t.bodySmall, flex: 1}}>{alert.range}</span>
        <Key face={p.key} lip={p.keyLip} height={52} padding="0 20px 0 16px">
          <Glyph name="checkRounded" size={20} color={p.onKey} style={{marginRight: 8}} />
          <span style={{...t.labelLarge, color: p.onKey}}>Acknowledge</span>
        </Key>
      </div>
    </Window>
  );
};

export const AlertsScreen: React.FC<{p: AppPalette; shown?: [number, number]}> = ({p, shown = [1, 1]}) => {
  const t = role(p);
  return (
    <div style={{width: 360, height: 800, background: p.body, display: 'flex', flexDirection: 'column'}}>
      <TopBar p={p} title="Alerts" />
      <div style={{padding: '8px 16px 32px 16px', display: 'flex', flexDirection: 'column', flex: 1, overflow: 'hidden'}}>
        <div style={{display: 'flex', alignItems: 'center', minHeight: 48}}>
          <span style={{...t.labelMedium, flex: 1}}>Needs Attention</span>
          <span style={{...t.labelLarge, color: p.accent, padding: '0 12px'}}>Acknowledge all</span>
          <div style={{background: p.warnWash, borderRadius: 999, padding: '4px 14px', boxShadow: recess(p)}}>
            <span style={figure(p, 16, p.warnInk)}>2</span>
          </div>
        </div>
        <div style={{height: 4}} />
        {OPEN.map((alert, i) => (
          <div
            key={alert.headline}
            style={{
              marginTop: i > 0 ? 12 : 0,
              opacity: shown[i],
              translate: `0px ${(1 - shown[i]) * 24}px`,
            }}
          >
            <AlertWindow p={p} alert={alert} />
          </div>
        ))}
        <div style={{height: 24}} />
        <div style={{display: 'flex', alignItems: 'center', minHeight: 40}}>
          <span style={{...t.labelMedium, flex: 1}}>Acknowledged</span>
          <Glyph name="deleteSweepOutlined" size={20} color={p.inkSoft} />
          <span style={{...t.labelLarge, color: p.inkSoft, marginLeft: 8, marginRight: 12}}>Clear</span>
        </div>
        {[
          ['Fall Detected', 'Yesterday, 7:36 AM'],
          ['Heart Rate Low · 44 bpm', '22 Sep, 7:36 AM'],
        ].map(([title, time], i) => (
          <div key={title} style={{display: 'flex', gap: 16, position: 'relative', paddingTop: i === 0 ? 8 : 16}}>
            {i === 0 ? <div style={{position: 'absolute', left: 15, top: 40, width: 2, height: 52, background: p.edge}} /> : null}
            <div style={{width: 32, height: 32, borderRadius: 16, background: p.body, boxShadow: recess(p, 2), display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0}}>
              <Glyph name="checkRounded" size={18} color={p.inkSoft} />
            </div>
            <div>
              <div style={{...t.titleMedium, fontWeight: 400}}>{title}</div>
              <div style={t.bodySmall}>{time}</div>
            </div>
          </div>
        ))}
      </div>
      <NavBar p={p} selected={2} />
    </div>
  );
};

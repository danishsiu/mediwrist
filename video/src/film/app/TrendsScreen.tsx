import React from 'react';
import {alpha, type AppPalette} from '../theme';
import {NavBar, TopBar} from './Chrome';
import {Glyph} from './Glyph';
import {EngravedRule, figure, recess, role, unit, Window} from './ui';

// lib/caregiver/trends_view.dart at 360 x 800 dp, on the heart-rate trend,
// with the same 50 readings the reference render uses (test/_render).

// The film's last reading is the 72 bpm Vitals shows at 9:36, so the two
// screens agree when they follow each other; the rest is the render's series.
const READINGS = Array.from({length: 50}, (_, i) => (i === 31 ? 131 : i === 49 ? 72 : 68 + ((i * 7) % 23)));
const SAFE = {min: 50, max: 120};
const out = (v: number) => v < SAFE.min || v > SAFE.max;

/** MwSegmented: one choice latched into a well with its lamp, the other raised. */
const Segments: React.FC<{p: AppPalette}> = ({p}) => {
  const t = role(p);
  return (
    <div style={{display: 'flex', gap: 8}}>
      <div
        style={{
          flex: 1,
          height: 52,
          borderRadius: 16,
          background: p.accentWash,
          boxShadow: recess(p),
          display: 'flex',
          flexDirection: 'column',
          alignItems: 'center',
          justifyContent: 'center',
        }}
      >
        <span style={{...t.titleMedium, color: p.onAccentWash}}>Heart Rate</span>
        <div style={{width: 18, height: 3, borderRadius: 1.5, background: p.onAccentWash, marginTop: 4}} />
      </div>
      <div style={{flex: 1, height: 52, position: 'relative'}}>
        <div style={{position: 'absolute', inset: '2px 0 0 0', borderRadius: 16, background: p.lip}} />
        <div style={{position: 'absolute', inset: '0 0 2px 0', borderRadius: 16, background: p.face, display: 'flex', alignItems: 'center', justifyContent: 'center'}}>
          <span style={{...t.titleMedium, color: p.ink}}>Blood Oxygen</span>
        </div>
      </div>
    </div>
  );
};

const Stat: React.FC<{p: AppPalette; label: string; value: number}> = ({p, label, value}) => {
  const warn = out(value);
  return (
    <div style={{flex: 1}}>
      <div style={role(p).bodySmall}>{label}</div>
      <div style={{height: 4}} />
      <div style={{display: 'flex', alignItems: 'baseline'}}>
        {warn ? <Glyph name="warningAmberRounded" size={16} color={p.warnInk} style={{marginRight: 4, alignSelf: 'center'}} /> : null}
        <span style={figure(p, 26, warn ? p.warnInk : p.ink)}>{value}</span>
        <span style={{width: 4}} />
        <span style={unit(p)}>bpm</span>
      </div>
    </div>
  );
};

/** The chart: safe band with dashed limits, hairline grid, the line in ink,
 * out-of-range readings marked in amber, the latest one in ink. `drawn`
 * 0..1 draws the line from the left. */
const Chart: React.FC<{p: AppPalette; width: number; height: number; drawn: number}> = ({p, width, height, drawn}) => {
  const left = 30;
  const bottom = 26;
  const plotW = width - left - 6;
  const plotH = height - bottom - 4;
  const minY = 40;
  const maxY = 160;
  const x = (i: number) => left + (plotW * i) / (READINGS.length - 1);
  const y = (v: number) => 4 + plotH * (1 - (v - minY) / (maxY - minY));
  const axis = {fontFamily: 'Rubik', fontSize: 12, fontWeight: 400, fill: p.inkFaint} as const;
  const last = Math.max(0, Math.min(READINGS.length - 1, drawn * (READINGS.length - 1)));
  const shown = READINGS.slice(0, Math.floor(last) + 1).map((v, i) => [x(i), y(v)] as const);
  const frac = last - Math.floor(last);
  if (frac > 0 && Math.floor(last) + 1 < READINGS.length) {
    const i = Math.floor(last);
    shown.push([x(i) + (x(i + 1) - x(i)) * frac, y(READINGS[i]) + (y(READINGS[i + 1]) - y(READINGS[i])) * frac] as const);
  }
  const limit = alpha(p.edge, 0.7);
  return (
    <svg width={width} height={height} style={{display: 'block'}}>
      <rect x={left} y={y(SAFE.max)} width={plotW} height={y(SAFE.min) - y(SAFE.max)} fill={alpha(p.groove, 0.8)} />
      {[40, 60, 80, 100, 120, 140, 160].map((v) => (
        <g key={v}>
          <line x1={left} x2={left + plotW} y1={y(v)} y2={y(v)} stroke={p.hairline} strokeWidth={1} />
          <text x={left - 6} y={y(v) + 4} textAnchor="end" style={axis}>
            {v}
          </text>
        </g>
      ))}
      <line x1={left} x2={left + plotW} y1={y(SAFE.min)} y2={y(SAFE.min)} stroke={limit} strokeDasharray="5 4" />
      <line x1={left} x2={left + plotW} y1={y(SAFE.max)} y2={y(SAFE.max)} stroke={limit} strokeDasharray="5 4" />
      {[
        [0, '08:47'],
        [25, '09:12'],
        [49, '09:36'],
      ].map(([i, label]) => (
        <text key={label} x={x(i as number)} y={height - 8} textAnchor={i === 0 ? 'start' : i === 49 ? 'end' : 'middle'} style={axis}>
          {label}
        </text>
      ))}
      <polyline points={shown.map(([a, b]) => `${a},${b}`).join(' ')} fill="none" stroke={p.ink} strokeWidth={2.5} strokeLinejoin="round" strokeLinecap="round" />
      {READINGS.map((v, i) =>
        out(v) && i <= last ? <circle key={i} cx={x(i)} cy={y(v)} r={4.5} fill={p.warn} stroke={p.warnInk} strokeWidth={1.5} /> : null,
      )}
      {drawn >= 1 ? <circle cx={x(49)} cy={y(READINGS[49])} r={4.5} fill={p.ink} stroke={p.face} strokeWidth={2.5} /> : null}
    </svg>
  );
};

export const TrendsScreen: React.FC<{p: AppPalette; drawn?: number; chrome?: boolean}> = ({p, drawn = 1, chrome = true}) => {
  const t = role(p);
  return (
    <div style={{width: 360, height: 800, background: p.body, display: 'flex', flexDirection: 'column'}}>
      {chrome ? <TopBar p={p} title="Trends" /> : null}
      <div style={{padding: '8px 16px 32px 16px', display: 'flex', flexDirection: 'column', gap: 12, flex: 1}}>
        <Segments p={p} />
        <Window p={p} padding="16px 12px 16px 16px">
          <div style={{display: 'flex', alignItems: 'flex-start', gap: 8, paddingRight: 4}}>
            <Glyph name="favoriteBorderRounded" size={22} color={p.inkSoft} style={{marginTop: 1}} />
            <div>
              <div style={t.titleSmall}>Heart Rate</div>
              <div style={{height: 2}} />
              <div style={t.bodySmall}>The last 50 readings</div>
            </div>
          </div>
          <div style={{height: 8}} />
          <div style={{display: 'flex'}}>
            {['Latest', '24 Hours', '7 Days'].map((label, i) => (
              <div
                key={label}
                style={{padding: '0 8px', minHeight: 48, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', marginLeft: i === 0 ? -8 : 0}}
              >
                <div style={{height: 8}} />
                <span style={{...t.labelLarge, color: i === 0 ? p.ink : p.inkFaint}}>{label}</span>
                <div style={{height: 4}} />
                <div style={{width: 18, height: 3, borderRadius: 1.5, background: p.accent, opacity: i === 0 ? 1 : 0}} />
                <div style={{height: 4}} />
              </div>
            ))}
          </div>
          <div style={{height: 16}} />
          <div style={{display: 'flex', paddingRight: 4}}>
            <Stat p={p} label="Latest" value={READINGS[49]} />
            <Stat p={p} label="Lowest" value={68} />
            <Stat p={p} label="Highest" value={131} />
          </div>
          <div style={{height: 16}} />
          <EngravedRule p={p} height={4} />
          <div style={{height: 16}} />
          <Chart p={p} width={300} height={272} drawn={drawn} />
          <div style={{height: 12}} />
          <div style={{display: 'flex', alignItems: 'center', gap: 8}}>
            <div style={{width: 20, height: 12, background: p.groove, borderTop: `1px solid ${alpha(p.edge, 0.7)}`, borderBottom: `1px solid ${alpha(p.edge, 0.7)}`}} />
            <span style={t.bodySmall}>Safe range 50–120 bpm</span>
          </div>
        </Window>
      </div>
      {chrome ? <NavBar p={p} selected={1} /> : null}
    </div>
  );
};

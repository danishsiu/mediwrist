import React from 'react';
import {AbsoluteFill, useCurrentFrame} from 'remotion';
import {P, WAYS, display, easeInOut, k, palette, text} from '../theme';
import {Phone} from '../components/Phone';
import {VitalsScreen} from '../components/App';
import {PaletteScope} from '../components/PalContext';
import {Tile, Wordmark} from '../components/Logo';
import {Title} from '../components/Headline';
import {Studio} from '../components/Stage';

export const LOGO = 105; // on the score's final impact
const DARK_AT = 52; // the four phones switch to dark mode

// 51–60s. The four colour themes, light then dark; then the name.
export const S6Final: React.FC = () => {
  const f = useCurrentFrame();
  const out = k(f, [LOGO - 8, LOGO + 10], [0, 1], easeInOut);
  const dark = k(f, [DARK_AT, DARK_AT + 12], [0, 1], easeInOut);
  return (
    <Studio>
      <AbsoluteFill style={{opacity: 1 - out, scale: String(1 + out * 0.05), filter: `blur(${out * 12}px)`}}>
        <div style={{position: 'absolute', left: 0, right: 0, top: 70, textAlign: 'center', fontFamily: text, fontWeight: 600, fontSize: 24, letterSpacing: 6, color: P.accent, opacity: k(f, [0, 12], [0, 1])}}>
          MAKE IT YOURS
        </div>
        <Title at={2} size={72} align="center" style={{left: 0, right: 0, top: 108}} lines={['Four Colour Themes. Light and Dark.']} />
        {WAYS.map(({id, label}, i) => {
          const a = k(f, [6 + i * 6, 26 + i * 6], [0, 1]);
          const x = 250 + i * 375;
          return (
            <div key={id} style={{position: 'absolute', left: x, top: 245 + (1 - a) * 80, opacity: a, width: 290, display: 'flex', flexDirection: 'column', alignItems: 'center'}}>
              <div style={{position: 'relative', width: 380 * 0.72, height: 848 * 0.72}}>
                <PaletteScope p={palette(id, false)}>
                  <Phone scale={0.72}>
                    <VitalsScreen hr={72 + i} spo2={98} />
                  </Phone>
                </PaletteScope>
                <div style={{position: 'absolute', inset: 0, opacity: dark, clipPath: `inset(0 ${(1 - dark) * 100}% 0 0 round 34px)`}}>
                  <PaletteScope p={palette(id, true)}>
                    <Phone scale={0.72}>
                      <VitalsScreen hr={72 + i} spo2={98} />
                    </Phone>
                  </PaletteScope>
                </div>
              </div>
              <div style={{marginTop: 26, display: 'flex', alignItems: 'center', gap: 12}}>
                <span style={{width: 22, height: 22, borderRadius: 11, background: palette(id, dark > 0.5).key, boxShadow: '0 0 0 2px rgba(255,255,255,0.25)'}} />
                <span style={{fontFamily: display, fontWeight: 500, fontSize: 36, color: P.ink}}>{label}</span>
              </div>
            </div>
          );
        })}
      </AbsoluteFill>

      <AbsoluteFill style={{alignItems: 'center', justifyContent: 'center', opacity: k(f, [LOGO, LOGO + 10], [0, 1])}}>
        <div style={{display: 'flex', alignItems: 'center', gap: 40, translate: `0px ${k(f, [LOGO, LOGO + 50], [20, -40])}px`, scale: String(k(f, [LOGO, LOGO + 30], [0.92, 1]))}}>
          <Tile size={168} draw={k(f, [LOGO + 2, LOGO + 42], [0, 1], easeInOut)} />
          <div style={{opacity: k(f, [LOGO + 10, LOGO + 26], [0, 1]), translate: `${k(f, [LOGO + 10, LOGO + 36], [-30, 0])}px 0px`}}>
            <Wordmark size={172} />
          </div>
        </div>
        <div
          style={{
            position: 'absolute',
            top: 650,
            fontFamily: text,
            fontWeight: 500,
            fontSize: 58,
            color: P.inkSoft,
            opacity: k(f, [150, 170], [0, 1]),
            translate: `0px ${k(f, [150, 174], [20, 0])}px`,
          }}
        >
          Connected Care, Anytime.
        </div>
      </AbsoluteFill>
      <AbsoluteFill style={{background: '#000', opacity: k(f, [236, 266], [0, 1], easeInOut)}} />
    </Studio>
  );
};

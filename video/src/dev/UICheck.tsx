import React from 'react';
import {AbsoluteFill} from 'remotion';
import {Phone} from '../components/Phone';
import {CountdownDialog, TrendsScreen, VitalsScreen} from '../components/App';
import {PaletteScope} from '../components/PalContext';
import {palette} from '../theme';

export const UICheck: React.FC = () => (
  <AbsoluteFill style={{background: '#555', flexDirection: 'row', gap: 90, padding: 80, alignItems: 'center'}}>
    <PaletteScope p={palette('graphite', true)}>
      <Phone>
        <VitalsScreen hr={72} spo2={98} />
      </Phone>
    </PaletteScope>
    <PaletteScope p={palette('indigo', true)}>
      <Phone>
        <VitalsScreen fall={1} hr={72} spo2={98} />
        <CountdownDialog seconds={27} fraction={0.9} calling={false} appear={1} />
      </Phone>
    </PaletteScope>
    <PaletteScope p={palette('teal', false)}>
      <Phone>
        <TrendsScreen draw={1} />
      </Phone>
    </PaletteScope>
    <PaletteScope p={palette('rose', false)}>
      <Phone>
        <VitalsScreen hr={72} spo2={98} />
      </Phone>
    </PaletteScope>
  </AbsoluteFill>
);

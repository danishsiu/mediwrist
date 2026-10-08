import React from 'react';
import {P, display} from '../theme';

// The name beside the logo artwork (../film/components/LogoWrite writes the
// logo itself in, as the app's launch does).
export const Wordmark: React.FC<{size: number; color?: string}> = ({size, color = P.ink}) => (
  <span style={{fontFamily: display, fontWeight: 600, fontSize: size, letterSpacing: -size * 0.02, color, lineHeight: 1}}>MediWrist</span>
);

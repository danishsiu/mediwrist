import React from 'react';
import {AbsoluteFill, Img, staticFile} from 'remotion';
import {Logo} from '../film/app/Chrome';
import '../film/fonts';
import {FONT, LOOK, PHONE} from './theme';

// The YouTube thumbnail (1280x720): the logo, "How to use MediWrist" large,
// and the phone close on "All Clear" (the app's own Vitals screen).

export const HowToThumbnail: React.FC = () => {
  const look = LOOK.light;
  const screenWidth = 560;
  const bezel = 16;
  return (
    <AbsoluteFill style={{background: look.ground}}>
      <div style={{position: 'absolute', left: 72, top: 78}}>
        <Logo height={96} />
      </div>
      <div style={{position: 'absolute', left: 72, top: 236, width: 600, fontFamily: FONT.display, fontWeight: 600, fontSize: 112, lineHeight: 1.02, color: look.ink}}>
        How to use MediWrist
      </div>
      <div
        style={{
          position: 'absolute',
          left: 1280 - screenWidth - bezel * 2 - 40,
          top: 44,
          width: screenWidth + bezel * 2,
          height: (screenWidth * 800) / 360 + bezel * 2,
          borderRadius: 64,
          background: PHONE.body,
          border: `2px solid ${PHONE.lip}`,
        }}
      >
        <div style={{position: 'absolute', left: bezel, top: bezel, width: screenWidth, height: (screenWidth * 800) / 360, borderRadius: 48, overflow: 'hidden'}}>
          <Img src={staticFile('howto/screens/vitals-clear.png')} style={{width: screenWidth, height: (screenWidth * 800) / 360}} />
        </div>
      </div>
    </AbsoluteFill>
  );
};

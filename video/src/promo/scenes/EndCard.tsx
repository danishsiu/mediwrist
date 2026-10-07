import React from 'react';
import {AbsoluteFill} from 'remotion';
import {Headline} from '../components/Headline';
import {LogoWrite} from '../components/LogoWrite';
import {Sfx} from '../components/Sfx';
import {COLOR, FONT} from '../theme';
import {useLayout} from '../layout';
import {SEQ} from '../timing';

/** The end card's words. CONTACT stays empty until there's a real address
 * or link to show; it then appears under the call to action. */
export const TAGLINE = "Know they're okay. Act fast when they're not.";
export const CALL_TO_ACTION = 'Ask us for a demo.';
export const CONTACT = '';

/** 53-60 s. The logo writes itself in, as the app opens; then the promise and what to do next. */
export const EndCard: React.FC = () => {
  const {vertical} = useLayout();
  const end = SEQ.end + 10;
  return (
    <AbsoluteFill style={{justifyContent: 'center', alignItems: 'center', paddingLeft: 90, paddingRight: 90, paddingBottom: vertical ? 120 : 60}}>
      <div style={{display: 'flex', flexDirection: 'column', alignItems: 'center', gap: vertical ? 40 : 30}}>
        <LogoWrite height={vertical ? 210 : 180} from={22} />
        <Headline text="MediWrist" from={66} to={end} reserveSpace size={vertical ? 110 : 96} align="center" />
        <Headline
          text={TAGLINE}
          reserveSpace
          from={90}
          to={end}
          size={vertical ? 64 : 58}
          weight={500}
          color={COLOR.inkSoft}
          align="center"
          maxWidth={vertical ? 900 : 1500}
        />
        <Headline text={CALL_TO_ACTION} from={120} to={end} reserveSpace size={vertical ? 64 : 56} color={COLOR.accent} align="center" style={{marginTop: 14}} />
        {CONTACT ? <Headline text={CONTACT} from={132} to={end} reserveSpace size={vertical ? 46 : 40} family={FONT.text} weight={500} align="center" /> : null}
      </div>
      <Sfx src="audio/whoosh.wav" at={20} volume={0.3} />
    </AbsoluteFill>
  );
};

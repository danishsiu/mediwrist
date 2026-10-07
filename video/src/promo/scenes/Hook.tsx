import React from 'react';
import {AbsoluteFill} from 'remotion';
import {Headline} from '../components/Headline';
import {HeartTrace} from '../components/HeartTrace';
import {useLayout} from '../layout';
import {SEQ} from '../timing';

/** 0-8 s. The worry, said gently, over one steady heartbeat. */
export const Hook: React.FC = () => {
  const {width, height, vertical} = useLayout();
  const size = vertical ? 100 : 96;
  return (
    <AbsoluteFill>
      <HeartTrace width={width} y={height * (vertical ? 0.64 : 0.7)} from={4} beatWidth={vertical ? 150 : 190} beatHeight={vertical ? 80 : 95} />
      <AbsoluteFill
        style={{
          justifyContent: 'center',
          alignItems: 'center',
          paddingLeft: vertical ? 90 : 120,
          paddingRight: vertical ? 90 : 120,
          paddingBottom: vertical ? 420 : 200,
        }}
      >
        <Headline text="You can't be in the room all day." from={18} to={128} size={size} align="center" maxWidth={vertical ? 900 : 1700} style={{position: 'absolute'}} />
        <Headline text="But you can know they're okay." from={136} to={SEQ.hook + 10} size={size} align="center" maxWidth={vertical ? 900 : 1700} style={{position: 'absolute'}} />
      </AbsoluteFill>
    </AbsoluteFill>
  );
};

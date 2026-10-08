import React from 'react';
import {AbsoluteFill, useCurrentFrame, useVideoConfig} from 'remotion';
import {breathe, tween} from '../components/anim';
import {Ground} from '../components/Ground';
import {LogoWrite} from '../components/LogoWrite';
import {LOGO} from '../constants';
import '../fonts';
import {useStage} from '../layout';
import {PLANNED, type SceneTiming} from '../timeline';
import {EASE, FILM, FONT} from '../theme';

// The film opens on MediWrist itself, the way the app opens: the logo writes
// itself in from left to right, the name rises under it, and both lift away
// (growing a little as they fade, as CareLaunchSequence does) onto the bare
// ground scene 1 begins from. The same logo and name as the end card, so the
// film starts and ends on the brand.

const LOGO_ASPECT = 841 / 490;

export const S00Intro: React.FC<{timing?: SceneTiming}> = ({timing = PLANNED.scenes.intro}) => {
  const frame = useCurrentFrame();
  const {fps, width, height} = useVideoConfig();
  const stage = useStage();
  const s = (seconds: number) => Math.round(seconds * fps);
  const b = timing.beats;

  // The logo and name sit as one block in the middle of the frame, sized as
  // on the end card.
  const logoH = stage.logo.height;
  const logoW = logoH * LOGO_ASPECT;
  const gap = 22;
  const nameSize = stage.vertical ? 100 : 110;
  const block = logoH + gap + nameSize * 1.1;
  const top = Math.round((height - block) / 2);

  const written = tween(frame, b.logo, s(LOGO.write), EASE.glide);
  const name = tween(frame, b.name, s(0.7));
  const lift = tween(frame, b.lift, Math.max(1, timing.duration - b.lift), EASE.glide);
  // The name leaves a little ahead of the logo, which lifts and fades last.
  const nameLeave = 1 - tween(frame, b.lift, s(0.35), EASE.glide);
  const drift = breathe(frame, fps, 2, 6);

  return (
    <AbsoluteFill>
      <Ground />
      <AbsoluteFill style={{translate: `0px ${drift}px`}}>
        <div style={{position: 'absolute', left: (width - logoW) / 2, top}}>
          <LogoWrite height={logoH} written={written} lift={lift} />
        </div>
        <div
          style={{
            position: 'absolute',
            left: 0,
            right: 0,
            top: top + logoH + gap,
            textAlign: 'center',
            fontFamily: FONT.display,
            fontWeight: 600,
            fontSize: nameSize,
            lineHeight: 1.1,
            color: FILM.caption,
            opacity: name * nameLeave,
            translate: `0px ${(1 - name) * 26}px`,
            scale: String(1 + 0.14 * lift),
            // Grows about the logo's centre, so it moves out with the logo.
            transformOrigin: `50% ${-(logoH / 2 + gap)}px`,
          }}
        >
          MediWrist
        </div>
      </AbsoluteFill>
    </AbsoluteFill>
  );
};

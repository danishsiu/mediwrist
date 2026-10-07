import React from 'react';
import {Img, interpolate, staticFile, useCurrentFrame, useVideoConfig} from 'remotion';
import {Headline} from '../components/Headline';
import {Highlight} from '../components/Highlight';
import {Phone} from '../components/Phone';
import {Sfx} from '../components/Sfx';
import {PhoneEnter, SplitStage} from '../components/Stage';
import {EASE} from '../theme';
import {DEVICE_ASPECT, REGION, useLayout} from '../layout';
import {SIREN} from '../sound';
import {SEQ, START} from '../timing';

/**
 * 20-27 s. The app is closed: the phone sits on its home screen, and the
 * real fall notification drops in with the app's siren, its timer counting
 * (both captured on an Android emulator running the app).
 */
export const Alert: React.FC = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const {vertical, phone, headline} = useLayout();
  const [x1, y1, x2, y2] = REGION.notification;
  const drop = interpolate(frame, [20, 20 + Math.round(fps * 0.6)], [0, 1], {
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
    easing: EASE.settle,
  });
  // A slow push-in toward the top of the phone, so the notification can be read.
  const push = interpolate(frame, [46, 46 + Math.round(fps * 2)], [1, vertical ? 1.18 : 1.42], {
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
    easing: EASE.move,
  });
  const later = interpolate(frame, [140, 152], [0, 1], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing: EASE.move});
  // Only the notification card of each capture shows, laid over the plain
  // home screen, so the card can arrive the way Android brings it in.
  const clip = `inset(${y1 * 100}% ${(1 - x2) * 100}% ${(1 - y2) * 100}% ${x1 * 100}% round 3.5%)`;
  const card = (src: string, opacity: number) => (
    <Img
      src={staticFile(src)}
      style={{position: 'absolute', inset: 0, width: '100%', height: '100%', objectFit: 'cover', clipPath: clip, opacity}}
    />
  );
  return (
    <>
      <SplitStage
        text={
          <>
            <Headline text="If they fall, you'll know in seconds." from={22} to={120} size={headline} align={vertical ? 'center' : 'left'} />
            <Headline text="Even when the app is closed." from={126} to={SEQ.alert + 10} size={headline} align={vertical ? 'center' : 'left'} />
          </>
        }
        phone={
          <PhoneEnter from={0}>
            <Phone
              layers={[{src: 'promo/device/home.png'}]}
              height={phone}
              aspect={DEVICE_ASPECT}
              style={{scale: push, transformOrigin: '50% 8%'}}
            >
              <div
                style={{
                  position: 'absolute',
                  inset: 0,
                  opacity: drop,
                  translate: `0px ${(drop - 1) * 18}%`,
                }}
              >
                {card('promo/device/alert-13.png', 1)}
                {card('promo/device/alert-09.png', later)}
              </div>
              <Highlight region={REGION.notification} from={40} to={SEQ.alert} radius={30} />
            </Phone>
          </PhoneEnter>
        }
      />
      {/* The app's own fall siren, briefly and at a comfortable level. */}
      <Sfx src="promo/audio/fall_alarm.wav" at={SIREN.at - START.alert} volume={0.3} duration={SIREN.length} fadeOut={Math.round(fps * 0.6)} />
    </>
  );
};

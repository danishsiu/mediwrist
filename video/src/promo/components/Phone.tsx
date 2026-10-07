import React from 'react';
import {Img, staticFile} from 'remotion';
import {COLOR} from '../theme';
import {SCREEN_ASPECT} from '../layout';

export type ScreenLayer = {src: string; opacity?: number};

/**
 * A phone holding real screens of the app. Moulded like the Base Station:
 * a dark bezel with a lit inner edge, no drop shadow. Several layers can be
 * stacked with their own opacity to cross-fade one screen into another.
 * Children are drawn over the screen, in its own coordinates.
 */
export const Phone: React.FC<{
  layers: ScreenLayer[];
  height: number;
  aspect?: number;
  style?: React.CSSProperties;
  children?: React.ReactNode;
}> = ({layers, height, aspect = SCREEN_ASPECT, style, children}) => {
  const width = height * aspect;
  const bezel = Math.round(height * 0.022);
  const radius = Math.round(height * 0.07);
  return (
    <div
      style={{
        position: 'relative',
        width: width + bezel * 2,
        height: height + bezel * 2,
        padding: bezel,
        borderRadius: radius + bezel,
        backgroundColor: COLOR.bezel,
        // The bezel's lit rim, inside its own edge: depth without a shadow.
        boxShadow: `inset 0 0 0 2px ${COLOR.bezelEdge}, inset 0 3px 0 0 rgba(255,255,255,0.10)`,
        ...style,
      }}
    >
      <div style={{position: 'relative', width, height, borderRadius: radius, overflow: 'hidden', backgroundColor: '#000'}}>
        {layers.map((layer, i) => (
          <Img
            key={`${layer.src}-${i}`}
            src={staticFile(layer.src)}
            style={{
              position: 'absolute',
              inset: 0,
              width: '100%',
              height: '100%',
              objectFit: 'cover',
              opacity: layer.opacity ?? 1,
            }}
          />
        ))}
        {children}
      </div>
    </div>
  );
};

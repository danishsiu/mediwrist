import {create} from 'qrcode';
import React, {useMemo} from 'react';

/** A QR code for the end card, drawn as one flat path on a white plate with
 * the standard four-module quiet zone, so a phone camera reads it off the
 * screen. Medium error correction. */
export const QrCode: React.FC<{text: string; size: number; ink: string; radius?: number}> = ({text, size, ink, radius = 0}) => {
  const {d, total} = useMemo(() => {
    const modules = create(text, {errorCorrectionLevel: 'M'}).modules;
    const n = modules.size;
    const quiet = 4;
    // One rectangle per run of dark modules along each row.
    const runs: string[] = [];
    for (let row = 0; row < n; row++) {
      let col = 0;
      while (col < n) {
        if (!modules.get(row, col)) {
          col++;
          continue;
        }
        const start = col;
        while (col < n && modules.get(row, col)) col++;
        runs.push(`M${start + quiet} ${row + quiet}h${col - start}v1h${start - col}z`);
      }
    }
    return {d: runs.join(''), total: n + quiet * 2};
  }, [text]);
  return (
    <svg width={size} height={size} viewBox={`0 0 ${total} ${total}`} shapeRendering="crispEdges" style={{display: 'block', borderRadius: radius}}>
      <rect width={total} height={total} fill="#FFFFFF" />
      <path d={d} fill={ink} />
    </svg>
  );
};

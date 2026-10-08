// A path built from points, so positions along it can be found without
// measuring the DOM: the signal line and anything that travels on it.

export type Pt = [number, number];

/** Samples a cubic Bézier into points (the start point excluded). */
export const cubic = (p0: Pt, p1: Pt, p2: Pt, p3: Pt, steps = 24): Pt[] =>
  Array.from({length: steps}, (_, i) => {
    const t = (i + 1) / steps;
    const u = 1 - t;
    const a = u * u * u;
    const b = 3 * u * u * t;
    const c = 3 * u * t * t;
    const d = t * t * t;
    return [a * p0[0] + b * p1[0] + c * p2[0] + d * p3[0], a * p0[1] + b * p1[1] + c * p2[1] + d * p3[1]];
  });

/** One heartbeat from addHeartbeat() in ../lib/mediwrist_logo.dart,
 * starting on the baseline at x, y (the start point excluded). */
export const heartbeat = (x: number, y: number, width: number, height: number): Pt[] =>
  [
    [0.14, 0],
    [0.21, -0.14],
    [0.28, 0],
    [0.36, 0],
    [0.41, 0.16],
    [0.49, -1],
    [0.57, 0.48],
    [0.63, 0],
    [0.72, 0],
    [0.81, -0.24],
    [0.9, 0],
    [1, 0],
  ].map(([dx, dy]) => [x + dx * width, y + dy * height] as Pt);

/** The wristband's signal route: out of the band, through one heartbeat
 * (the logo's), and into the phone. The heartbeat's baseline starts at
 * `beatAt`; by default at `beat.at` (the stage's shared spot, landscape),
 * else in the open ground halfway between the two (landscape) or just under
 * the band (vertical). With no room for it, the
 * line runs straight in. */
export const signalRoute = (from: Pt, to: Pt, beat: {w: number; h: number; at?: Pt}, vertical: boolean, beatAt?: Pt): Pt[] => {
  if (!vertical) {
    const at: Pt = beatAt ?? beat.at ?? [(from[0] + to[0]) / 2 - beat.w / 2, from[1] * 0.35 + to[1] * 0.65];
    if (at[0] - from[0] < 90 || to[0] - (at[0] + beat.w) < 70) {
      return [from, ...cubic(from, [from[0] + 60, from[1] - 30], [to[0] - 80, to[1]], to)];
    }
    const out: Pt = [at[0] + beat.w, at[1]];
    return [
      from,
      ...cubic(from, [from[0] + 40, from[1] - 50], [at[0] - Math.min(150, (at[0] - from[0]) * 0.6), at[1]], at),
      ...heartbeat(at[0], at[1], beat.w, beat.h),
      ...cubic(out, [out[0] + Math.min(60, (to[0] - out[0]) * 0.4), out[1]], [to[0] - Math.min(60, (to[0] - out[0]) * 0.5), to[1]], to),
    ];
  }
  // Vertical: down out of the band and right through the heartbeat, then
  // down and back into the phone's upper right edge, below the heartbeat:
  // the line runs one way and never crosses itself.
  const at: Pt = beatAt ?? [from[0] + 30, from[1] + 52];
  const out: Pt = [at[0] + beat.w, at[1]];
  return [
    from,
    ...cubic(from, [from[0], from[1] + 30], [at[0] - 20, at[1]], at),
    ...heartbeat(at[0], at[1], beat.w, beat.h),
    ...cubic(out, [out[0] + 40, out[1] + 70], [to[0] + 70, to[1]], to),
  ];
};

export const polyline = (points: Pt[]) => {
  const lengths = [0];
  for (let i = 1; i < points.length; i++) {
    const [x0, y0] = points[i - 1];
    const [x1, y1] = points[i];
    lengths.push(lengths[i - 1] + Math.hypot(x1 - x0, y1 - y0));
  }
  const total = lengths[lengths.length - 1];
  const d = points.map(([x, y], i) => `${i === 0 ? 'M' : 'L'} ${x.toFixed(2)} ${y.toFixed(2)}`).join(' ');
  /** The point a fraction of the way along the path. */
  const at = (fraction: number): Pt => {
    const target = Math.min(1, Math.max(0, fraction)) * total;
    let i = 1;
    while (i < lengths.length - 1 && lengths[i] < target) i++;
    const span = lengths[i] - lengths[i - 1] || 1;
    const t = (target - lengths[i - 1]) / span;
    const [x0, y0] = points[i - 1];
    const [x1, y1] = points[i];
    return [x0 + (x1 - x0) * t, y0 + (y1 - y0) * t];
  };
  return {d, total, at};
};

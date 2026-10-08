import {cubic, heartbeat, type Pt} from '../../components/path';
import {type Stage} from '../../layout';

// The signal's route through scene 4.
//
// Landscape: the heartbeat stays exactly where scenes 2 and 3 put it, in the
// open ground past the room pane (the approved look sample: x 1012, y 452),
// and the line runs from wherever the band is to wherever the open phone is.
// While the two phones share the stage, the open phone stands over the
// heartbeat, so the beat and the line's last stretch simply pass behind it:
// the heartbeat is never flattened or dropped (a red line losing its
// heartbeat during a fall would read as a flatline).
//
// Vertical: the shared signalRoute(), whose heartbeat sits just past the
// band, as scene 3 has it.

type Beat = {w: number; h: number};

/** Where the heartbeat sits in the landscape film (a copy of
 * S03AllClear/route.ts's beatAtFor, kept here so this scene touches no other
 * scene's files). */
export const restBeat = (stage: Stage): Pt => [stage.room.x + stage.room.w + 46, stage.room.y + 340];

/** signalRoute()'s landscape branch with the heartbeat always at `at`. The
 * shared one swaps to a plain curve when the beat doesn't fit between the
 * band and the phone; this one never does, so the line never jumps. When the
 * phone is left of the beat, the route's last stretch doubles back to the
 * phone's edge without ever crossing it (every control point lies right of
 * the edge), so it stays hidden behind the phone. */
export const beatRoute = (from: Pt, to: Pt, beat: Beat, at: Pt): Pt[] => {
  const out: Pt = [at[0] + beat.w, at[1]];
  return [
    from,
    ...cubic(from, [from[0] + 40, from[1] - 50], [at[0] - Math.min(150, (at[0] - from[0]) * 0.6), at[1]], at),
    ...heartbeat(at[0], at[1], beat.w, beat.h),
    ...cubic(out, [out[0] + Math.min(60, (to[0] - out[0]) * 0.4), out[1]], [to[0] - Math.min(60, (to[0] - out[0]) * 0.5), to[1]], to),
  ];
};

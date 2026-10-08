import {type Pt, signalRoute} from '../../components/path';
import {type Stage} from '../../layout';

/** Where the line's heartbeat sits. Landscape: in the open ground just past
 * the room pane's right edge, as in the approved look sample (dev/LookSample:
 * x 1012, y 452 with the room at stage.room), so the beat never draws over
 * the room. Vertical: signalRoute's own default (just under the band). */
export const meetBeatAt = (stage: Stage): Pt | undefined =>
  stage.vertical ? undefined : [stage.room.x + stage.room.w + 46, stage.room.y + 340];

/** The cyan line from the band to the phone, for this stage. */
export const meetRoute = (stage: Stage, band: Pt, into: Pt): Pt[] => signalRoute(band, into, stage.beat, stage.vertical, meetBeatAt(stage));

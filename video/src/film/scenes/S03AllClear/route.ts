import {type Pt} from '../../components/path';
import {type Stage} from '../../layout';

/** Where the line's heartbeat sits: exactly where scene 2 leaves it (a copy
 * of S02Meet/route.ts's meetBeatAt, kept here so this scene touches no other
 * scene's files). Landscape: in the open ground just past the room pane's
 * right edge, as in the approved look sample (x 1012, y 452). Vertical:
 * signalRoute's own default, just under the band. */
export const beatAtFor = (stage: Stage): Pt | undefined =>
  stage.vertical ? undefined : [stage.room.x + stage.room.w + 46, stage.room.y + 340];

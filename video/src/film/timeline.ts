import {END_CARD, FALL, FPS, LINES, type LineId, LOGO, LOOK_TIMING, LOOKS_SEQUENCE, MAX_FRAMES, PAUSE, SCENE_MIN, SCORE} from './constants';

// Turns the voiceover's durations into the film's timing: how long each scene
// is, where each line starts, when each caption or headline shows, and each
// scene's named beats. Every value here is in frames, relative to the scene's
// start unless it says otherwise. Scenes read `timing.beats.<name>`; none of
// them hard-codes a moment that the voice decides.

export type Durations = Record<LineId, number>;

export const plannedDurations = (): Durations =>
  Object.fromEntries(Object.entries(LINES).map(([id, line]) => [id, line.planned])) as Durations;

export type Cue = {from: number; duration: number};

/** A line on screen, whole: a caption or a headline. */
export type Chunk = {id: LineId; text: string; show: 'caption' | 'headline'; from: number; to: number};

export type SceneId = 'worry' | 'meet' | 'allClear' | 'fall' | 'support' | 'personalise' | 'end';

export type SceneTiming = {
  from: number;
  duration: number;
  /** Lines, relative to the scene's start. */
  lines: Partial<Record<LineId, Cue>>;
  /** What shows on screen, relative to the scene's start. */
  chunks: Chunk[];
  /** Named moments, relative to the scene's start. */
  beats: Record<string, number>;
};

export type Timeline = {
  scenes: Record<SceneId, SceneTiming>;
  total: number;
  /** Absolute frames: the phone alarming (from the alarm to the call), the
   * cutaway to the caregiver, "Mark as safe", and the fall's hard cut. */
  siren: Cue;
  cutaway: Cue;
  keyPress: number;
  fallCut: number;
  cleared: number;
  /** Every line, in absolute frames, for the soundtrack and the music's ducking. */
  voice: {id: LineId; from: number; duration: number}[];
};

export const SCENE_ORDER: SceneId[] = ['worry', 'meet', 'allClear', 'fall', 'support', 'personalise', 'end'];

const f = (seconds: number) => Math.round(seconds * FPS);
const end = (cue: Cue) => cue.from + cue.duration;

/** The film's length, which the score is written to (SCORE.length). */
export const FILM_FRAMES = f(SCORE.length);

type Part = {duration: number; lines: Partial<Record<LineId, Cue>>; chunks: Chunk[]; beats: Record<string, number>};

const cue = (s: Durations, id: LineId, from: number): Cue => ({from, duration: f(s[id])});

/** A line shown whole from its first word. A caption stays a moment past its
 * last word, and never past `until` (the next thing in its place); a
 * headline holds until `until`. */
const show = (id: LineId, c: Cue, until?: number): Chunk[] => {
  const line = LINES[id];
  if (line.show === 'none') return [];
  const to = end(c) + f(PAUSE.hold);
  if (until === undefined) return [{id, text: line.text, show: line.show, from: c.from, to}];
  return [{id, text: line.text, show: line.show, from: c.from, to: line.show === 'headline' ? Math.max(until, c.from + 1) : Math.min(Math.max(to, c.from + 1), until)}];
};

/** The question, then the problem, over the two rooms. The rooms are there
 * on the first frame; the question is readable within half a second. */
const worryScene = (s: Durations): Part => {
  const a = cue(s, '01a', f(0.15));
  const b = cue(s, '01b', Math.max(end(a) + f(1.6), f(3.3)));
  return {
    duration: Math.max(f(SCENE_MIN.worry), end(b) + f(PAUSE.hold) + f(0.4)),
    lines: {'01a': a, '01b': b},
    chunks: [...show('01a', a, b.from), ...show('01b', b)],
    beats: {
      /** The caregiver stops typing and looks toward the phone on her desk. */
      turn: f(0.8),
    },
  };
};

/** The logo over the dimmed rooms, then the band, the phone and the
 * readings. */
const meetScene = (s: Durations): Part => {
  const logo = f(LOGO.lead);
  const a = cue(s, '02a', logo + f(0.5));
  const lift = Math.max(logo + f(LOGO.write + LOGO.hold), end(a) + f(0.3));
  const back = lift + f(LOGO.lift);
  const b = cue(s, '02b', back + f(0.1));
  const c = cue(s, '02c', end(b) + f(PAUSE.between));
  const d = cue(s, '02d', end(c) + f(PAUSE.between));
  return {
    duration: Math.max(f(SCENE_MIN.meet), end(d) + f(0.8)),
    lines: {'02a': a, '02b': b, '02c': c, '02d': d},
    chunks: [...show('02b', b, c.from), ...show('02c', c, d.from), ...show('02d', d)],
    beats: {
      /** The rooms dim, the logo writes in, the name rises. */
      logo,
      name: logo + f(0.45),
      /** The logo lifts away and the rooms come back up. */
      lift,
      back,
      /** "They wear the wristband.": the band lights and the room closes in. */
      band: back,
      wrist: b.from,
      /** "You keep the app.": the caregiver's phone rises. */
      phone: c.from,
      /** "Their readings come straight to your phone.": the line draws. */
      readings: d.from,
    },
  };
};

/** The ground brightens; a slow push-in on the status panel and readings. */
const allClearScene = (s: Durations): Part => {
  const a = cue(s, '03a', f(0.8));
  const b = cue(s, '03b', end(a) + f(PAUSE.between));
  const c = cue(s, '03c', end(b) + f(PAUSE.between));
  return {
    duration: Math.max(f(SCENE_MIN.allClear), end(c) + f(PAUSE.hold) + f(0.5)),
    lines: {'03a': a, '03b': b, '03c': c},
    chunks: [...show('03a', a, b.from), ...show('03b', b, c.from), ...show('03c', c)],
    beats: {
      /** The status ring redraws, clockwise from the top. */
      ring: f(0.15),
      /** The push-in starts; the room steps away. */
      push: f(0.2),
      /** "Heart rate and blood oxygen": the readings update, in range. */
      heart: b.from + f(0.3),
      oxygen: b.from + f(1.1),
      /** Back to 72 and 98 after "All clear.". */
      settle: c.from + f(0.6),
    },
  };
};

/** Hard cuts: the wrist, the phone alarming, the countdown; a cutaway to the
 * caregiver covers the jump to its last seconds; the call; the two phones;
 * the parent answering; "Mark as safe". Each beat follows the one before
 * it, so the scene stretches or shrinks with the voice. */
const fallScene = (s: Durations): Part => {
  const a = cue(s, '04a', f(0.15));
  // The phone alarms: the countdown and the siren start here.
  const alarm = f(FALL.wrist);
  // The push-in waits for the first caption to leave, and the headline
  // waits until the phone has moved clear of its column.
  const push = Math.max(alarm + f(1.2), end(a) + f(PAUSE.hold));
  const b = cue(s, '04b', push + f(0.9));
  const away = b.from + Math.max(f(2.6), b.duration + f(0.5));
  const back = away + f(FALL.cutaway);
  const zero = back + f(FALL.lastSeconds);
  const c = cue(s, '04c', back + f(0.3));
  const pairIn = Math.max(zero + f(0.6), end(c) + f(PAUSE.hold) + f(0.05));
  const d = cue(s, '04d', pairIn + f(0.5));
  const room = Math.max(d.from + f(2.4), end(d) + f(0.9));
  const ring = room + f(FALL.ringAfter);
  const answer = ring + f(FALL.pickUpAfter);
  const answered = answer + f(0.6);
  const app = answered + f(0.8);
  const e = cue(s, '04e', app + f(0.35));
  const press = Math.max(end(e) - f(0.3), app + f(1.8));
  const cleared = press + f(0.15);
  return {
    duration: Math.max(f(SCENE_MIN.fall), cleared + f(FALL.settle)),
    lines: {'04a': a, '04b': b, '04c': c, '04d': d, '04e': e},
    chunks: [...show('04a', a, b.from), ...show('04b', b, away), ...show('04c', c, pairIn), ...show('04d', d, room), ...show('04e', e)],
    beats: {
      /** Hard cut in: the wrist, the band already red, rings pulsing. */
      wrist: 0,
      /** Hard cut to the phone: the countdown dialog at 15, the siren, the
       * shake, red rings pulsing out from it. */
      alarm,
      /** The slow push-in on the countdown ring, under the headline. */
      push,
      /** The cutaway to the caregiver: her phone buzzes on the desk and she
       * picks it up. */
      away,
      /** Back on her screen, the countdown at its last seconds. */
      back,
      /** The countdown runs out: "Calling…", then the phone's call screen. */
      zero,
      callScreen: zero + f(0.5),
      /** The two phones, app open and app closed, both calling. */
      pairIn,
      /** Hard cut to the parent's room: their phone rings; they answer. */
      room,
      ring,
      answer,
      answered,
      /** The caregiver back in the app, pushed in on the fall status panel. */
      app,
      /** "Mark as safe" sinks; the ring redraws green and the ground
       * brightens. */
      press,
      cleared,
    },
  };
};

/** Trends, then Alerts with a push-in on the alert card, then Device. */
const supportScene = (s: Durations): Part => {
  const a = cue(s, '05a', f(0.4));
  const alerts = end(a) + f(PAUSE.between);
  const b = cue(s, '05b', alerts + f(0.4));
  const device = end(b) + f(PAUSE.hold) + f(0.1);
  return {
    duration: Math.max(f(SCENE_MIN.support), device + f(1.3)),
    lines: {'05a': a, '05b': b},
    chunks: [...show('05a', a, alerts), ...show('05b', b)],
    beats: {
      trends: 0,
      /** "Get an alert…": the tab slides to Alerts, the phone pushes in on
       * the alert card, and the alert arrives. */
      alerts,
      alertArrives: alerts + f(0.35),
      /** After the line: the phone eases back and the tab slides to Device. */
      device,
    },
  };
};

const personaliseScene = (s: Durations): Part => {
  const line = cue(s, '06', f(0.3));
  // The first look holds a moment; then a new one every LOOK_TIMING.each;
  // the last (Rose, dark) holds to the end.
  const beats: Record<string, number> = {};
  LOOKS_SEQUENCE.forEach((_, i) => {
    beats[`look${i}`] = i === 0 ? 0 : f(LOOK_TIMING.first) + (i - 1) * f(LOOK_TIMING.each);
  });
  const lastLook = beats[`look${LOOKS_SEQUENCE.length - 1}`];
  const duration = Math.max(f(SCENE_MIN.personalise), lastLook + f(1.0), end(line) + f(0.8));
  return {duration, lines: {'06': line}, chunks: show('06', line), beats};
};

/** The two rooms again, calm, with the tagline where the question was; then
 * the end card, held while the score's last chord rings out. Its length is
 * set in buildTimeline, so the film ends where the score does. */
const endScene = (s: Durations): Part => {
  const a = cue(s, '07', f(0.45));
  const card = Math.max(f(2.6), end(a) + f(0.3));
  const built = card + f(1.7);
  return {
    duration: Math.max(f(SCENE_MIN.end), built + f(END_CARD.hold)),
    lines: {'07': a},
    // The scene draws the tagline itself, since it glides up into the card.
    chunks: [],
    beats: {
      rooms: 0,
      tagline: a.from,
      card,
      logo: card + f(0.1),
      name: card + f(0.45),
      cta: card + f(0.9),
      small: card + f(1.2),
      built,
    },
  };
};

export const buildTimeline = (seconds: Durations): Timeline => {
  const parts: Record<SceneId, Part> = {
    worry: worryScene(seconds),
    meet: meetScene(seconds),
    allClear: allClearScene(seconds),
    fall: fallScene(seconds),
    support: supportScene(seconds),
    personalise: personaliseScene(seconds),
    end: endScene(seconds),
  };

  let at = 0;
  const scenes = {} as Record<SceneId, SceneTiming>;
  for (const id of SCENE_ORDER) {
    const part = parts[id];
    // The end card holds until the score's last chord has rung out.
    const duration = id === 'end' ? Math.max(part.duration, FILM_FRAMES - at) : part.duration;
    scenes[id] = {from: at, ...part, duration};
    at += duration;
  }

  const voice = SCENE_ORDER.flatMap((id) =>
    Object.entries(scenes[id].lines).map(([line, c]) => ({id: line as LineId, from: scenes[id].from + c!.from, duration: c!.duration})),
  );

  if (at > FILM_FRAMES) {
    console.warn(`MediWrist film is ${(at / FPS).toFixed(1)} s, past the score's ${(FILM_FRAMES / FPS).toFixed(1)} s: shorten the script or rewrite the score (scripts/make-score.mjs).`);
  }
  if (at > MAX_FRAMES) {
    console.warn(`MediWrist film is ${(at / FPS).toFixed(1)} s, over the 70 s limit: shorten the script.`);
  }

  const fall = scenes.fall;
  return {
    scenes,
    total: at,
    siren: {from: fall.from + fall.beats.alarm, duration: fall.beats.zero - fall.beats.alarm},
    cutaway: {from: fall.from + fall.beats.away, duration: fall.beats.back - fall.beats.away},
    keyPress: fall.from + fall.beats.press,
    fallCut: fall.from,
    cleared: fall.from + fall.beats.cleared,
    voice,
  };
};

export const PLANNED = buildTimeline(plannedDurations());

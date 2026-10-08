import {FALL, FPS, LINES, type LineId, LOGO, LOOK_TIMING, LOOKS_SEQUENCE, MAX_FRAMES, PAUSE, SCENE_MIN} from './constants';

// Turns the voiceover's durations into the film's timing: how long each scene
// is, where each line starts, when each caption chunk shows, and each scene's
// named beats. Every value here is in frames, relative to the scene's start
// unless it says otherwise. Scenes read `timing.beats.<name>`; none of them
// hard-codes a moment that the voice decides.

export type Durations = Record<LineId, number>;

export const plannedDurations = (): Durations =>
  Object.fromEntries(Object.entries(LINES).map(([id, line]) => [id, line.planned])) as Durations;

export type Cue = {from: number; duration: number};
export type Chunk = {text: string; from: number; to: number};

export type SceneId = 'intro' | 'worry' | 'meet' | 'allClear' | 'fall' | 'support' | 'personalise' | 'end';

export type SceneTiming = {
  from: number;
  duration: number;
  /** Lines, relative to the scene's start. */
  lines: Partial<Record<LineId, Cue>>;
  /** Caption chunks, relative to the scene's start. */
  chunks: Chunk[];
  /** Named moments, relative to the scene's start. */
  beats: Record<string, number>;
};

export type Timeline = {
  scenes: Record<SceneId, SceneTiming>;
  total: number;
  /** Absolute frames. */
  siren: Cue;
  keyPress: number;
  /** Every line, in absolute frames, for the soundtrack and the music's ducking. */
  voice: {id: LineId; from: number; duration: number}[];
};

export const SCENE_ORDER: SceneId[] = ['intro', 'worry', 'meet', 'allClear', 'fall', 'support', 'personalise', 'end'];

const f = (seconds: number) => Math.round(seconds * FPS);

/** A sentence end earns a longer share than its words alone: the breath. */
const weight = (text: string) => text.split(' ').length + (/[.?!]$/.test(text) ? 1.2 : /[,:]$/.test(text) ? 0.5 : 0);

/** Spreads a line's caption chunks over its spoken length, by weight. Each
 * chunk holds until the next; the last one stays a moment past the voice. */
export const chunksFor = (id: LineId, cue: Cue): Chunk[] => {
  const captions = LINES[id].captions;
  const total = captions.reduce((sum, text) => sum + weight(text), 0);
  let at = cue.from;
  return captions.map((text, i) => {
    const length = (cue.duration * weight(text)) / total;
    const chunk = {
      text,
      from: Math.round(at),
      to: i === captions.length - 1 ? cue.from + cue.duration + f(0.35) : Math.round(at + length),
    };
    at += length;
    return chunk;
  });
};

const end = (cue: Cue) => cue.from + cue.duration;

type Part = {duration: number; lines: Partial<Record<LineId, Cue>>; chunks: Chunk[]; beats: Record<string, number>};

/** The film opens on the logo: it writes itself in, the name rises under
 * it, and both lift away into scene 1. No voice; the music is fading in. */
const introScene = (): Part => {
  const logo = f(LOGO.lead);
  const lift = logo + f(LOGO.write + LOGO.hold);
  return {
    duration: lift + f(LOGO.lift),
    lines: {},
    chunks: [],
    beats: {logo, name: logo + f(0.45), lift},
  };
};

const worryScene = (s: Durations): Part => {
  const line = {from: f(0.8), duration: f(s['01'])};
  const chunks = chunksFor('01', line);
  return {
    duration: Math.max(f(SCENE_MIN.worry), end(line) + f(PAUSE.after) + f(0.6)),
    lines: {'01': line},
    chunks,
    beats: {
      /** The parent's room rises in, then the caregiver's. */
      home: 0,
      work: f(0.35),
      /** "are they okay?": the caregiver turns toward their phone. */
      turn: chunks[1].from,
    },
  };
};

const meetScene = (s: Durations): Part => {
  const line = {from: f(0.4), duration: f(s['02'])};
  const chunks = chunksFor('02', line);
  return {
    duration: Math.max(f(SCENE_MIN.meet), end(line) + f(0.8)),
    lines: {'02': line},
    chunks,
    beats: {
      /** "Meet MediWrist.": the band on the parent's wrist lights. */
      band: chunks[0].from,
      /** "They wear the wristband,": the room closes in on the wrist. */
      wrist: chunks[1].from,
      /** "you keep the app,": the caregiver's phone rises. */
      phone: chunks[2].from,
      /** "and their readings come straight to your phone.": the line draws
       * from the band to the phone and the readings ride along it. */
      readings: chunks[3].from,
    },
  };
};

const allClearScene = (s: Durations): Part => {
  const line = {from: f(PAUSE.before), duration: f(s['03'])};
  const chunks = chunksFor('03', line);
  return {
    duration: Math.max(f(SCENE_MIN.allClear), end(line) + f(PAUSE.after) + f(1.4)),
    lines: {'03': line},
    chunks,
    beats: {
      /** The status ring redraws, clockwise from the top. */
      ring: f(0.15),
      /** "Heart rate and blood oxygen,": the readings update in range. */
      heart: chunks[1].from + f(0.3),
      oxygen: chunks[1].from + f(1.1),
      /** "both in their safe range.": the beads slide, staying in the green. */
      range: chunks[2].from,
      /** "All clear.": a slow look back at the status panel. */
      calm: chunks[3].from,
    },
  };
};

const fallScene = (s: Durations): Part => {
  // The first line, then the siren with no narration, the countdown and the
  // call, the parent answering, then "Mark as safe". Each beat follows the
  // one before it, so the scene stretches or shrinks with the voice.
  const a = {from: f(FALL.lead), duration: f(s['04a'])};
  const wake = end(a) + f(FALL.wake);
  const siren = {from: wake, duration: f(FALL.siren)};
  const b = {from: end(siren) + f(FALL.gap), duration: f(s['04b'])};
  const bChunks = chunksFor('04b', b);
  // The countdown runs in real seconds from 15 until "If you can't", then
  // dissolves to its last seconds, which run in real time to zero.
  const skip = bChunks[1].from;
  // Long enough to read as a deliberate time-skip, not a jump cut.
  const last = skip + f(0.6);
  const zero = last + f(FALL.lastSeconds);
  const ring = zero + f(FALL.ringAfter);
  const answer = ring + f(FALL.pickUpAfter);
  const answered = answer + f(0.6);
  const c = {from: Math.max(end(b) + f(0.4), answered + f(0.3)), duration: f(s['04c'])};
  // The call stays connected while "Once you know they're fine," is said,
  // so the caregiver is seen to find out before marking them safe.
  const app = Math.max(c.from + f(1.2), answered + f(1.6));
  const press = Math.max(end(c) - f(0.3), app + f(1.0));
  return {
    duration: Math.max(f(SCENE_MIN.fall), Math.max(end(c), press + f(0.3)) + f(FALL.settle)),
    lines: {'04a': a, '04b': b, '04c': c},
    chunks: [...chunksFor('04a', a), {text: '__siren__', from: siren.from, to: end(siren)}, ...bChunks, ...chunksFor('04c', c)],
    beats: {
      /** The room has closed in on the wrist. */
      closeIn: 0,
      /** The band's lit edge turns red, and a red pulse runs along the line. */
      red: a.from,
      /** The pulse reaches the phone: the app turns to its fall state, the
       * countdown dialog rises, the phone buzzes and the siren starts. */
      wake,
      siren: siren.from,
      sirenEnd: end(siren),
      /** The dialog's first second: it reads 15 here, one less each second. */
      countdown: wake,
      /** "If you can't": the countdown dissolves to its last seconds. */
      skip,
      last,
      /** A second phone, locked (the app closed), slides in beside the first,
       * its notification's timer on the same second. */
      pairIn: skip + f(0.4),
      /** Both reach zero: the dialog lights "Calling", then the phone's own
       * call screen takes over on both. */
      zero,
      callScreen: zero + f(0.5),
      /** The room pulls back from the wrist. */
      roomOut: zero + f(0.1),
      /** The parent's own phone rings; they lift it to their ear. */
      ring,
      answer,
      answered,
      /** The locked phone leaves; the call is over and the caregiver is back
       * in the app, on Vitals in its fall state; the parent lowers the phone. */
      pairOut: answered,
      app,
      lower: app + f(0.2),
      /** "Mark as safe" sinks, and the screen clears: the ring redraws green,
       * the band and the line turn cyan again. */
      press,
      cleared: press + f(0.15),
    },
  };
};

const supportScene = (s: Durations): Part => {
  const line = {from: f(0.4), duration: f(s['05'])};
  const chunks = chunksFor('05', line);
  return {
    duration: Math.max(f(SCENE_MIN.support), end(line) + f(1.8)),
    lines: {'05': line},
    chunks,
    beats: {
      /** Trends: the chart draws itself from the left. */
      trends: 0,
      /** "Get an alert": the tab slides to Alerts and an amber alert arrives. */
      alerts: chunks[1].from,
      alertArrives: chunks[1].from + f(0.35),
      /** After the line: the tab slides to Device and the battery ring fills. */
      device: end(line) - f(0.4),
    },
  };
};

const personaliseScene = (s: Durations): Part => {
  const line = {from: f(0.3), duration: f(s['06'])};
  // The first look holds a moment; then a new one every LOOK_TIMING.each;
  // the last (Rose, dark) holds to the end.
  const beats: Record<string, number> = {};
  LOOKS_SEQUENCE.forEach((_, i) => {
    beats[`look${i}`] = i === 0 ? 0 : f(LOOK_TIMING.first) + (i - 1) * f(LOOK_TIMING.each);
  });
  const lastLook = beats[`look${LOOKS_SEQUENCE.length - 1}`];
  const duration = Math.max(f(SCENE_MIN.personalise), lastLook + f(1.0), end(line) + f(0.8));
  return {duration, lines: {'06': line}, chunks: chunksFor('06', line), beats};
};

const endScene = (s: Durations): Part => {
  const line = {from: f(1.0), duration: f(s['07'])};
  return {
    duration: Math.max(f(SCENE_MIN.end), end(line) + f(2.6)),
    lines: {'07': line},
    chunks: [],
    beats: {
      /** The cyan line runs in from the left and leads into the logo. */
      trace: 0,
      logo: f(0.3),
      name: f(0.9),
      /** "Peace of mind, wherever you are.", as it's said. */
      tagline: line.from + Math.round(line.duration * 0.28),
      cta: end(line) - f(0.3),
    },
  };
};

export const buildTimeline = (seconds: Durations): Timeline => {
  const parts: Record<SceneId, Part> = {
    intro: introScene(),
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
    scenes[id] = {from: at, ...part};
    at += part.duration;
  }

  const voice = SCENE_ORDER.flatMap((id) =>
    Object.entries(scenes[id].lines).map(([line, cue]) => ({id: line as LineId, from: scenes[id].from + cue!.from, duration: cue!.duration})),
  );

  if (at > MAX_FRAMES) {
    // The voice decides the length; if it runs past 70 s the script needs
    // shortening, not the pauses.
    console.warn(`MediWrist film is ${(at / FPS).toFixed(1)} s, over the 70 s limit: shorten the script.`);
  }

  const fall = scenes.fall;
  return {
    scenes,
    total: at,
    siren: {from: fall.from + fall.beats.siren, duration: fall.beats.sirenEnd - fall.beats.siren},
    keyPress: fall.from + fall.beats.press,
    voice,
  };
};

export const PLANNED = buildTimeline(plannedDurations());

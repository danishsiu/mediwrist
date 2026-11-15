import {type Anchor, CHAPTERS, type Chapter, narration, plannedSeconds, type TargetRef} from './script';

// The how-to's timeline, in frames: each chapter's title card, its narration,
// and every shot, tap, label and camera move resolved from the words they're
// written against. Built from the recordings' real lengths (measured in
// calculateMetadata), so each chapter lasts as long as its narration.
//
// A phrase's time is estimated from where it falls in the chapter's text:
// characters, plus a breath at each comma and a pause at each full stop,
// spread over the recording. The same estimate times the captions.

export const FPS = 30;

/** Seconds. */
export const PACE = {
  /** The title card before each chapter after the first. */
  card: 1.6,
  /** The opening, before the first word: the logo writes itself in. */
  intro: 1.3,
  /** The fall chapter: the siren, before the narration. */
  siren: 2.0,
  /** From the card (or siren) to the first word. */
  preRoll: 0.3,
  /** After the last word. */
  tail: 0.8,
  /** The last chapter holds this long after its last word. */
  outroHold: 3.0,
  /** YouTube needs every chapter to be at least 10 seconds long. */
  minChapter: 11,
  /** Silence at the start and end of a recording, assumed. */
  leadIn: 0.12,
  leadOut: 0.2,
  /** A tap's screen change follows the tap by this much. */
  tapToScreen: 0.3,
} as const;

const PAUSE_WEIGHT: Record<string, number> = {'.': 10, '?': 8, '!': 8, ':': 6, ',': 4, ';': 5};

/** Seconds into the recording at which each character of `text` is said. */
const speechClock = (text: string, seconds: number) => {
  const weights: number[] = [];
  let total = 0;
  for (const ch of text) {
    weights.push(total);
    total += 1 + (PAUSE_WEIGHT[ch] ?? 0);
  }
  const speech = Math.max(0.5, seconds - PACE.leadIn - PACE.leadOut);
  return (index: number) => PACE.leadIn + (Math.min(total, index >= text.length ? total : weights[index]) / total) * speech;
};

export type Cue = {from: number; to: number; text: string};

export type ResolvedShot = {
  from: number;
  to: number;
  screen: string;
  countdown?: {from: number; hold?: boolean};
  steps: {text: string; at: number}[];
  taps: {target: string; at: number; then?: string}[];
  rings: {target: string; at: number}[];
  cams: {at: number; target: TargetRef | null; scale: number}[];
  cuts: {at: number; screen: string}[];
  shake: boolean;
  clip?: string;
};

export type ChapterTiming = {
  index: number;
  title: string;
  dark: boolean;
  intro: boolean;
  outro: boolean;
  /** Frames, from the start of the video. */
  from: number;
  duration: number;
  /** Frames, from the start of the chapter. */
  card: number;
  content: number;
  voice: number;
  voiceDuration: number;
  siren: number | null;
  phoneIn: number;
  shots: ResolvedShot[];
  /** Frames, from the start of the chapter. */
  cues: Cue[];
};

export type Timeline = {chapters: ChapterTiming[]; total: number};

/** One caption a sentence, or two for a long one, split at the comma
 * nearest its middle; the words are exactly the narration's. */
const captionParts = (line: string): string[] => {
  if (line.length <= 84) return [line];
  const middle = line.length / 2;
  let best = -1;
  for (let i = 0; i < line.length; i++) {
    if ((line[i] === ',' || line[i] === ':') && line[i + 1] === ' ' && (best < 0 || Math.abs(i - middle) < Math.abs(best - middle))) best = i;
  }
  return best < 0 ? [line] : [line.slice(0, best + 1), line.slice(best + 2)];
};

const buildChapter = (chapter: Chapter, index: number, from: number, voiceSeconds: number): ChapterTiming => {
  const f = (seconds: number) => Math.round(seconds * FPS);
  const card = chapter.intro ? 0 : f(PACE.card);
  const siren = chapter.siren ? card : null;
  const content = card;
  const voice = (chapter.intro ? f(PACE.intro) : card) + (chapter.siren ? f(PACE.siren) : 0) + f(PACE.preRoll);
  const voiceDuration = f(voiceSeconds);
  const end = voice + voiceDuration + f(PACE.tail) + (chapter.outro ? f(PACE.outroHold) : 0);
  const duration = Math.max(end, f(PACE.minChapter));

  const text = narration(chapter);
  const clock = speechClock(text, voiceSeconds);
  const lineStarts: number[] = [];
  let offset = 0;
  for (const line of chapter.lines) {
    lineStarts.push(offset);
    offset += line.length + 1;
  }
  const at = (anchor: Anchor): number => {
    const [base, shift] = Array.isArray(anchor) ? anchor : [anchor, 0];
    let char: number;
    if (typeof base === 'number') {
      const line = Math.floor(base);
      const start = lineStarts[line];
      if (start === undefined) throw new Error(`Chapter ${index + 1}: no line ${line}`);
      char = start + (base - line) * chapter.lines[line].length;
    } else {
      char = text.indexOf(base);
      if (char < 0) throw new Error(`Chapter ${index + 1}: “${base}” is not in the narration`);
    }
    return voice + f(clock(Math.round(char)) + shift);
  };

  const starts = chapter.shots.map((shot, i) => (i === 0 ? content : at(shot.at)));
  const shots: ResolvedShot[] = chapter.shots.map((shot, i) => ({
    from: starts[i],
    to: i + 1 < starts.length ? starts[i + 1] : duration,
    screen: shot.screen,
    countdown: shot.countdown,
    steps: shot.steps.map((step) => (typeof step === 'string' ? {text: step, at: starts[i]} : {text: step.text, at: Math.max(starts[i], at(step.at))})),
    taps: (shot.taps ?? []).map((tap) => ({target: tap.target, at: at(tap.at), then: tap.then})),
    rings: (shot.rings ?? []).map((ring) => ({target: ring.target, at: at(ring.at)})),
    cams: (shot.cams ?? []).map((cam) => ({at: cam.at === undefined ? starts[i] : Math.max(starts[i], at(cam.at)), target: cam.target, scale: cam.scale ?? 1.5})),
    cuts: (shot.cuts ?? []).map((cut) => ({at: at(cut.at), screen: cut.screen})),
    shake: Boolean(shot.shake),
    clip: shot.clip,
  }));

  const cues: Cue[] = [];
  chapter.lines.forEach((line, l) => {
    let start = lineStarts[l];
    for (const part of captionParts(line)) {
      const partStart = line.indexOf(part, start - lineStarts[l]) + lineStarts[l];
      cues.push({from: voice + f(clock(partStart)), to: voice + f(clock(partStart + part.length)) + f(0.25), text: part});
      start = partStart + part.length;
    }
  });
  // A caption stays until the next one starts, but never overlaps it.
  cues.forEach((cue, i) => {
    const next = cues[i + 1];
    if (next) cue.to = Math.min(cue.to, next.from - 1);
  });

  return {
    index,
    title: chapter.title,
    dark: Boolean(chapter.dark),
    intro: Boolean(chapter.intro),
    outro: Boolean(chapter.outro),
    from,
    duration,
    card,
    content,
    voice,
    voiceDuration,
    siren,
    phoneIn: chapter.phoneIn === undefined ? content : at(chapter.phoneIn),
    shots,
    cues,
  };
};

export const buildTimeline = (voiceSeconds: number[]): Timeline => {
  let from = 0;
  const chapters = CHAPTERS.map((chapter, i) => {
    const timing = buildChapter(chapter, i, from, voiceSeconds[i] ?? plannedSeconds(chapter));
    from += timing.duration;
    return timing;
  });
  return {chapters, total: from};
};

/** The timeline from the planned lengths, before anything is measured. */
export const PLANNED = buildTimeline(CHAPTERS.map(plannedSeconds));

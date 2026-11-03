// Everything about the film's timing and sound that you might want to adjust:
// the script, how each line shows on screen, the pauses, the scene beats, the
// end card's words and the mix. Colours, fonts and easings live in theme.ts.

export const FPS = 30;

/** Hard ceiling for both compositions: 70 seconds. */
export const MAX_FRAMES = 70 * FPS;

export type LineId =
  | '01a'
  | '01b'
  | '02a'
  | '02b'
  | '02c'
  | '02d'
  | '03a'
  | '03b'
  | '03c'
  | '04a'
  | '04b'
  | '04c'
  | '04d'
  | '04e'
  | '05a'
  | '05b'
  | '06'
  | '07';

/** How a line shows on screen: a caption, a large headline, or nothing (its
 * words are already on screen, as "Meet MediWrist." over the logo). */
export type LineShow = 'caption' | 'headline' | 'none';

/**
 * The script (2026-11-03 revision), one recording per sentence at
 * public/voiceover/scene-<id>.mp3, so every sentence can be placed on its own
 * beat. Each one is shown whole, never built up word by word, so no part of
 * a sentence is ever on screen alone.
 *
 * Scene lengths follow the recordings' real durations (measured in
 * calculateMetadata); `planned` is only the fallback and the length of the
 * silent placeholders that stand in until real recordings replace them.
 */
export const LINES: Record<LineId, {text: string; planned: number; show: LineShow}> = {
  '01a': {text: 'Are they okay?', planned: 1.3, show: 'headline'},
  '01b': {text: 'You can’t be with them every minute.', planned: 2.4, show: 'caption'},
  '02a': {text: 'Meet MediWrist.', planned: 1.3, show: 'none'},
  '02b': {text: 'They wear the wristband.', planned: 1.5, show: 'caption'},
  '02c': {text: 'You keep the app.', planned: 1.3, show: 'caption'},
  '02d': {text: 'Their readings come straight to your phone.', planned: 2.4, show: 'caption'},
  '03a': {text: 'One look tells you.', planned: 1.4, show: 'caption'},
  '03b': {text: 'Heart rate and blood oxygen, both in their safe range.', planned: 3.0, show: 'caption'},
  '03c': {text: 'All clear.', planned: 1.0, show: 'caption'},
  '04a': {text: 'If the wristband senses a possible fall, your phone sounds an alarm.', planned: 3.6, show: 'caption'},
  '04b': {text: 'You have fifteen seconds to respond.', planned: 2.2, show: 'headline'},
  '04c': {text: 'If you can’t, MediWrist calls their phone for you.', planned: 2.6, show: 'caption'},
  '04d': {text: 'Even with the app closed.', planned: 1.5, show: 'headline'},
  '04e': {text: 'Once you know they’re fine, mark them as safe.', planned: 2.6, show: 'caption'},
  '05a': {text: 'See how their readings have been.', planned: 2.0, show: 'caption'},
  '05b': {text: 'Get an alert if one leaves its safe range.', planned: 2.5, show: 'caption'},
  '06': {text: 'Light or dark, in the colour you like.', planned: 2.6, show: 'caption'},
  '07': {text: 'Peace of mind, wherever you are.', planned: 2.3, show: 'headline'},
};

export const voiceoverFile = (id: LineId) => `voiceover/scene-${id}.mp3`;

/**
 * Set to true once real recordings replace the silent placeholders in
 * public/voiceover/. Until then nobody speaks, so the music holds steady
 * (MIX.musicNoVoice) instead of dipping under silence.
 */
export const VOICEOVER_RECORDED = false;

/** Seconds. A caption stays this long past its line, so the last words can be
 * read; the breath between two lines in the same shot. */
export const PAUSE = {hold: 0.4, between: 0.3} as const;

/** Seconds. Each scene is at least this long, longer if its lines need it. */
export const SCENE_MIN = {
  worry: 6.6,
  meet: 8,
  allClear: 7.6,
  fall: 20,
  support: 7.2,
  personalise: 5.6,
  /** The calm rooms, then the end card built and held at least END.hold. */
  end: 8.4,
} as const;

/** Seconds. The logo moment, now after the problem (in scene 2): the rooms
 * dim, the logo writes itself in over them (as the app's launch does), the
 * name rises under it, both hold, then lift away and the rooms come back. */
export const LOGO = {
  /** From scene 2's first frame to the logo starting to write. */
  lead: 0.25,
  /** The write-in, left to right (CareLaunchSequence's intro is 1.1 s). */
  write: 1.1,
  /** Logo and name held whole. */
  hold: 1.0,
  /** The lift away (CareLaunchSequence's exit is 0.65 s). */
  lift: 0.65,
} as const;

/** Seconds. The beats of the fall scene that aren't set by the voice. */
export const FALL = {
  /** The wrist shot, from the hard cut to the hard cut to the phone. */
  wrist: 2.2,
  /** The countdown, as the app runs it (kFallCountdown). */
  countdown: 15,
  /** The cutaway to the caregiver at her desk: her phone buzzes, she picks it
   * up. It covers the countdown's jump to its last seconds, so no number is
   * ever seen to skip. */
  cutaway: 2.2,
  /** The seconds left when we're back on her screen. */
  lastSeconds: 3,
  /** From the call going out to the parent's phone ringing, and from the
   * ringing to them lifting it to their ear. */
  ringAfter: 0.25,
  pickUpAfter: 0.9,
  /** Calm hold after "Mark as safe", while the ground brightens. */
  settle: 1.2,
} as const;

/** The looks the personalisation scene passes through, in order: every
 * colourway in light and then dark, Teal first and Rose last. */
export const LOOKS_SEQUENCE = [
  {id: 'teal', dark: false},
  {id: 'teal', dark: true},
  {id: 'graphite', dark: false},
  {id: 'graphite', dark: true},
  {id: 'indigo', dark: false},
  {id: 'indigo', dark: true},
  {id: 'rose', dark: false},
  {id: 'rose', dark: true},
] as const;

/** Seconds. The first look holds this long, then each next look follows
 * this far apart. */
export const LOOK_TIMING = {first: 0.7, each: 0.68} as const;

/** The end card's words. Leave email, website or qr empty to leave them out;
 * the QR code is drawn from `qr` (a link). */
export const END_CARD = {
  tagline: 'Peace of mind, wherever you are.',
  callToAction: 'Ask us for a demo.',
  email: '',
  website: '',
  qr: '',
  /** Off at the owner's request (2026-11-03); a line here shows small,
   * under the call to action. */
  smallPrint: '',
  /** Seconds the finished card holds, at least. */
  hold: 4.0,
} as const;

/** The patient shown in the app's screens and notifications (demo data). */
export const PATIENT = 'Mika';

/**
 * The mix. Volumes are 0..1. The finished film is mastered afterwards to
 * -14 LUFS (scripts/master-film.mjs), so these set the balance, not the
 * final loudness.
 */
export const MIX = {
  voice: 1.0,
  /** The score while nobody speaks (VOICEOVER_RECORDED is false). */
  scoreNoVoice: 1.0,
  /** The score between lines and under the narrator, once the voice is in. */
  scoreBed: 1.0,
  scoreUnderVoice: 0.6,
  /** How quickly the score dips and recovers around a line. */
  duck: 0.35,
  /** The phone's alert (the app's own siren), once, as the phone alarms;
   * the score's heartbeat carries the countdown after it. Measured before
   * mastering (mono, played in both channels): about -23.8 LUFS, level
   * with the strings' swell just before it and about 4 LU above the score
   * under it. */
  siren: 0.1,
  /** Seconds the alert sounds (about three of its hi-lo cycles), and its fade. */
  sirenLength: 2.4,
  sirenFadeOut: 0.3,
  /** The phone buzzing on the desk in the cutaway, in time with its shake:
   * about -26 LUFS while it buzzes, level with the heartbeat, under the
   * strings. */
  buzz: 0.17,
  keyPress: 0.9,
} as const;

/**
 * The film's own score (2026-11-03), written to this edit and rendered with
 * real instrument samples by scripts/make-score.mjs: three stems, each
 * placed on a cue, so the fall's hard cut cuts the music and "Mark as safe"
 * brings in the resolution. Written for the film and rendered with the
 * FluidR3 GM soundfont (MIT licence), so it needs no credit.
 */
export const SCORE = {
  /** 0 to the fall's hard cut; the fall to "Mark as safe"; then to the end. */
  stems: ['score/score-1.mp3', 'score/score-2.mp3', 'score/score-3.mp3'],
  /** Seconds. The film's length; the score's last chord rings out to here,
   * and the end card holds until it. */
  length: 69.833,
} as const;

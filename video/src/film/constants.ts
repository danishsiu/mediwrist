// Everything about the film's timing and sound that you might want to adjust:
// the script, the captions, the pauses, the scene beats, the end card's words
// and the mix. Colours, fonts and easings live in theme.ts.

export const FPS = 30;

/** Hard ceiling for both compositions: 70 seconds. */
export const MAX_FRAMES = 70 * FPS;

export type LineId = '01' | '02' | '03' | '04a' | '04b' | '04c' | '05' | '06' | '07';

/**
 * The approved voiceover (2026-10-07), one recording per line at
 * public/voiceover/scene-<id>.mp3. Scene 4 is three recordings, because the
 * siren sounds between its first and second line with no narration.
 *
 * Scene lengths follow the recordings' real durations (measured in
 * calculateMetadata); `planned` is only the fallback and the length of the
 * silent placeholders that stand in until real recordings replace them.
 * Captions are the same words, at most eight on screen at a time.
 */
export const LINES: Record<LineId, {text: string; planned: number; captions: string[]}> = {
  '01': {
    text: 'You can’t be with them every minute. But you still wonder: are they okay?',
    planned: 5.4,
    captions: ['You can’t be with them every minute.', 'But you still wonder: are they okay?'],
  },
  '02': {
    text: 'Meet MediWrist. They wear the wristband, you keep the app, and their readings come straight to your phone.',
    planned: 6.8,
    captions: ['Meet MediWrist.', 'They wear the wristband,', 'you keep the app,', 'and their readings come straight to your phone.'],
  },
  '03': {
    text: 'One look tells you. Heart rate and blood oxygen, both in their safe range. All clear.',
    planned: 6.4,
    captions: ['One look tells you.', 'Heart rate and blood oxygen,', 'both in their safe range.', 'All clear.'],
  },
  '04a': {
    text: 'If the wristband senses a possible fall, your phone sounds an alarm.',
    planned: 4.4,
    captions: ['If the wristband senses a possible fall,', 'your phone sounds an alarm.'],
  },
  '04b': {
    text: 'You have fifteen seconds to respond. If you can’t, MediWrist calls their phone for you, even with the app closed.',
    planned: 7.6,
    captions: ['You have fifteen seconds to respond.', 'If you can’t, MediWrist calls their phone', 'for you, even with the app closed.'],
  },
  '04c': {
    text: 'Once you know they’re fine, mark them as safe.',
    planned: 3.0,
    captions: ['Once you know they’re fine,', 'mark them as safe.'],
  },
  '05': {
    text: 'See how their readings have been. Get an alert if one leaves its safe range.',
    planned: 5.6,
    captions: ['See how their readings have been.', 'Get an alert', 'if one leaves its safe range.'],
  },
  '06': {
    text: 'Light or dark, in the colour you like.',
    planned: 2.8,
    captions: ['Light or dark, in the colour you like.'],
  },
  '07': {
    // The end card shows these words as they're spoken, so they aren't
    // captioned a second time.
    text: 'MediWrist. Peace of mind, wherever you are.',
    planned: 3.2,
    captions: [],
  },
};

export const voiceoverFile = (id: LineId) => `voiceover/scene-${id}.mp3`;

/**
 * Set to true once real recordings replace the silent placeholders in
 * public/voiceover/. Until then nobody speaks, so the music holds steady
 * (MIX.musicNoVoice) instead of dipping under silence.
 */
export const VOICEOVER_RECORDED = false;

/** The caption shown while the siren sounds (no narration over it), so the
 * film still says what's happening with the sound off. */
export const SIREN_CAPTION = '[Siren sounds]';

/** Seconds. A short breath before and after each line. */
export const PAUSE = {before: 0.5, after: 0.6} as const;

/** Seconds. Each scene is at least this long, longer if its lines need it. */
export const SCENE_MIN = {
  worry: 7.4,
  meet: 8,
  allClear: 8.8,
  fall: 20,
  support: 7.2,
  personalise: 5.6,
  end: 6.8,
} as const;

/** Seconds. The logo moment that opens the film: the logo writes itself in
 * (as the app's launch does), the name rises under it, both hold, then lift
 * away into scene 1. The end card writes the logo in the same way. */
export const LOGO = {
  /** From the film's first frame to the logo starting to write. */
  lead: 0.2,
  /** The write-in, left to right (CareLaunchSequence's intro is 1.1 s). */
  write: 1.1,
  /** Logo and name held whole. */
  hold: 0.7,
  /** The lift away (CareLaunchSequence's exit is 0.65 s). */
  lift: 0.65,
} as const;

/** Seconds. The beats of the fall scene that aren't set by the voice. */
export const FALL = {
  /** Calm before the band turns red, while the room closes in on the wrist. */
  lead: 1.0,
  /** From the first line's end to the phone waking with the alert. */
  wake: 0.1,
  /** The siren: 2 to 3 seconds of the app's own alarm, with no narration. */
  siren: 2.5,
  gap: 0.3,
  /** The countdown, as the app runs it (kFallCountdown). */
  countdown: 15,
  /** The countdown is shown in real seconds, then skips (with a visible
   * dissolve, so the film never pretends) to its last seconds. */
  lastSeconds: 3,
  /** From the call going out to the parent's phone ringing, and from the
   * ringing to them lifting it to their ear. */
  ringAfter: 0.8,
  pickUpAfter: 0.9,
  /** Calm hold after "Mark as safe". */
  settle: 0.8,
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

/** The end card's words. */
export const END_CARD = {
  tagline: 'Peace of mind, wherever you are.',
  callToAction: 'Ask us for a demo.',
  /** Leave empty for none; e.g. an email address or a link. */
  contact: '',
} as const;

/** The patient shown in the app's screens and notifications (demo data). */
export const PATIENT = 'Mika';

/**
 * The mix. Volumes are 0..1; times are seconds. If the music feels too loud,
 * lower musicBed and musicUnderVoice together (and musicNoVoice while there's
 * no recorded voice); if it's too quiet, raise them.
 */
export const MIX = {
  voice: 1.0,
  /** Music between lines. */
  musicBed: 0.55,
  /** Music while the narrator speaks: about 13 LU under a -16 LUFS voice
   * (measured from music.mp3; the track is quiet, so this is above the
   * usual 15 to 20 percent). */
  musicUnderVoice: 0.35,
  /** Music throughout while there is no recorded voice yet (VOICEOVER_RECORDED is false). */
  musicNoVoice: 0.5,
  /** Music while the siren sounds. */
  musicUnderSiren: 0.05,
  /** How quickly the music dips and recovers around a line. */
  duck: 0.35,
  musicFadeIn: 1.0,
  musicFadeOut: 2.0,
  /** The app's fall siren: about -16 LUFS, level with a -16 LUFS voice (it
   * plays at alarm volume on a phone, so keep it modest here). */
  siren: 0.25,
  sirenFadeOut: 0.4,
  keyPress: 0.9,
} as const;

/** The background track. CC BY 4.0 asks for this credit wherever the video is posted (e.g. the description). */
export const MUSIC = {
  src: 'music.mp3',
  /** Seconds into the track where the film's music starts: the piano's
   * first note then lands about half a second in, inside the fade-in. */
  startAt: 6.0,
  credit: "'A Kind Of Hope' by Scott Buckley - released under CC-BY 4.0. www.scottbuckley.com.au",
} as const;

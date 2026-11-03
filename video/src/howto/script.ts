// "How to use MediWrist": the narration (approved by the owner, 2026-11-03),
// chapter by chapter, and what the phone shows while each part is said.
//
// Kept free of imports and TypeScript-only syntax so a plain Node script can
// read it too (scripts/howto.mjs runs with --experimental-strip-types).
//
// Times are written against the words: an anchor is a line's index (1.5 is
// halfway through the second line) or a phrase from the chapter's own
// narration, optionally with an offset in seconds (['Save changes', 0.3]).
// Each anchor becomes a time from the chapter's recording (timeline.ts), so
// re-recording a chapter moves its taps and labels with the voice.
//
// Every label quotes the app's own wording for what's on screen; nothing is
// shown that the app doesn't show (Phase 1 notes, 2026-11-03).

export type Anchor = number | string | readonly [number | string, number];

/** A target on a screen (screens.gen.ts), or several to frame together. */
export type TargetRef = string | readonly string[];

export type Shot = {
  /** When the shot starts; the chapter's first shot starts with its content. */
  readonly at: Anchor;
  /** A screen in public/howto/screens/, or the countdown clip. */
  readonly screen: string;
  /** The countdown clip: seconds into it at the shot's start; held there if `hold`. */
  readonly countdown?: {readonly from: number; readonly hold?: boolean};
  /** Labels beside the phone (1 to 3), each appearing at its anchor. */
  readonly steps: readonly (string | {readonly text: string; readonly at: Anchor})[];
  /** A tap (a soft Teal circle); `then` is the screen the tap leads to. */
  readonly taps?: readonly {readonly target: string; readonly at: Anchor; readonly then?: string}[];
  /** A "look here" outline, for something explained but not pressed. */
  readonly rings?: readonly {readonly target: string; readonly at: Anchor}[];
  /** Where the camera looks: the shot starts on the first (unless it has an
   * `at`), and moves on to each next one at its anchor. Without any, the
   * whole phone. */
  readonly cams?: readonly {readonly at?: Anchor; readonly target: TargetRef | null; readonly scale?: number}[];
  /** A change of screen without a tap (the app's own update). */
  readonly cuts?: readonly {readonly at: Anchor; readonly screen: string}[];
  /** The phone shakes (the alarm). */
  readonly shake?: boolean;
  /** The owner's recording that stands in for this shot when present
   * (public/howto/clip-<id>.mp4). */
  readonly clip?: string;
};

export type Chapter = {
  readonly title: string;
  /** The narration, one sentence a line, exactly as recorded and captioned. */
  readonly lines: readonly string[];
  readonly shots: readonly Shot[];
  /** Dark ground (the "Making it yours" chapter only). */
  readonly dark?: boolean;
  /** The opening: the logo and the video's name instead of a title card. */
  readonly intro?: boolean;
  /** The ending: the logo and "Thanks for watching", held at the end. */
  readonly outro?: boolean;
  /** The fall chapter: the siren sounds before the narration starts. */
  readonly siren?: boolean;
  /** When the phone first rises in (default: with the content). */
  readonly phoneIn?: Anchor;
};

export const PATIENT = 'Siti Aminah binti Abdullah';

export const CHAPTERS: readonly Chapter[] = [
  {
    title: 'What MediWrist Is',
    intro: true,
    phoneIn: 'you keep the app',
    lines: [
      'MediWrist lets you look after someone from wherever you are: they wear the wristband, you keep the app.',
      'Please note, the wristband is still being built, so every reading in this video is demo data.',
    ],
    shots: [
      {
        at: 0,
        screen: 'vitals-clear',
        steps: [
          {text: 'They wear the wristband', at: 'they wear'},
          {text: 'You keep the app', at: 'you keep the app'},
        ],
      },
      {
        at: 1,
        screen: 'vitals-clear',
        cams: [{target: 'status', scale: 1.35}],
        steps: [
          {text: 'The wristband is still in development', at: 'still being built'},
          {text: 'All readings are demo data', at: 'demo data'},
        ],
      },
    ],
  },
  {
    title: 'Getting Started',
    lines: [
      'Tap New here? Create an account.',
      'Enter your email and a password with at least 8 characters, a letter and a number, then tap Create account.',
      'Tap the link in the email we send you, then tap I’ve verified, continue, and sign in.',
      'You can also sign in with Google.',
      'When the app first opens, allow notifications, so fall alerts reach you, and allow phone calls, so MediWrist can call for you.',
    ],
    shots: [
      {
        at: 0,
        screen: 'signin',
        clip: '02',
        cams: [{target: ['google', 'create'], scale: 1.5}],
        steps: ['Tap New here? Create an account'],
        taps: [{target: 'create', at: 'Create an account', then: 'signup'}],
      },
      {
        at: 1,
        screen: 'signup',
        clip: '02',
        cams: [{target: ['email', 'password'], scale: 1.6}, {at: ['then tap Create account', -0.2], target: ['rule', 'createAccount'], scale: 1.7}],
        steps: [
          {text: 'Enter your email address', at: 'Enter your email'},
          {text: 'Password: at least 8 characters, with a letter and a number', at: 'a password'},
          {text: 'Tap Create account', at: 'then tap Create account'},
        ],
        taps: [{target: 'createAccount', at: ['Create account.', 0.1], then: 'verify'}],
      },
      {
        at: 2,
        screen: 'verify',
        clip: '03',
        cams: [{target: ['email', 'continue'], scale: 1.5}],
        steps: [
          {text: 'Tap the link in the email', at: 'Tap the link'},
          {text: 'Tap I’ve verified, continue', at: 'then tap I’ve'},
        ],
        taps: [{target: 'continue', at: 'verified, continue'}],
      },
      {
        at: 'and sign in',
        screen: 'signin-filled',
        clip: '04',
        cams: [{target: ['signIn', 'google'], scale: 1.45}],
        steps: [
          {text: 'Sign in with your email and password', at: 'and sign in'},
          {text: 'Or: Sign in with Google', at: 'also sign in with Google'},
        ],
        taps: [{target: 'signIn', at: ['and sign in', 0.35]}],
        rings: [{target: 'google', at: 'also sign in with Google'}],
      },
      {
        at: 4,
        screen: 'holding',
        clip: '05',
        cuts: [{at: ['the app first opens', 0.6], screen: 'vitals-clear'}],
        steps: [
          {text: 'The first time the app opens:', at: 'the app first opens'},
          {text: 'Allow notifications', at: 'allow notifications'},
          {text: 'Allow phone calls', at: 'allow phone calls'},
        ],
      },
    ],
  },
  {
    title: 'Setting Up Your Patient',
    lines: [
      'In Profile, tap the pencil and enter your patient’s name, age and phone number.',
      'MediWrist calls this Patient Phone after a fall, so check it.',
      'Add an emergency contact, tap Save changes, and use the camera button to add a photo.',
    ],
    shots: [
      {
        at: 0,
        screen: 'vitals-clear',
        clip: '06',
        cams: [{at: ['In Profile', 0.5], target: 'identity', scale: 1.5}, {at: 'and enter', target: ['name', 'patientPhone'], scale: 1.45}],
        steps: [
          {text: 'Open Profile', at: 0},
          {text: 'Tap the pencil', at: 'tap the pencil'},
          {text: 'Enter their name, age and phone number', at: 'and enter'},
        ],
        taps: [
          {target: 'navProfile', at: ['In Profile', -0.05], then: 'profile'},
          {target: 'pencil', at: 'the pencil', then: 'profile-editing'},
        ],
      },
      {
        at: 1,
        screen: 'profile-editing',
        clip: '06',
        cams: [{target: 'patientPhone', scale: 1.8}],
        steps: ['Patient Phone: called automatically after a fall', {text: 'Check the number', at: 'so check it'}],
        rings: [{target: 'patientPhone', at: 'Patient Phone'}],
      },
      {
        at: 2,
        screen: 'profile-editing',
        clip: '06',
        cams: [
          {target: ['contactName', 'contactPhone'], scale: 1.6},
          {at: ['tap Save changes', -0.3], target: 'save', scale: 1.6},
          {at: ['and use the camera', -0.1], target: 'identity', scale: 1.6},
        ],
        steps: [
          {text: 'Add an emergency contact', at: 'Add an emergency'},
          {text: 'Tap Save changes', at: 'tap Save changes'},
          {text: 'Camera button: add a photo', at: 'camera button'},
        ],
        taps: [
          {target: 'save', at: 'Save changes', then: 'profile'},
          {target: 'camera', at: 'camera button'},
        ],
      },
    ],
  },
  {
    title: 'Reading the Vitals Tab',
    lines: [
      'Vitals shows how they are right now.',
      'All Clear, with a green ring, means both readings are in range and no fall was detected.',
      'If a reading leaves its safe range, it turns amber.',
      'At the bottom, check the wristband is connected, and when it last sent a reading.',
    ],
    shots: [
      {
        at: 0,
        screen: 'profile',
        clip: '08',
        steps: ['Vitals: how they are right now'],
        taps: [{target: 'navVitals', at: ['Vitals shows', 0.1], then: 'vitals-clear'}],
      },
      {
        at: 1,
        screen: 'vitals-clear',
        clip: '08',
        cams: [{target: 'status', scale: 1.45}, {at: 'both readings', target: ['heart', 'oxygen', 'motion'], scale: 1.4}],
        steps: [
          {text: 'All Clear', at: 'All Clear'},
          {text: 'Readings in range, no fall detected', at: 'both readings'},
        ],
      },
      {
        at: 2,
        screen: 'vitals-check',
        clip: '09',
        cams: [{target: ['headline', 'heart'], scale: 1.25}],
        steps: ['Out of its safe range: amber', {text: 'Heart Rate High', at: 'it turns amber'}],
      },
      {
        at: 3,
        screen: 'vitals-clear',
        clip: '08',
        cams: [{target: ['link', 'updated'], scale: 1.9}],
        steps: [
          {text: 'Connected to Device', at: 'is connected'},
          {text: 'Updated 9:36 AM: the last reading', at: 'when it last'},
        ],
      },
    ],
  },
  {
    title: 'When a Fall Is Detected',
    siren: true,
    lines: [
      'If the wristband senses a possible fall, your phone sounds an alarm, even with the app closed.',
      'You have 15 seconds: tap Call now to call your patient, or Mark as safe if it’s a false alarm.',
      'If nobody responds, MediWrist calls their phone for you.',
      'With the app closed, the notification has the same two buttons.',
      'Once you know they’re fine, tap Mark as safe.',
    ],
    shots: [
      {
        at: 0,
        screen: 'countdown',
        countdown: {from: 0, hold: true},
        clip: '10',
        shake: true,
        steps: [
          {text: 'A possible fall: your phone sounds an alarm', at: 0},
          {text: 'Even with the app closed', at: 'even with the app closed'},
        ],
      },
      {
        at: 1,
        screen: 'countdown',
        countdown: {from: 0},
        clip: '10',
        cams: [{target: 'dialog', scale: 1.3}],
        steps: [
          {text: '15 seconds to respond', at: 0},
          {text: 'Call now: call your patient', at: 'tap Call now'},
          {text: 'Mark as safe: a false alarm', at: 'or Mark as safe'},
        ],
        rings: [
          {target: 'callNow', at: 'tap Call now'},
          {target: 'markSafe', at: 'or Mark as safe'},
        ],
      },
      {
        at: 2,
        screen: 'countdown',
        countdown: {from: 12},
        clip: '10',
        cams: [{target: 'dialog', scale: 1.3}],
        steps: ['No response? MediWrist calls their phone'],
      },
      {
        at: 3,
        screen: 'vitals-fall',
        clip: '11',
        cams: [{target: 'status', scale: 1.25}],
        steps: ['With the app closed, the notification:', `“Fall Detected: ${PATIENT}”`, 'Call patient · Mark as safe'],
      },
      {
        at: 4,
        screen: 'vitals-fall',
        clip: '10',
        cams: [{target: ['callPatient', 'markSafe'], scale: 1.3}],
        steps: ['They’re fine? Tap Mark as safe'],
        taps: [{target: 'markSafe', at: 'tap Mark as safe', then: 'vitals-clear'}],
      },
    ],
  },
  {
    title: 'Alerts',
    lines: [
      'Readings out of range send you a notification and wait in Alerts, under Needs Attention.',
      'Tap Acknowledge when you’ve seen one, or Acknowledge all.',
      'Then Clear removes acknowledged alerts for good.',
    ],
    shots: [
      {
        at: 0,
        screen: 'vitals-check',
        clip: '12',
        cams: [{at: 'Needs Attention', target: ['needsAttention', 'first'], scale: 1.35}],
        steps: [
          {text: `A notification: “Heart Rate High: ${PATIENT}”`, at: 0},
          {text: 'Alerts: Needs Attention', at: 'wait in Alerts'},
        ],
        taps: [{target: 'navAlerts', at: 'in Alerts', then: 'alerts-list'}],
      },
      {
        at: 1,
        screen: 'alerts-list',
        clip: '13',
        cams: [{target: ['acknowledgeAll', 'acknowledge'], scale: 1.35}],
        steps: [
          {text: 'Tap Acknowledge', at: 'Tap Acknowledge'},
          {text: 'Or tap Acknowledge all', at: 'or Acknowledge all'},
        ],
        rings: [{target: 'acknowledge', at: 'Tap Acknowledge'}],
        taps: [{target: 'acknowledgeAll', at: ['or Acknowledge all', 0.5], then: 'alerts-handled'}],
      },
      {
        at: 2,
        screen: 'alerts-handled',
        clip: '13',
        cams: [{target: ['acknowledged', 'clear'], scale: 1.6}, {at: ['Clear removes', 0.5], target: null}],
        steps: [
          {text: 'Tap Clear', at: 'Clear removes'},
          {text: 'Then Clear to confirm', at: ['Clear removes', 0.6]},
        ],
        taps: [
          {target: 'clear', at: 'Clear removes', then: 'alerts-clear'},
          {target: 'clear', at: 'for good', then: 'alerts-empty'},
        ],
      },
    ],
  },
  {
    title: 'Trends',
    lines: [
      'Trends shows how their readings have been.',
      'Choose Heart Rate or Blood Oxygen, and Latest, 24 Hours or 7 Days.',
      'The shaded band is the safe range.',
      'Above the chart are the latest, lowest and highest.',
    ],
    shots: [
      {
        at: 0,
        screen: 'alerts-empty',
        clip: '14',
        steps: ['Trends: how their readings have been'],
        taps: [{target: 'navTrends', at: ['Trends shows', 0.1], then: 'trends-heart'}],
      },
      {
        at: 1,
        screen: 'trends-heart',
        clip: '14',
        cams: [{target: ['heartRate', 'week'], scale: 1.5}],
        steps: [
          {text: 'Heart Rate or Blood Oxygen', at: 'Choose Heart'},
          {text: 'Latest, 24 Hours or 7 Days', at: 'and Latest'},
        ],
        taps: [
          {target: 'bloodOxygen', at: 'Blood Oxygen', then: 'trends-oxygen'},
          {target: 'day', at: '24 Hours', then: 'trends-oxygen-day'},
          {target: 'week', at: '7 Days', then: 'trends-oxygen-week'},
        ],
      },
      {
        at: 2,
        screen: 'trends-oxygen-week',
        clip: '14',
        cams: [{target: 'window', scale: 1.15}],
        steps: ['The shaded band: the safe range'],
      },
      {
        at: 3,
        screen: 'trends-oxygen-week',
        clip: '14',
        cams: [{target: 'stats', scale: 1.9}],
        steps: ['Latest, Lowest and Highest'],
      },
    ],
  },
  {
    title: 'Device',
    lines: ['Device shows the wristband’s battery, its signal, and when it last reported.', 'Tap Refresh to ask for a new report.'],
    shots: [
      {
        at: 0,
        screen: 'trends-oxygen-week',
        clip: '15',
        cams: [
          {at: 'battery', target: 'battery', scale: 1.5},
          {at: 'its signal', target: 'signal', scale: 1.5},
          {at: 'when it last', target: 'updated', scale: 1.9},
        ],
        steps: [
          {text: 'Battery', at: 'battery'},
          {text: 'Signal', at: 'its signal'},
          {text: 'Updated: the last report', at: 'when it last'},
        ],
        taps: [{target: 'navDevice', at: ['Device shows', 0.05], then: 'device'}],
      },
      {
        at: 1,
        screen: 'device',
        clip: '15',
        cams: [{target: ['updated', 'refresh'], scale: 1.9}],
        steps: ['Tap Refresh'],
        taps: [{target: 'refresh', at: 'Tap Refresh', then: 'device-refreshing'}],
        cuts: [{at: ['a new report', 0.2], screen: 'device-refreshed'}],
      },
    ],
  },
  {
    title: 'Making It Yours',
    dark: true,
    lines: [
      'In Profile, choose Light, Dark, or System to match your phone, and pick a colour: Teal, Graphite, Indigo or Rose.',
      'MediWrist follows your phone’s text size, too.',
      'Under Account, you can change your password, log out or delete your account.',
      'Logging out stops fall alerts on this phone.',
    ],
    shots: [
      {
        at: 0,
        screen: 'device-refreshed',
        clip: '16',
        cams: [{at: ['In Profile', 0.5], target: 'appearance', scale: 1.15}],
        steps: [
          {text: 'Light, Dark or System', at: 'choose Light'},
          {text: 'Pick a colour', at: 'pick a colour'},
        ],
        taps: [
          {target: 'navProfile', at: ['In Profile', -0.05], then: 'profile'},
          {target: 'darkMode', at: 'Dark,', then: 'profile-teal-dark'},
          {target: 'graphite', at: 'Graphite', then: 'profile-graphite-dark'},
          {target: 'indigo', at: 'Indigo', then: 'profile-indigo-dark'},
          {target: 'rose', at: 'Rose', then: 'profile-rose-dark'},
        ],
        rings: [{target: 'teal', at: 'Teal,'}],
      },
      {
        at: 1,
        screen: 'vitals-clear-x1.3',
        clip: '17',
        steps: ['Follows your phone’s text size'],
      },
      {
        at: 2,
        screen: 'profile',
        clip: '18',
        cams: [{target: ['account', 'deleteAccount'], scale: 1.4}],
        steps: [
          {text: 'Change Password', at: 'change your password'},
          {text: 'Log Out', at: 'log out'},
          {text: 'Delete Account', at: 'delete your account'},
        ],
        rings: [
          {target: 'changePassword', at: 'change your password'},
          {target: 'logOut', at: 'log out'},
          {target: 'deleteAccount', at: 'delete your account'},
        ],
      },
      {
        at: 3,
        screen: 'profile-logout',
        clip: '18',
        cams: [{target: 'dialog', scale: 1.3}],
        steps: ['Logging out stops fall alerts on this phone'],
      },
    ],
  },
  {
    title: 'Good to Know',
    lines: [
      'Good to know: stay signed in, and never tap Force stop on MediWrist in your phone’s settings, or alerts can’t reach you.',
      'MediWrist is for Android phones.',
      'And the automatic call goes to the Patient Phone, not the emergency contact.',
    ],
    shots: [
      {
        at: 0,
        screen: 'vitals-clear',
        clip: '19',
        steps: [
          {text: 'Stay signed in', at: 'stay signed in'},
          {text: 'Never tap Force stop on MediWrist', at: 'never tap'},
        ],
      },
      {at: 1, screen: 'vitals-clear', steps: ['For Android phones']},
      {
        at: 2,
        screen: 'profile',
        cams: [{target: ['identity'], scale: 1.5}, {at: 'not the emergency', target: 'emergency', scale: 1.6}],
        steps: [
          {text: 'The automatic call goes to the Patient Phone', at: 0},
          {text: 'Not the emergency contact', at: 'not the emergency'},
        ],
        rings: [
          {target: 'phoneChip', at: 'the Patient Phone'},
          {target: 'emergency', at: 'not the emergency'},
        ],
      },
    ],
  },
  {
    title: 'Thanks for Watching',
    outro: true,
    lines: [
      'That’s MediWrist.',
      'Remember, the wristband is still in development, and every reading you saw was demo data.',
      'Thanks for watching.',
    ],
    shots: [
      {
        at: 0,
        screen: 'vitals-clear',
        steps: [
          {text: 'The wristband is still in development', at: 'still in development'},
          {text: 'All readings are demo data', at: 'demo data'},
        ],
      },
    ],
  },
];

/** The narration of a chapter, as one text. */
export const narration = (chapter: Chapter) => chapter.lines.join(' ');

export const voiceFile = (index: number) => `howto/voice/chapter-${String(index + 1).padStart(2, '0')}.mp3`;

/** Seconds of speech a placeholder stands in for: 150 words a minute, the
 * calm pace the outline was timed at. */
export const plannedSeconds = (chapter: Chapter) => Math.round((narration(chapter).split(/\s+/).length / 2.5 + 0.4) * 10) / 10;

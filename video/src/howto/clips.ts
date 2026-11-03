// The owner's screen recordings (public/howto/clip-01.mp4 and so on, from the
// shot list of 2026-11-03). A recording that is present stands in for the
// rendered screens of the shots that name it (script.ts, `clip`); a missing
// one is simply skipped.
//
// Privacy: anything real in a recording (an email address, a phone number, a
// photo) is blurred with a box here, given as fractions of the phone screen
// [left, top, width, height]. Check each recording when it arrives and add
// its boxes before rendering.

export const clipFile = (id: string) => `howto/clip-${id}.mp4`;

export const CLIP_BLUR: Record<string, readonly (readonly [number, number, number, number])[]> = {};

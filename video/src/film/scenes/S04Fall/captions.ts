import {type Chunk} from '../../timeline';

/** One caption at a time. The timeline lets a line's last chunk run on a
 * moment past the voice, which overlaps the siren's "[Siren sounds]" by a
 * few frames, and two captions in the same place read as a jumble. Here a
 * chunk that would still be up when the next arrives ends as it arrives
 * (Captions fades it over its last frames, so it still leaves cleanly).
 * The words and every start are unchanged. */
export const oneAtATime = (chunks: Chunk[]): Chunk[] => {
  const sorted = [...chunks].sort((a, b) => a.from - b.from);
  return sorted.map((chunk, i) => {
    const next = sorted[i + 1];
    return next && next.from < chunk.to ? {...chunk, to: Math.max(chunk.from + 1, next.from)} : chunk;
  });
};

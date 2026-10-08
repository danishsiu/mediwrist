import React, {createContext, useContext} from 'react';
import {useCurrentFrame} from 'remotion';

// Each scene's frames start at 0, but the rooms' idle motion (breathing,
// steam, the clock hands, typing, a ringing phone) belongs to the film: it
// must carry on unbroken across a cut. Film.tsx tells each scene where it
// starts; the rooms read the film's own frame from here.

const SceneStart = createContext(0);

export const FilmTime: React.FC<{start: number; children: React.ReactNode}> = ({start, children}) => (
  <SceneStart.Provider value={start}>{children}</SceneStart.Provider>
);

/** The frame on the film's clock (the scene's frame when a scene is rendered
 * on its own). */
export const useFilmFrame = () => useCurrentFrame() + useContext(SceneStart);

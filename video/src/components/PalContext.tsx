import React, {createContext, useContext} from 'react';
import {P, Pal} from '../theme';

// Which colourway and brightness the app replicas below are drawn in.
const PalCtx = createContext<Pal>(P);
export const usePal = () => useContext(PalCtx);
export const PaletteScope: React.FC<{p: Pal; children: React.ReactNode}> = ({p, children}) => <PalCtx.Provider value={p}>{children}</PalCtx.Provider>;

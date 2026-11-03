// The earlier film's two rooms (video/src/film/illustration), drawn by their
// own React code into SVG markup, for the Hyperframes composition to place
// frame by frame: window.MWRooms.living(frame, props) / .work(frame, props).
import React from 'react';
import {renderToStaticMarkup} from 'react-dom/server.browser';
import {bandAt, LivingRoom, ROOM_H, ROOM_PHONE, ROOM_W} from '../../../video/src/film/illustration/LivingRoom';
import {WORK_PHONE, Workplace} from '../../../video/src/film/illustration/Workplace';
import {__setFrame} from './remotion-shim';

const fill = (svg: string) => svg.replace(`<svg width="${ROOM_W}" height="${ROOM_H}"`, '<svg width="100%" height="100%" preserveAspectRatio="xMidYMid slice"');

(window as unknown as {MWRooms: unknown}).MWRooms = {
  W: ROOM_W,
  H: ROOM_H,
  band: bandAt(0),
  parentPhone: ROOM_PHONE,
  workPhone: WORK_PHONE,
  living(frame: number, props: Record<string, unknown> = {}) {
    __setFrame(frame);
    return fill(renderToStaticMarkup(<LivingRoom {...props} />));
  },
  work(frame: number, props: Record<string, unknown> = {}) {
    __setFrame(frame);
    return fill(renderToStaticMarkup(<Workplace {...props} />));
  },
};

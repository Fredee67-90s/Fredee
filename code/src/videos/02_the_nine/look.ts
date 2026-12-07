// STORY light: the grocery is a daylight interior ('indoor'), the street block is 'day'.
// The cut to the street at 'catalog' and back to the grocery at 'last' are the only two time-of-day changes.
import type {Tod} from '../../engine/look/look';
import {SHOT_REAL as R} from './timeline';
export const TOD: [number, Tod][] = [[0, 'indoor'], [R.catalog, 'day'], [R.last, 'indoor']];
/** no practical-lamp interior: the grocery is lit by its own daylight rig */
export const INTERIOR = {shots: [] as string[], centre: [0, 0] as [number, number], pool: [0, 0, 0] as [number, number, number],
  lamp: [0, 2.3, 0] as [number, number, number], lampPt: [0, 2.25, 0] as [number, number, number], cool: [0, 2.2, 0] as [number, number, number], warm: [0, 2.7, 0] as [number, number, number]};
/** night mood 0..1 (0 = none): this story is all daylight */
export const MOOD = (_f: number) => 0;

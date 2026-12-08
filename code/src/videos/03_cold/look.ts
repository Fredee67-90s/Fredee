// STORY light: one room, one light state. This film never leaves the kitchen, so there is no
// time-of-day change at all - the cuts are on the turn of the explanation, not on a location.
import type {Tod} from '../../engine/look/look';
export const TOD: [number, Tod][] = [[0, 'indoor']];
/** the kitchen is lit by its own daylight rig plus the pendant over the table */
export const INTERIOR = {shots: [] as string[], centre: [0, 0] as [number, number], pool: [0, 0, 0] as [number, number, number],
  lamp: [0.9, 2.1, 0.9] as [number, number, number], lampPt: [0.9, 2.05, 0.9] as [number, number, number],
  cool: [0, 2.2, 0] as [number, number, number], warm: [0, 2.7, 0] as [number, number, number]};
/** night mood 0..1 (0 = none): this story is all daylight */
export const MOOD = (_f: number) => 0;

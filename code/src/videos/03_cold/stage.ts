// STORY staging for "There Is No Such Thing As Cold": one room, one fridge, two people.
// The whole film happens in a 1930s kitchen, so there are no location cuts - the cuts are on the turn
// of the explanation instead. Positions are checked by check_logic against solids.ts: keep people on the
// open floor (x -2.2..2.2, z -1.6..2.0), out of the fridge (x -1.3..-0.6, z -2.4..-1.8), the stove and
// the counter run down the left wall.
import {TOTAL, shotAt, W, type V3} from '../../engine/core/clock';
import {PersonP, seq} from '../../engine/chars/rig';
import type {CarP, MeterP, Things} from '../../engine/kits/downtown/street';
import type {CartP} from '../../engine/kits/grocery/store';
export {TOTAL, shotAt};

// ---- the props the camera frames (kept in step with set.tsx / takes.ts) ----
export const FRIDGE: V3 = [-0.95, 0.62, -2.08];    // cabinet centre; door faces +z
export const DRUM: V3 = [-0.95, 1.26, -2.08];      // the condenser drum ON TOP - the bit that dumps the heat
export const BADGE: V3 = [-0.95, 0.89, -1.78];     // the badge on the door; only framed while the door is shut
export const MILK: V3 = [-1.08, 0.90, -2.12];     // the bottle on the top shelf - what the heat is taken out of
export const INSIDE: V3 = [-0.95, 0.74, -1.95];    // the shelves behind the open door
export const CHART: V3 = [1.02, 1.18, -2.38];      // the wall chart, back wall, right of the fridge
export const DIAL: V3 = [-0.65, 1.28, -1.95];      // the gauge standing on the cabinet LID, not on the door:
// the door swings open from 'job' onward, so anything mounted on it leaves the shot it is meant to be in
export const KETTLE: V3 = [2.02, 1.08, -2.21];     // on the stove - the room's other heat source

/** door: 0 shut .. 1 wide open (an angle, not a switch - it has to swing). heat: 0..1 waves off the drum. */
// The engine's checkers and renderer read the full staging shape, so the street/grocery collections are
// carried as empty: this film has no cars, carts, meters or street things - it never leaves the kitchen.
export type Stage = {people: PersonP[]; carts: CartP[]; extra: string[]; cars: CarP[]; meters: MeterP[]; things: Things;
  chart: number; door: number; heat: number};

/** the chart leg the narration is on: 0 boils inside, 1 squeezed by the pump, 2 dumped outside, 3 pressure drops */
function chartAt(s: {name: string; lf: number}): number {
  switch (s.name) {
    case 'liquid': return 0;
    case 'boil': return 0;
    case 'pump': return s.lf < W('pump', 'drum') ? 1 : 2;
    case 'dump': return 2;
    case 'loop': return (Math.floor(s.lf / 14) % 4);   // the whole circuit, one leg at a time, going round
    case 'twist': return 2;
    default: return -1;
  }
}

export function stage(f: number): Stage {
  const s = shotAt(f), lf = s.lf, P: PersonP[] = [];
  let door = 0, heat = 0;

  switch (s.name) {
    case 'hook': // "Your fridge does not make cold. There is no such thing as cold."
      P.push({who: 'woman', p: [0.55, 0, -1.75], ...seq(lf, [[0, 'idle', 'neutral'], [W('hook', 'cold'), 'think', 'surprised']]), gaze: BADGE});
      break;

    case 'heat': // "There is only heat, and places it has not reached."
      heat = 1;
      P.push({who: 'woman', p: [1.0, 0, 0.05], ...seq(lf, [[0, 'present', 'neutral'], [W('heat', 'Cold'), 'point', 'smirk']]), gaze: KETTLE});
      break;

    case 'job': // "So the fridge has one job. Find the heat inside the box, pick it up, and carry it out."
      door = Math.min(1, Math.max(0, (lf - W('job', 'Find')) / 14));   // she pulls it open ON "Find"
      P.push({who: 'woman', p: [-0.1, 0, -1.05], ...seq(lf, [[0, 'pull', 'neutral'], [W('job', 'heat'), 'point', 'happy']]), gaze: INSIDE});
      break;

    case 'liquid': // "It uses a liquid that boils at minus twelve... that is tropical."
      door = 1;
      P.push({who: 'woman', p: [0.15, 0, -0.9], ...seq(lf, [[0, 'think', 'neutral'], [W('liquid', 'tropical'), 'present', 'surprised']]), gaze: DIAL});
      break;

    case 'boil': // "And boiling takes heat. It pulls it out of the air, out of the milk..."
      door = 1;
      P.push({who: 'woman', p: [-1.45, 0, -0.95], act: 'idle', expr: 'neutral', gaze: INSIDE});
      break;

    case 'pump': // "A pump squeezes it until it is hotter than your kitchen"
      heat = lf > W('pump', 'drum') ? 1 : 0;
      P.push({who: 'woman', p: [0.85, 0, -1.7], ...seq(lf, [[0, 'idle', 'neutral'], [W('pump', 'squeezes'), 'lookSide', 'surprised']]), gaze: DRUM});
      break;

    case 'dump': // "Out there it lets the heat go."
      heat = 1;
      // nobody in shot: the camera is close on the drum and then on the chart, and the only place a
      // person can stand is where the lens has to be. These four seconds belong to the machine.
      break;

    case 'loop': // "All day. Heat picked up inside. Heat put down outside."
      heat = 1;
      // same: the chart fills the frame while it cycles leg by leg, so there is nowhere to put her
      break;

    case 'twist': // "a fridge is a heat machine. It warms your kitchen. Always."
      heat = 1;
      P.push({who: 'woman', p: [0.3, 0, -0.55], ...seq(lf, [[0, 'shrug', 'worried'], [W('twist', 'Always'), 'cross', 'smirk']]), gaze: 'cam'});
      break;

    case 'end': // "Leave the door open to cool the room down, and the room gets warmer."
      door = 1; heat = 1;
      // the kid does the thing everyone has done: props it open and sits in front of it, and cooks
      P.push({who: 'kid', p: [-0.55, 0, -1.15], ...seq(lf, [[0, 'idle', 'happy'], [W('end', 'warmer'), 'tired', 'tired']]), sweat: lf > W('end', 'warmer'), gaze: INSIDE});
      P.push({who: 'woman', p: [1.5, 0, -1.25], act: 'cross', expr: 'smirk', gaze: [-0.55, 1.0, -1.15]});
      break;
  }
  return {people: P, carts: [], extra: [], cars: [], meters: [], things: {}, chart: chartAt(s), door, heat};
}

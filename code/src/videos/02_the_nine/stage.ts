// STORY staging for "The Nine": who / what is where, per frame.
// Interior beats (hook..three, last) live in the grocery; street beats (catalog..karma) on the downtown block.
// Positions are checked by check_logic against solids.ts - keep people in the aisle (x -1.1..1.1),
// out of the counter (x -3.3..-1.5, z 1.15..2.1) and, on the street, at z > 4.45 (shop facades).
import {TOTAL, shotAt, W, type V3} from '../../engine/core/clock';
import {autoGaze} from '../../engine/core/staging';
import {PersonP, seq} from '../../engine/chars/rig';
import type {CarP, MeterP, Things} from '../../engine/kits/downtown/street';
import type {CartP} from '../../engine/kits/grocery/store';
export {TOTAL, shotAt};

// ---- the two hero price cards and the props the camera frames (kept in step with set.tsx / takes.ts) ----
export const TAG: V3 = [-0.95, 1.08, -4.2];       // shelf card on a wire arm, in the aisle, facing +x (eye level: heads are at y 1.05-1.10)
export const CARD: V3 = [-2.4, 1.7, 1.6];         // card hanging over the till, facing +z
export const NEWS: V3 = [2.7, 0.775, -0.2];        // 1880s newspaper spread on a barrel in the side aisle
export const RACK: V3 = [6.9, 0.95, 4.78];        // sidewalk dress rack, three tags
// z 4.95: the tags hang on the STREET side of the dresses (rail 4.78, dresses 4.84) - behind them the
// camera frames the back of a frock
export const T34: V3 = [6.1, 1.0, 4.95];
export const T39: V3 = [6.9, 1.0, 4.95];
export const T44: V3 = [7.7, 1.0, 4.95];
export const SIGN1: V3 = [10.6, 1.18, 5.2];       // shelf-tag board
export const SIGN2: V3 = [12.6, 1.25, 5.0];       // diner menu
export const SIGN3: V3 = [14.6, 1.3, 4.95];       // gas sign
export const WIN: V3 = [18.6, 1.15, 5.0];         // the chain's round-number board

export type Stage = {people: PersonP[]; carts: CartP[]; extra: string[]; cars: CarP[]; meters: MeterP[]; things: Things; clock: number; nStoryCars: number};

export function stage(f: number): Stage {
  const s = shotAt(f), lf = s.lf, P: PersonP[] = [], K: CarP[] = [], Mt: MeterP[] = [];
  const Th: Things = {};
  // parked cars: the same three all through the video (continuity across every cut)
  // (x 11.25 / 22.5 only: the spaces in between are where the street cameras stand)
  K.push({p: [-11.25, 0, 9.45], ry: Math.PI, col: '#2f4f6a'}, {p: [22.5, 0, 9.45], ry: Math.PI, col: '#a8443a'});

  switch (s.name) {
    // ---------------- grocery interior ----------------
    case 'hook': // "One penny can make you feel like you saved a dollar, and every store knows it."
      P.push({who: 'shopper', p: [0.85, 0, -5.0], ...seq(lf, [[0, 'idle', 'neutral'], [W('hook', 'penny'), 'point', 'surprised'], [W('hook', 'knows'), 'idle', 'happy']]), gaze: TAG});
      P.push({who: 'goldman', p: [-2.95, 0, 0.75], act: 'idle', expr: 'smug', gaze: [0.85, 1, -5.0]});
      break;
    case 'myth': // the shopkeeper, the clerk, the till, the price dropping to ninety-nine cents
      // behind the counter, but staggered in z: the counter top (1.05) is head height here, so the camera
      // looks ALONG the counter (takes.ts az ~75-90) instead of across it
      P.push({who: 'goldman', p: [-3.0, 0, 0.85], ...seq(lf, [[0, 'talk', 'neutral'], [W('myth', 'clerk'), 'lookSide', 'worried'], [W('myth', 'dropped'), 'point', 'proud']]), gaze: [-2.4, 1, 0.05]});
      P.push({who: 'youngman', p: [-2.4, 0, 0.05], ...seq(lf, [[0, 'idle', 'neutral'], [W('myth', 'stealing'), 'think', 'smirk'], [W('myth', 'register'), 'idle', 'worried']]), gaze: [-2.4, 1, 2.55]});
      P.push({who: 'woman', p: [-2.4, 0, 2.55], act: 'idle', expr: 'neutral', gaze: [-2.05, 1, 0.8]});
      Th.coins = [{p: [-2.15, 1.12, 1.4], n: 3, t: lf / 30}];
      break;
    case 'noproof': // "Good story. No proof." - the 1880s newspaper, already full of 99 cent prices
      P.push({who: 'goldman', p: [1.85, 0, 0.8], ...seq(lf, [[0, 'idle', 'neutral'], [W('noproof', 'proof'), 'shrug', 'fake'], [W('noproof', 'eighteen'), 'present', 'smirk']]), gaze: NEWS});
      P.push({who: 'shopper', p: [0.85, 0, -5.0], act: 'idle', expr: 'neutral', gaze: TAG});
      break;
    case 'read': // "The real reason is how you read. Left to right, and you stop early."
      P.push({who: 'shopper', p: [0.85, 0, -5.0], ...seq(lf, [[0, 'idle', 'neutral'], [W('read', 'read'), 'lookSide', 'neutral'], [W('read', 'early'), 'idle', 'surprised']]), gaze: TAG});
      break;
    case 'three': { // "Three ninety-nine is not three dollars and ninety-nine cents. It is three."
      const go = Math.max(0, lf - W('three', 'moves')) / 30;      // she files it and walks on, up the aisle
      P.push({who: 'shopper', p: [0.85, 0, -5.0 + go * 1.1], ...seq(lf, [[0, 'idle', 'surprised'], [W('three', 'brain'), 'idle', 'happy'], [W('three', 'moves'), 'walk', 'happy']]), gaze: go > 0 ? undefined : TAG});
      break;
    }
    // ---------------- the street ----------------
    case 'catalog': // the dress rack: thirty-four, thirty-nine, forty-four
      P.push({who: 'woman', p: [4.9, 0, 6.7], ...seq(lf, [[0, 'idle', 'neutral'], [W('catalog', 'dress'), 'point', 'happy'], [W('catalog', 'third'), 'idle', 'surprised']]), gaze: T39});
      P.push({who: 'youngwoman', p: [8.9, 0, 6.7], ...seq(lf, [[0, 'idle', 'neutral'], [W('catalog', 'thirty-nine'), 'think', 'smirk']]), gaze: T39});
      break;
    case 'fortyfour': // "Then they tried forty-four. Nothing happened."
      P.push({who: 'woman', p: [4.9, 0, 6.7], act: 'idle', expr: 'neutral', gaze: T44});
      P.push({who: 'youngwoman', p: [8.9, 0, 6.7], ...seq(lf, [[0, 'idle', 'neutral'], [W('fortyfour', 'Nothing'), 'shrug', 'tired']]), gaze: T44});
      break;
    case 'digit': // "The price was never the point. The first digit was."
      P.push({who: 'woman', p: [4.9, 0, 6.7], act: 'idle', expr: 'surprised', gaze: T39});
      P.push({who: 'youngwoman', p: [8.9, 0, 6.7], act: 'idle', expr: 'neutral', gaze: T39});
      break;
    case 'everywhere': { // "So the nine went everywhere. Shelf tags. Menus. Gas signs."
      const walk = Math.min(1, lf / Math.max(1, s.len));
      // walkers on the FAR sidewalk: the camera trucks along the near one, so nobody wipes the signs
      P.push({who: 'oldman', p: [10.0 + walk * 1.6, 0, 19.5], act: 'walk', expr: 'neutral', bg: true});
      P.push({who: 'kid', p: [15.6 - walk * 1.4, 0, 19.5], act: 'walk', expr: 'happy', bg: true});
      break;
    }
    case 'chain': // "one American chain decided it was beneath them. Round, honest prices."
      P.push({who: 'banker', p: [17.5, 0, 6.1], ...seq(lf, [[0, 'cross', 'smug'], [W('chain', 'Round'), 'present', 'proud'], [W('chain', 'coupons'), 'point', 'smug']]), gaze: WIN});
      P.push({who: 'woman', p: [21.0, 0, 19.5], act: 'walk', expr: 'neutral', bg: true});
      break;
    case 'karma': // "sales fell by a quarter. Four billion dollars. The boss was gone in seventeen months."
      P.push({who: 'banker', p: [17.5, 0, 6.1], ...seq(lf, [[0, 'idle', 'worried'], [W('karma', 'quarter'), 'slump', 'sad'], [W('karma', 'boss'), 'slump', 'tired']]), gaze: WIN});
      break;
    // ---------------- back inside: the queue ----------------
    case 'last': // "Nobody wanted a fair price. They wanted the nine."
      // the queue is staggered across the floor, not end-on, so all three faces stay clear of each other
      P.push({who: 'goldman', p: [-3.2, 0, 0.5], act: 'idle', expr: 'smug', gaze: [-2.8, 1, 3.0]});   // far end of the counter: the final push passes close to the till
      P.push({who: 'grandma', p: [-2.8, 0, 3.0], act: 'idle', expr: 'happy', gaze: [-2.6, 1, 0.75]});
      P.push({who: 'oldman', p: [-1.9, 0, 3.2], act: 'idle', expr: 'neutral', gaze: CARD});
      P.push({who: 'shopper', p: [-1.0, 0, 3.4], act: 'idle', expr: 'happy', gaze: CARD});
      break;
  }
  autoGaze(P, Mt);
  return {people: P, carts: [], extra: [], cars: K, meters: Mt, things: Th, clock: 10 + f / 30 / 180, nStoryCars: K.length};
}

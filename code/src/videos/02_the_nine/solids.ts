// STORY solids for the checkers: the downtown block + the hand-built grocery interior (the town block leaves
// x -4.1..4.1 open for it, so its walls, shelves, counter and door frame are not in townSolids()).
import {townSolids} from '../../engine/kits/downtown/townData';
type Box = [number, number, number, number, number, number, string];

const GROCERY: Box[] = [
  // shell: side walls, back wall, the two front wall pieces either side of the open door (door gap x -1.2..1.2)
  [-4.15, -3.9, 0, 3.6, -14.1, 4.2, 'wall left'],
  [3.9, 4.15, 0, 3.6, -14.1, 4.2, 'wall right'],
  [-4.1, 4.1, 0, 3.6, -14.15, -13.85, 'wall back'],
  [-4.1, -1.2, 0, 3.6, 3.9, 4.25, 'shopfront left'],
  [1.2, 4.1, 0, 3.6, 3.9, 4.25, 'shopfront right'],
  // central gondolas (the aisle between them is x -1.1..1.1)
  [-1.55, -1.1, 0, 2.1, -11.9, -2.2, 'gondola left'],
  [1.1, 1.55, 0, 2.1, -11.9, -2.2, 'gondola right'],
  // back-wall shelving + the small left-wall run by the counter
  [-3.95, -2.7, 0, 2.1, -13.9, -13.3, 'shelf back left'],
  [-0.85, 3.9, 0, 2.1, -13.9, -13.3, 'shelf back right'],
  [-3.95, -3.4, 0.9, 2.3, 0.5, 2.7, 'shelf front left'],
  // checkout counter + the can pyramids at the aisle end-caps + the pickle barrel and produce crates
  [-3.3, -1.5, 0, 1.08, 1.15, 2.1, 'counter'],
  [-2.75, -1.65, 0, 0.75, -1.95, -0.85, 'pyramid left'],
  [1.65, 2.75, 0, 0.75, -1.95, -0.85, 'pyramid right'],
  [3.0, 4.1, 0, 0.66, 3.0, 4.15, 'pickle barrel'],
  [-3.9, -3.0, 0, 0.5, 3.0, 3.9, 'produce crates'],
];
export const SOLIDS: Box[] = [...townSolids(), ...GROCERY];
/** what blocks a WALKING person: low boxes only (upper floors and far cars are above/behind the action) */
export const LOGIC_SOLIDS: Box[] = SOLIDS.filter((b) => b[2] < 1.0 && !b[6].startsWith('far car'));
export const GATE_WAIVERS: {key: string; kind: string; why: string}[] = [];

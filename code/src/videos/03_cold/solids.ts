// STORY solids for the checkers: one 1930s kitchen, built by hand (no town block - this film never
// leaves the room). Box = [x0, x1, y0, y1, z0, z1, label]. The open side is +z: that is where the
// cameras stand, so there is no fourth wall.
type Box = [number, number, number, number, number, number, string];

const KITCHEN: Box[] = [
  // shell
  [-2.75, -2.55, 0, 2.6, -2.6, 2.4, 'wall left'],
  [2.55, 2.75, 0, 2.6, -2.6, 2.4, 'wall right'],
  [-2.75, 2.75, 0, 2.6, -2.6, -2.4, 'wall back'],
  // The fridge is a SHELL, not a block: with the door open the camera looks straight into it, so a filled
  // box here makes the occlusion checker call the milk on the shelf hidden behind the thing it is inside.
  // The base is kept solid and low so it still stops anyone walking through the cabinet.
  [-1.26, -0.64, 0, 0.16, -2.36, -1.82, 'fridge base'],
  [-1.26, -1.20, 0.16, 1.14, -2.36, -1.82, 'fridge side left'],
  [-0.70, -0.64, 0.16, 1.14, -2.36, -1.82, 'fridge side right'],
  [-1.26, -0.64, 0.16, 1.14, -2.36, -2.30, 'fridge back'],
  [-1.26, -0.64, 1.08, 1.14, -2.36, -1.82, 'fridge lid'],
  // the stove run and the kettle, right of the window
  [1.52, 2.52, 0, 0.92, -2.38, -1.72, 'stove'],
  // the counter and sink down the left wall
  [-2.55, -1.75, 0, 0.9, -1.5, 0.35, 'counter'],
  // the kitchen table, out in the room
  [0.45, 1.65, 0, 0.74, 0.35, 1.5, 'table'],
];
export const SOLIDS: Box[] = KITCHEN;
/** what blocks a WALKING person: low boxes only */
export const LOGIC_SOLIDS: Box[] = SOLIDS.filter((b) => b[2] < 1.0);
export const GATE_WAIVERS: {key: string; kind: string; why: string}[] = [];

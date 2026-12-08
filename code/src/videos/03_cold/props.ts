// STORY props for "There Is No Such Thing As Cold": the kitchen wall chart that carries the mechanism,
// the fridge's temperature dial and the heat-wave sheets that rise off the condenser drum.
// Same recipe as engine/look/draw.ts and The Nine's cards: flat cream board, dark ink rule, one hot accent.
import * as THREE from 'three';

const INK = '#241726';
const CREAM = '#fbf3e0';
const HOT = '#c8432a';
const COLD = '#2f6f73';
const FONT = '"Archivo Black", Impact, sans-serif';
const mk = (w: number, h: number): [HTMLCanvasElement, CanvasRenderingContext2D] => {
  const c = document.createElement('canvas'); c.width = w; c.height = h; return [c, c.getContext('2d')!];
};
const tex = (c: HTMLCanvasElement) => { const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4; return t; };

/** an arrow head at (x, y) pointing along (dx, dy) */
function head(g: CanvasRenderingContext2D, x: number, y: number, dx: number, dy: number, s: number) {
  const l = Math.hypot(dx, dy) || 1; dx /= l; dy /= l;
  g.beginPath(); g.moveTo(x, y);
  g.lineTo(x - dx * s - dy * s * 0.55, y - dy * s + dx * s * 0.55);
  g.lineTo(x - dx * s + dy * s * 0.55, y - dy * s - dx * s * 0.55);
  g.closePath(); g.fill();
}

/** The wall chart: the refrigerant's round trip, drawn as one closed loop with four stations.
 *  `on` lights the leg the narration is on (0 boil inside, 1 squeeze, 2 dump outside, 3 drop) - -1 lights none.
 *  The box on the left IS the fridge, so the diagram reads against the real cabinet in the same shot. */
export function drawCutaway(on: number) {
  const W = 640, H = 480, [c, g] = mk(W, H);
  g.fillStyle = CREAM; g.fillRect(0, 0, W, H);
  g.lineWidth = 14; g.strokeStyle = INK; g.strokeRect(7, 7, W - 14, H - 14);

  // the cold box on the left, the kitchen on the right, divided by the cabinet wall
  const bx = 56, by = 86, bw = 232, bh = 316;
  g.fillStyle = '#dfe9e4'; g.fillRect(bx, by, bw, bh);
  g.lineWidth = 9; g.strokeStyle = INK; g.strokeRect(bx, by, bw, bh);
  g.fillStyle = INK; g.font = `900 30px ${FONT}`; g.textAlign = 'center'; g.textBaseline = 'middle';
  g.fillText('INSIDE', bx + bw / 2, by + 36);
  g.fillText('YOUR KITCHEN', bx + bw + (W - bx - bw) / 2 - 22, by + 36);

  // the loop: down the cold wall, across the bottom, up the warm side, back across the top
  const L = bx + 64, R = W - 96, T = by + 92, B = by + bh - 52;
  const legs: [number, number, number, number][] = [[L, B, L, T], [L, T, R, T], [R, T, R, B], [R, B, L, B]];
  //            0: up the inside wall (boiling)  1: over to the pump  2: down the coils (dumping)  3: back, pressure dropped
  legs.forEach(([x0, y0, x1, y1], i) => {
    const lit = i === on;
    g.strokeStyle = lit ? (i === 0 || i === 3 ? COLD : HOT) : '#9a9284';
    g.lineWidth = lit ? 22 : 13;
    g.beginPath(); g.moveTo(x0, y0); g.lineTo(x1, y1); g.stroke();
    g.fillStyle = g.strokeStyle as string;
    head(g, (x0 + x1) / 2 + (x1 - x0) * 0.18, (y0 + y1) / 2 + (y1 - y0) * 0.18, x1 - x0, y1 - y0, lit ? 26 : 17);
  });

  // the pump, top right - the only thing in the loop doing work
  g.fillStyle = on === 1 ? HOT : '#6b6256'; g.beginPath(); g.arc(R, T, 32, 0, Math.PI * 2); g.fill();
  g.lineWidth = 8; g.strokeStyle = INK; g.stroke();
  g.fillStyle = CREAM; g.font = `900 24px ${FONT}`; g.fillText('P', R, T + 1);

  const tag = (x: number, y: number, t: string, lit: boolean) => {
    g.font = `900 26px ${FONT}`; const w = g.measureText(t).width + 26;
    g.fillStyle = lit ? INK : '#c9c0ae'; g.fillRect(x - w / 2, y - 20, w, 40);
    g.fillStyle = lit ? CREAM : '#8a8273'; g.fillText(t, x, y + 1);
  };
  tag(L, (T + B) / 2, 'BOILS', on === 0);
  tag(R, (T + B) / 2, 'COOLS', on === 2);
  return tex(c);
}

/** the fridge's own dial: one number, because the whole trick is that the liquid boils below freezing */
export function drawDial(value: string) {
  const S = 384, [c, g] = mk(S, S);
  g.fillStyle = CREAM; g.beginPath(); g.arc(S / 2, S / 2, S / 2 - 6, 0, Math.PI * 2); g.fill();
  g.lineWidth = 16; g.strokeStyle = INK; g.stroke();
  for (let i = 0; i < 12; i++) {
    const a = (i / 12) * Math.PI * 2;
    g.lineWidth = 7; g.strokeStyle = INK; g.beginPath();
    g.moveTo(S / 2 + Math.cos(a) * 148, S / 2 + Math.sin(a) * 148);
    g.lineTo(S / 2 + Math.cos(a) * 170, S / 2 + Math.sin(a) * 170); g.stroke();
  }
  g.fillStyle = COLD; g.textAlign = 'center'; g.textBaseline = 'middle';
  g.font = `900 132px ${FONT}`; g.fillText(value, S / 2, S / 2 - 6);
  g.fillStyle = INK; g.font = `900 34px ${FONT}`; g.fillText('BOILING POINT', S / 2, S / 2 + 86);
  return tex(c);
}

/** heat leaving a surface: wavy lines on transparent, so the sheet can sit over the drum and the coils */
export function drawHeat() {
  const W = 256, H = 256, [c, g] = mk(W, H);
  g.clearRect(0, 0, W, H);
  g.lineCap = 'round'; g.strokeStyle = '#ffb060';
  for (let k = 0; k < 3; k++) {
    const x = 48 + k * 80;
    g.lineWidth = 15; g.globalAlpha = 0.9 - k * 0.12;
    g.beginPath();
    for (let y = 232; y > 24; y -= 4) {
      const t = (232 - y) / 208;
      const px = x + Math.sin(t * Math.PI * 2.4 + k) * 20 * t;
      y === 232 ? g.moveTo(px, y) : g.lineTo(px, y);
    }
    g.stroke();
  }
  g.globalAlpha = 1;
  return tex(c);
}

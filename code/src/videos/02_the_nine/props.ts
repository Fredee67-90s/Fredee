// STORY props for "The Nine": canvas-painted 1930s price cards, dress tags, nine-ending signs and the
// round-number chain window. Same recipe as engine/look/draw.ts (flat cream card, dark ink rule, red band).
import * as THREE from 'three';

const INK = '#241726';
const FONT = '"Archivo Black", Impact, sans-serif';
const mk = (w: number, h: number): [HTMLCanvasElement, CanvasRenderingContext2D] => {
  const c = document.createElement('canvas'); c.width = w; c.height = h; return [c, c.getContext('2d')!];
};
const tex = (c: HTMLCanvasElement) => { const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4; return t; };

/** a shelf price card: big dollar digits + small raised cents, cream card, red header band.
 *  `cents` = '' draws a round price (no raised digits) - the chain window look. */
export function drawPrice(dollars: string, cents: string, o: {label?: string; band?: string; bg?: string} = {}) {
  const W = 512, H = 384, [c, g] = mk(W, H);
  g.fillStyle = o.bg ?? '#fbf3e0'; g.fillRect(0, 0, W, H);
  g.lineWidth = 16; g.strokeStyle = INK; g.strokeRect(8, 8, W - 16, H - 16);
  g.fillStyle = o.band ?? '#b2391f'; g.fillRect(20, 20, W - 40, 64);
  g.fillStyle = '#fbf3e0'; g.font = `900 40px ${FONT}`; g.textAlign = 'center'; g.textBaseline = 'middle';
  g.fillText(o.label ?? 'PRICE', W / 2, 54);
  // big digits, then the small cents raised to the cap line (a real 1930s shelf card)
  g.fillStyle = INK; g.textBaseline = 'alphabetic';
  const bigPx = 210, smPx = 92;
  g.font = `900 ${bigPx}px ${FONT}`; const wb = g.measureText(dollars).width;
  g.font = `900 ${smPx}px ${FONT}`; const ws = cents ? g.measureText(cents).width : 0;
  const x0 = (W - (wb + ws + (cents ? 10 : 0))) / 2, base = 310;
  g.font = `900 ${bigPx}px ${FONT}`; g.textAlign = 'left'; g.fillText(dollars, x0, base);
  if (cents) { g.font = `900 ${smPx}px ${FONT}`; g.fillText(cents, x0 + wb + 10, base - bigPx * 0.56); }
  return tex(c);
}
/** a hanging / wall sign: up to 3 lines, weighted, on a painted board */
export function drawBoard(lines: [string, number, string?][], o: {w?: number; h?: number; bg?: string; border?: string} = {}) {
  const W = o.w ?? 512, H = o.h ?? 256, [c, g] = mk(W, H);
  g.fillStyle = o.bg ?? '#27493f'; g.fillRect(0, 0, W, H);
  g.lineWidth = 14; g.strokeStyle = o.border ?? '#f6e7b4'; g.strokeRect(7, 7, W - 14, H - 14);
  const tot = lines.reduce((a, l) => a + l[1], 0); let y = H * 0.1; const run = H * 0.8;
  g.textAlign = 'center'; g.textBaseline = 'middle';
  for (const [t, wt, col] of lines) {
    const lh = (run * wt) / tot; let fs = lh * 0.88; g.font = `900 ${fs}px ${FONT}`;
    while (g.measureText(t).width > W * 0.84 && fs > 6) { fs *= 0.94; g.font = `900 ${fs}px ${FONT}`; }
    g.fillStyle = col ?? '#f6e7b4'; g.fillText(t, W / 2, y + lh / 2); y += lh;
  }
  return tex(c);
}
/** a small paper dress tag tied to a hanger: one price, cream, hole punched */
export function drawTagS(txt: string) {
  const W = 256, H = 192, [c, g] = mk(W, H);
  g.fillStyle = '#f4ead6'; g.fillRect(0, 0, W, H); g.lineWidth = 10; g.strokeStyle = INK; g.strokeRect(5, 5, W - 10, H - 10);
  g.beginPath(); g.arc(W / 2, 34, 11, 0, 7); g.fillStyle = INK; g.fill();
  g.fillStyle = '#b2391f'; g.font = `900 84px ${FONT}`; g.textAlign = 'center'; g.textBaseline = 'middle';
  g.fillText('$' + txt, W / 2, 122);
  return tex(c);
}
/** 1880s newspaper page: dry-goods column already full of 99 cent prices */
export function drawNewspaper() {
  const W = 512, H = 640, [c, g] = mk(W, H);
  g.fillStyle = '#efe4c8'; g.fillRect(0, 0, W, H);
  g.fillStyle = INK; g.textAlign = 'center'; g.textBaseline = 'middle';
  g.font = `900 46px ${FONT}`; g.fillText('DRY GOODS', W / 2, 54);
  g.lineWidth = 5; g.strokeStyle = INK; g.beginPath(); g.moveTo(30, 84); g.lineTo(W - 30, 84); g.stroke();
  g.font = `900 30px ${FONT}`;
  const rows: [string, string][] = [['SHIRTS', '99c'], ['BOOTS', '2.99'], ['HATS', '99c'], ['GLOVES', '49c'], ['COATS', '4.99'], ['SOAP', '9c'], ['LINEN', '1.99'], ['COLLARS', '99c']];
  rows.forEach(([a, b], i) => {
    const y = 130 + i * 62; g.textAlign = 'left'; g.fillStyle = INK; g.fillText(a, 44, y);
    g.textAlign = 'right'; g.fillStyle = '#b2391f'; g.fillText(b, W - 44, y);
    g.strokeStyle = 'rgba(36,23,38,.35)'; g.lineWidth = 2; g.setLineDash([4, 7]);
    g.beginPath(); g.moveTo(190, y + 4); g.lineTo(330, y + 4); g.stroke(); g.setLineDash([]);
  });
  return tex(c);
}

// Procedural textures drawn into canvases at load time. Deterministic: every
// texture uses a seeded PRNG, never Math.random, so renders are reproducible.
// The reference uses tiled surface texture on soil, concrete and brick; v3 had
// flat colours everywhere, which was the second-largest gap from the format.
import * as THREE from 'three';

function mulberry32(seed) {
  return function () {
    seed |= 0; seed = (seed + 0x6D2B79F5) | 0;
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

function canvas(w, h) {
  const c = document.createElement('canvas');
  c.width = w; c.height = h;
  return [c, c.getContext('2d')];
}

const finish = (c, rx, ry) => {
  const t = new THREE.CanvasTexture(c);
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  t.repeat.set(rx, ry);
  t.colorSpace = THREE.SRGBColorSpace;
  t.anisotropy = 4;
  return t;
};

// Grainy surface: a base colour, soft blotches, then fine speckle.
function grain(size, base, blotch, speck, seed, blotchCount, speckCount, speckAlpha) {
  const rnd = mulberry32(seed);
  const [c, g] = canvas(size, size);
  g.fillStyle = base; g.fillRect(0, 0, size, size);
  for (let i = 0; i < blotchCount; i++) {
    const r = size * (0.04 + rnd() * 0.16);
    const grd = g.createRadialGradient(rnd() * size, rnd() * size, 0,
                                       rnd() * size, rnd() * size, r);
    grd.addColorStop(0, blotch); grd.addColorStop(1, 'rgba(0,0,0,0)');
    g.globalAlpha = 0.16 + rnd() * 0.2;
    g.fillStyle = grd; g.beginPath();
    g.arc(rnd() * size, rnd() * size, r, 0, 6.283); g.fill();
  }
  g.globalAlpha = speckAlpha;
  g.fillStyle = speck;
  for (let i = 0; i < speckCount; i++) {
    const s = rnd() < 0.85 ? 1 : 2;
    g.fillRect(Math.floor(rnd() * size), Math.floor(rnd() * size), s, s);
  }
  g.globalAlpha = 1;
  return c;
}

export function makeTextures() {
  // concrete: pale grey, blotchy, with darker aggregate speckle
  const concrete = finish(grain(256, '#b7b1a4', '#9c968a', '#6f6a60', 11, 26, 2600, 0.30), 3, 3);
  const concreteDk = finish(grain(256, '#938d82', '#7c7669', '#5c574e', 12, 24, 2400, 0.30), 3, 3);

  // asphalt: dark, fine, with a little light aggregate
  const asphalt = finish(grain(256, '#4b463f', '#413d37', '#827b6e', 21, 18, 5200, 0.22), 70, 4);

  // land: mottled green-brown
  const land = finish(grain(256, '#6f7a5c', '#5a6349', '#878f6b', 31, 34, 2000, 0.20), 26, 26);

  // main cable: circumferential wrapping bands along its length, so it reads as
  // a wrapped cable rather than a smooth plastic tube
  const [cc, cg] = canvas(64, 16);
  cg.fillStyle = '#c87a35'; cg.fillRect(0, 0, 64, 16);
  for (let x = 0; x < 64; x += 8) {
    cg.fillStyle = 'rgba(90,46,12,0.16)'; cg.fillRect(x, 0, 1, 16);
    cg.fillStyle = 'rgba(255,205,150,0.09)'; cg.fillRect(x + 4, 0, 1, 16);
  }
  const cable = finish(cc, 34, 1);

  // steel: faint lengthwise striation for the hangers
  const [sc, sg] = canvas(16, 32);
  sg.fillStyle = '#9aa3a8'; sg.fillRect(0, 0, 16, 32);
  sg.fillStyle = 'rgba(60,66,70,0.26)';
  for (let x = 1; x < 16; x += 5) sg.fillRect(x, 0, 1, 32);
  const steel = finish(sc, 1, 8);

  return { concrete, concreteDk, asphalt, land, cable, steel };
}

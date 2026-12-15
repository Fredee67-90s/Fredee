// Secondary detail. The largest measured gap from the reference was density:
// its frames carry shopfronts, hydrants, trees, lamps and moving water, while
// v3 held only sky, water and bridge. Everything here is procedural and seeded.
import * as THREE from 'three';
import { BRIDGE as B, PALETTE as P } from './config.js';

function mulberry32(seed) {
  return function () {
    seed |= 0; seed = (seed + 0x6D2B79F5) | 0;
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const phong = (c, s = 16) => new THREE.MeshPhongMaterial({ color: c, shininess: s });
const box = (w, h, d, m) => new THREE.Mesh(new THREE.BoxGeometry(w, h, d), m);

// --- traffic -----------------------------------------------------------------
// Three body types with bonnet, cabin, glazing, wheel arches, lights and
// number plates. The earlier version was a box with a darker box on top, which
// read as a toy brick once the camera came close.
const CAR_COLORS = [0xd9d6cf, 0x2f3338, 0x5a6b7d, 0x8a3b30, 0xc9b073,
                    0x3f5547, 0x9aa0a6, 0x40506b];

function wheels(car, L, W, matTyre, matHub) {
  const tyre = new THREE.CylinderGeometry(0.44, 0.44, 0.34, 14);
  const hub  = new THREE.CylinderGeometry(0.22, 0.22, 0.36, 10);
  for (const wx of [L * 0.31, -L * 0.31]) {
    for (const wz of [W * 0.5, -W * 0.5]) {
      const t = new THREE.Mesh(tyre, matTyre);
      t.rotation.x = Math.PI / 2; t.position.set(wx, 0.44, wz);
      t.castShadow = true; car.add(t);
      const h = new THREE.Mesh(hub, matHub);
      h.rotation.x = Math.PI / 2; h.position.set(wx, 0.44, wz * 1.03);
      car.add(h);
    }
  }
}

function buildVehicle(kind, colour) {
  const car = new THREE.Group();
  const body  = phong(colour, 56);
  const tyre  = phong(0x1b1d1f, 12);
  const hubm  = phong(0xb6bbc0, 60);
  const glass = phong(0x46525e, 86);
  const lampF = phong(0xfff6e0, 90);
  const lampR = phong(0xc2342a, 70);
  const plate = phong(0xe9e7dd, 20);

  let L, W;
  if (kind === 0) {           // saloon
    L = 4.3; W = 1.80;
    const lower = box(L, 0.62, W, body);           lower.position.y = 0.72; car.add(lower);
    const bonnet = box(L * 0.30, 0.34, W * 0.96, body); bonnet.position.set(L * 0.33, 1.18, 0); car.add(bonnet);
    const boot   = box(L * 0.24, 0.40, W * 0.96, body); boot.position.set(-L * 0.36, 1.21, 0); car.add(boot);
    const cabin  = box(L * 0.46, 0.66, W * 0.90, glass); cabin.position.set(-L * 0.02, 1.38, 0); car.add(cabin);
    const roof   = box(L * 0.38, 0.14, W * 0.88, body);  roof.position.set(-L * 0.03, 1.74, 0); car.add(roof);
    lower.castShadow = cabin.castShadow = true;
  } else if (kind === 1) {    // van
    L = 5.2; W = 1.95;
    const lower = box(L, 1.10, W, body);           lower.position.y = 0.95; car.add(lower);
    const boxy  = box(L * 0.70, 1.15, W, body);    boxy.position.set(-L * 0.14, 2.05, 0); car.add(boxy);
    const wind  = box(L * 0.08, 0.62, W * 0.88, glass); wind.position.set(L * 0.45, 1.80, 0); car.add(wind);
    const side  = box(L * 0.26, 0.50, W * 1.01, glass); side.position.set(L * 0.20, 1.86, 0); car.add(side);
    lower.castShadow = boxy.castShadow = true;
  } else {                    // pickup
    L = 4.8; W = 1.88;
    const lower = box(L, 0.70, W, body);           lower.position.y = 0.78; car.add(lower);
    const cab   = box(L * 0.38, 0.78, W * 0.94, body); cab.position.set(L * 0.17, 1.52, 0); car.add(cab);
    const wind  = box(L * 0.30, 0.52, W * 0.97, glass); wind.position.set(L * 0.17, 1.62, 0); car.add(wind);
    const bed   = box(L * 0.44, 0.44, W * 0.96, body); bed.position.set(-L * 0.28, 1.22, 0); car.add(bed);
    lower.castShadow = cab.castShadow = true;
  }

  // lights and plates at both ends
  for (const dz of [W * 0.30, -W * 0.30]) {
    const f = box(0.14, 0.20, 0.34, lampF); f.position.set(L * 0.50, 1.00, dz); car.add(f);
    const r = box(0.12, 0.20, 0.30, lampR); r.position.set(-L * 0.50, 1.05, dz); car.add(r);
  }
  const p1 = box(0.07, 0.20, 0.62, plate); p1.position.set(L * 0.51, 0.72, 0); car.add(p1);
  const p2 = box(0.07, 0.20, 0.62, plate); p2.position.set(-L * 0.51, 0.74, 0); car.add(p2);

  wheels(car, L, W, tyre, hubm);
  return { car, L };
}

export function buildTraffic(seed = 7) {
  const rnd = mulberry32(seed);
  const g = new THREE.Group();
  const cars = [];
  for (let i = 0; i < 34; i++) {
    const kind = rnd() < 0.62 ? 0 : (rnd() < 0.6 ? 1 : 2);
    const { car } = buildVehicle(kind, CAR_COLORS[Math.floor(rnd() * CAR_COLORS.length)]);
    const dir = rnd() < 0.5 ? 1 : -1;
    const lane = dir > 0 ? (rnd() < 0.5 ? 1.9 : 5.0) : (rnd() < 0.5 ? -1.9 : -5.0);
    car.position.set(-260 + rnd() * 520, B.deckY + 0.4, lane);
    car.rotation.y = dir > 0 ? 0 : Math.PI;
    car.userData = { dir, speed: 11 + rnd() * 9 };
    cars.push(car); g.add(car);
  }
  g.userData.cars = cars;
  return g;
}

export function animateTraffic(g, t) {
  for (const car of g.userData.cars) {
    const { dir, speed } = car.userData;
    let x = car.position.x + dir * speed * t;
    const span = 560;
    x = ((x + 280) % span + span) % span - 280;   // wrap, deterministic in t
    car.position.x = x;
  }
}

// --- boats on the water ------------------------------------------------------
export function buildBoats(seed = 23) {
  const rnd = mulberry32(seed);
  const g = new THREE.Group();
  const boats = [];
  for (let i = 0; i < 5; i++) {
    const b = new THREE.Group();
    const hull = box(16 + rnd() * 14, 2.6, 5.2, phong(0x5b4f46, 18));
    hull.position.y = 1.0; hull.castShadow = true; b.add(hull);
    const house = box(5, 3.2, 4.2, phong(0xd8d3c6, 22));
    house.position.set(-3, 3.4, 0); house.castShadow = true; b.add(house);
    const mast = box(1.0, 4.0, 1.0, phong(0xb0392c, 20));
    mast.position.set(2.5, 3.6, 0); b.add(mast);
    const side = rnd() < 0.5 ? 1 : -1;
    b.position.set(-200 + rnd() * 400, B.waterY + 0.3, side * (40 + rnd() * 150));
    b.rotation.y = rnd() * 0.5 - 0.25 + (side > 0 ? 0 : Math.PI);
    b.userData = { speed: 2.4 + rnd() * 2.6, dir: side };
    boats.push(b); g.add(b);
  }
  g.userData.boats = boats;
  return g;
}

export function animateBoats(g, t) {
  for (const b of g.userData.boats) {
    const { speed, dir } = b.userData;
    let x = b.position.x + dir * speed * t;
    x = ((x + 300) % 600 + 600) % 600 - 300;
    b.position.x = x;
    b.position.y = B.waterY + 0.3 + Math.sin(t * 1.3 + b.position.z * 0.05) * 0.22;
    b.rotation.z = Math.sin(t * 1.1 + b.position.z * 0.04) * 0.025;
  }
}

// --- tower dressing ----------------------------------------------------------
// Ladders, service platforms and aircraft warning lights, so the towers stop
// reading as featureless slabs and gain a sense of scale.
export function dressTowers(group) {
  const rail = phong(0x8d9398, 34);
  const warn = new THREE.MeshBasicMaterial({ color: 0xff5134 });
  for (const cx of [-B.towerX, B.towerX]) {
    for (const s of [-1, 1]) {
      const z = s * B.towerLegHalfGap;
      // ladder rungs up the inner face
      for (let y = B.deckY + 3; y < B.towerTopY - 2; y += 2.2) {
        const r = box(0.12, 0.1, 1.5, rail);
        r.position.set(cx - B.towerLegWidth * 0.5 - 0.1, y, z);
        group.add(r);
      }
      for (const dz of [-0.62, 0.62]) {
        const rail2 = box(0.14, B.towerTopY - B.deckY - 5, 0.14, rail);
        rail2.position.set(cx - B.towerLegWidth * 0.5 - 0.1,
                           (B.deckY + 3 + B.towerTopY - 2) / 2, z + dz);
        group.add(rail2);
      }
      // service platform just above deck level
      const pl = box(B.towerLegWidth + 2.6, 0.3, B.towerLegDepth + 2.4, rail);
      pl.position.set(cx, B.deckY + 12.5, z); pl.castShadow = true;
      group.add(pl);
      // warning light on the saddle
      const w = new THREE.Mesh(new THREE.SphereGeometry(0.42, 10, 8), warn);
      w.position.set(cx, B.towerTopY + 1.9, z);
      group.add(w);
    }
  }
}

// --- cable bands -------------------------------------------------------------
// The clamp where each hanger grips the main cable.
export function cableBands(group, stations, z, cableYFn) {
  const mat = phong(0x6f7478, 40);
  const geo = new THREE.CylinderGeometry(B.cableRadius * 1.1, B.cableRadius * 1.1, 0.42, 12);
  for (const x of stations) {
    const m = new THREE.Mesh(geo, mat);
    const y = cableYFn(x);
    const dy = cableYFn(x + 0.5) - cableYFn(x - 0.5);
    m.position.set(x, y, z);
    m.rotation.z = Math.PI / 2 - Math.atan2(dy, 1.0);
    m.castShadow = true;
    group.add(m);
  }
}

// --- sky ----------------------------------------------------------------------
// Gradient only. Clouds are NOT painted into this texture: an equirectangular
// background covers 360 degrees, while the camera's horizontal field of view is
// about 25 degrees, so roughly 7% of the texture fills the frame. Any cloud edge
// in it gets magnified into a hard vertical slab across the sky, which is what
// testing showed. Clouds are geometry instead -- see buildClouds below.
export function makeCloudySky() {
  const c = document.createElement('canvas');
  c.width = 4; c.height = 512;
  const g = c.getContext('2d');
  const hex = (v) => '#' + v.toString(16).padStart(6, '0');
  const grd = g.createLinearGradient(0, 0, 0, 512);
  grd.addColorStop(0.00, hex(P.skyTop));
  grd.addColorStop(0.55, hex(P.skyBottom));
  grd.addColorStop(1.00, hex(P.fog));
  g.fillStyle = grd; g.fillRect(0, 0, 4, 512);
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  t.mapping = THREE.EquirectangularReflectionMapping;
  // Mipmaps must be off. An equirectangular background has a seam where the
  // azimuth wraps; the texture-coordinate derivative explodes there, the
  // sampler falls back to the smallest mip, and it returns the average of the
  // whole gradient. That showed up as a hard-edged pale slab covering part of
  // the sky, with the two sides differing by about 35 levels of blue.
  t.generateMipmaps = false;
  t.minFilter = THREE.LinearFilter;
  t.magFilter = THREE.LinearFilter;
  t.needsUpdate = true;
  return t;
}

// Clouds as distant billboards, which stay sharp at any field of view.
function cloudTexture(seed) {
  const rnd = mulberry32(seed);
  const w = 256, h = 128;
  const c = document.createElement('canvas');
  c.width = w; c.height = h;
  const g = c.getContext('2d');
  for (let i = 0; i < 13; i++) {
    const px = w * (0.16 + rnd() * 0.68);
    const py = h * (0.42 + rnd() * 0.30);
    const pr = w * (0.07 + rnd() * 0.13);
    const rg = g.createRadialGradient(px, py - pr * 0.25, 0, px, py, pr);
    rg.addColorStop(0.0, 'rgba(255,255,255,0.95)');
    rg.addColorStop(0.5, 'rgba(250,252,255,0.55)');
    rg.addColorStop(1.0, 'rgba(255,255,255,0)');
    g.fillStyle = rg;
    g.beginPath(); g.arc(px, py, pr, 0, 6.283); g.fill();
  }
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  return t;
}

export function buildClouds(seed = 97) {
  const rnd = mulberry32(seed);
  const g = new THREE.Group();
  const texes = [cloudTexture(1), cloudTexture(2), cloudTexture(3)];
  for (let i = 0; i < 22; i++) {
    const mat = new THREE.SpriteMaterial({
      map: texes[i % texes.length],
      transparent: true,
      opacity: 0.50 + rnd() * 0.34,
      depthWrite: false,
      fog: false,
    });
    const s = new THREE.Sprite(mat);
    const dist = 620 + rnd() * 900;
    const ang = rnd() * Math.PI * 2;
    const scale = 170 + rnd() * 300;
    s.position.set(Math.cos(ang) * dist, 150 + rnd() * 320, Math.sin(ang) * dist);
    s.scale.set(scale, scale * 0.5, 1);
    g.add(s);
  }
  return g;
}

// --- distant hills behind the shoreline --------------------------------------
export function buildHills(seed = 41) {
  const rnd = mulberry32(seed);
  const g = new THREE.Group();
  const mat = new THREE.MeshPhongMaterial({ color: 0x7c8470, shininess: 2 });
  for (let i = 0; i < 14; i++) {
    const r = 70 + rnd() * 130;
    const m = new THREE.Mesh(new THREE.ConeGeometry(r, r * (0.42 + rnd() * 0.4), 7), mat);
    const side = i % 2 === 0 ? 1 : -1;
    m.position.set(side * (B.shoreX + 90 + rnd() * 520), B.waterY + 6, (rnd() - 0.5) * 900);
    m.rotation.y = rnd() * 3;
    g.add(m);
  }
  return g;
}

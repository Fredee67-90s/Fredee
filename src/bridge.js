// Builds the bridge. Every member is plain Three.js geometry generated from the
// numbers in config.js -- no imported models, no external assets.
import * as THREE from 'three';
import { BRIDGE as B, PALETTE as P } from './config.js';
import { makeTextures } from './textures.js';
import { cableBands } from './detail.js';

const TEX = makeTextures();

const phong = (color, shininess = 18, specular = 0x1a1a18) =>
  new THREE.MeshPhongMaterial({ color, shininess, specular, flatShading: false });

const textured = (tex, shininess = 12, specular = 0x171615) =>
  new THREE.MeshPhongMaterial({ color: 0xffffff, map: tex, shininess, specular });

export const MAT = {
  asphalt:   textured(TEX.asphalt, 5, 0x0d0d0c),
  deckEdge:  phong(P.deckEdge, 10),
  girder:    phong(P.girder, 14),
  concrete:  textured(TEX.concrete, 7, 0x14110d),
  concreteDk:textured(TEX.concreteDk, 7, 0x14110d),
  cable:     textured(TEX.cable, 26, 0x3a2410),
  hanger:    textured(TEX.steel, 38, 0x2a2d2f),
  saddle:    phong(P.saddle, 26),
  truck:     phong(P.truck, 42, 0x2e0e09),
  truckDark: phong(P.truckDark, 30),
  line:      phong(P.lineWhite, 4),
  land:      textured(TEX.land, 2),
  landDark:  phong(P.landDark, 3),
  cliff:     phong(P.cliff, 5),
  wire:      phong(P.wire, 58, 0x4a4f52),
  wireDark:  phong(P.wireDark, 30),
  cutFace:   phong(P.cutFace, 20),
};

const box = (w, h, d, mat) => new THREE.Mesh(new THREE.BoxGeometry(w, h, d), mat);

function put(parent, mesh, x, y, z) {
  mesh.position.set(x, y, z);
  mesh.castShadow = true; mesh.receiveShadow = true;
  parent.add(mesh);
  return mesh;
}

// --- main cable geometry -----------------------------------------------------
// Between the towers the cable takes a PARABOLA, which is the correct curve for
// a cable carrying a load spread evenly along the horizontal (the deck). A
// catenary is the different case of a cable carrying only its own weight.
export function mainSpanCableY(x) {
  const k = (B.towerTopY - B.cableMidY) / (B.towerX * B.towerX);
  return B.cableMidY + k * x * x;
}

function cableCurvePoints() {
  const pts = [];
  // back anchorage -> near tower top
  for (let i = 0; i <= 24; i++) {
    const u = i / 24;
    const x = -B.anchorX + u * (B.anchorX - B.towerX);
    const y = B.anchorY + (B.towerTopY - B.anchorY) * (u * u * 0.72 + u * 0.28);
    pts.push(new THREE.Vector3(x, y, 0));
  }
  // main span parabola
  for (let i = 1; i <= 72; i++) {
    const x = -B.towerX + (i / 72) * (2 * B.towerX);
    pts.push(new THREE.Vector3(x, mainSpanCableY(x), 0));
  }
  // far tower top -> forward anchorage
  for (let i = 1; i <= 24; i++) {
    const u = i / 24;
    const x = B.towerX + u * (B.anchorX - B.towerX);
    const y = B.towerTopY - (B.towerTopY - B.anchorY) * (u * u * 0.72 + u * 0.28);
    pts.push(new THREE.Vector3(x, y, 0));
  }
  return pts;
}

function buildMainCable(group, z, cut) {
  const pts = cableCurvePoints();
  if (!cut) {
    const curve = new THREE.CatmullRomCurve3(pts, false, 'centripetal', 0.5);
    const m = new THREE.Mesh(new THREE.TubeGeometry(curve, 260, B.cableRadius, 10, false), MAT.cable);
    m.position.z = z; m.castShadow = true; m.receiveShadow = true;
    group.add(m);
    return;
  }
  // Split the casing either side of the cut, leaving the bundle exposed between.
  const before = pts.filter((p) => p.x <= B.cutX0);
  const after  = pts.filter((p) => p.x >= B.cutX1);
  for (const seg of [before, after]) {
    if (seg.length < 4) continue;
    const curve = new THREE.CatmullRomCurve3(seg, false, 'centripetal', 0.5);
    const m = new THREE.Mesh(new THREE.TubeGeometry(curve, 160, B.cableRadius, 10, false), MAT.cable);
    m.position.z = z; m.castShadow = true; m.receiveShadow = true;
    group.add(m);
  }
  buildCableCutaway(group, z);
}

// The hidden thing this format exists to show: a main cable is not a solid bar,
// it is a bundle of parallel steel wires. The casing is cut away over one
// stretch so the bundle and the cut face are both visible.
function buildCableCutaway(group, z) {
  const a = new THREE.Vector3(B.cutX0, mainSpanCableY(B.cutX0), z);
  const c = new THREE.Vector3(B.cutX1, mainSpanCableY(B.cutX1), z);
  const mid = a.clone().add(c).multiplyScalar(0.5);
  const dir = c.clone().sub(a);
  const len = dir.length();
  const quat = new THREE.Quaternion().setFromUnitVectors(
    new THREE.Vector3(0, 1, 0), dir.clone().normalize());

  // hex-packed wire bundle inside the casing radius
  const r = B.cutWireRadius;
  const spacing = r * 2.25;
  const offsets = [];
  for (const ring of B.cutWireRings) {
    if (ring === 0) { offsets.push([0, 0]); continue; }
    const n = ring * 6;
    for (let i = 0; i < n; i++) {
      const th = (i / n) * Math.PI * 2;
      offsets.push([Math.cos(th) * ring * spacing, Math.sin(th) * ring * spacing]);
    }
  }
  const wireGeo = new THREE.CylinderGeometry(r, r, len, 6, 1);
  const bundle = new THREE.InstancedMesh(wireGeo, MAT.wire, offsets.length);
  const m4 = new THREE.Matrix4();
  const up = new THREE.Vector3(0, 0, 1);
  const side = dir.clone().normalize().cross(up).normalize();
  for (let i = 0; i < offsets.length; i++) {
    const [ox, oy] = offsets[i];
    const p = mid.clone()
      .add(side.clone().multiplyScalar(ox))
      .add(up.clone().multiplyScalar(oy));
    m4.compose(p, quat, new THREE.Vector3(1, 1, 1));
    bundle.setMatrixAt(i, m4);
  }
  bundle.castShadow = true;
  bundle.instanceMatrix.needsUpdate = true;
  group.add(bundle);

  // cut faces: a ring of exposed casing thickness at each end
  for (const [p, flip] of [[a, 1], [c, -1]]) {
    const ring = new THREE.Mesh(
      new THREE.TorusGeometry(B.cableRadius * 0.86, B.cableRadius * 0.16, 8, 22), MAT.cutFace);
    ring.position.copy(p);
    ring.quaternion.copy(quat);
    ring.rotateX(Math.PI / 2);
    group.add(ring);
    const disc = new THREE.Mesh(
      new THREE.CircleGeometry(B.cableRadius * 0.82, 24), MAT.wireDark);
    disc.position.copy(p).add(dir.clone().normalize().multiplyScalar(0.05 * flip));
    disc.quaternion.copy(quat);
    disc.rotateX(-Math.PI / 2 * flip);
    group.add(disc);
  }
}

export function hangerStations() {
  const xs = [];
  const limit = B.towerX - B.hangerSpacing * 0.5;
  for (let x = -Math.floor(limit / B.hangerSpacing) * B.hangerSpacing;
       x <= limit; x += B.hangerSpacing) {
    if (Math.abs(x) < 1e-6 && false) continue;
    xs.push(x);
  }
  return xs;
}

function buildHangers(group, z) {
  const geo = new THREE.CylinderGeometry(B.hangerRadius, B.hangerRadius, 1, 8, 1);
  for (const x of hangerStations()) {
    const top = mainSpanCableY(x) - B.cableRadius * 0.4;
    const bot = B.deckY + 0.5;
    const len = top - bot;
    if (len <= B.hangerMinLen) continue;
    const m = new THREE.Mesh(geo, MAT.hanger);
    m.position.set(x, bot + len / 2, z);
    m.scale.y = len;
    m.castShadow = true;
    group.add(m);
    // socket where the hanger meets the deck
    put(group, box(0.9, 0.5, 0.9, MAT.saddle), x, B.deckY + 0.45, z);
  }
}

// --- deck --------------------------------------------------------------------
function buildDeck(group) {
  const L = B.deckEndX * 2;
  // road slab
  const slab = put(group, box(L, B.deckThickness, B.deckWidth, MAT.asphalt), 0, B.deckY, 0);
  slab.castShadow = false;

  // lane markings: centre dashes + two solid edge lines
  const half = B.deckWidth / 2;
  for (const z of [-half + 1.1, half - 1.1]) {
    put(group, box(L, 0.06, 0.28, MAT.line), 0, B.deckY + B.deckThickness / 2 + 0.03, z);
  }
  for (let x = -B.deckEndX; x < B.deckEndX; x += 9) {
    put(group, box(4.2, 0.06, 0.26, MAT.line), x, B.deckY + B.deckThickness / 2 + 0.03, 0);
  }

  // edge parapets
  for (const z of [-half, half]) {
    put(group, box(L, 1.0, 0.5, MAT.deckEdge), 0, B.deckY + 0.6, z);
  }

  // longitudinal edge girders under the deck
  for (const z of [-half + 0.9, half - 0.9]) {
    put(group, box(L, B.girderDepth, 1.0, MAT.girder),
        0, B.deckY - B.deckThickness / 2 - B.girderDepth / 2, z);
  }
  // a centre girder, so the underside reads as structure in the opening shot
  put(group, box(L, B.girderDepth * 0.8, 1.2, MAT.girder),
      0, B.deckY - B.deckThickness / 2 - B.girderDepth * 0.4, 0);

  // cross beams
  const cb = new THREE.BoxGeometry(0.7, B.girderDepth * 0.75, B.deckWidth - 0.6);
  for (let x = -B.deckEndX; x <= B.deckEndX; x += B.crossBeamEvery) {
    const m = new THREE.Mesh(cb, MAT.girder);
    m.position.set(x, B.deckY - B.deckThickness / 2 - B.girderDepth * 0.42, 0);
    m.castShadow = true; m.receiveShadow = true;
    group.add(m);
  }

  // outriggers reaching out to the hanger line, at each hanger station
  for (const x of hangerStations()) {
    for (const s of [-1, 1]) {
      put(group, box(0.7, 0.5, B.outriggerZ - half + 0.6, MAT.girder),
          x, B.deckY - 0.2, s * (half + (B.outriggerZ - half) / 2 - 0.3));
    }
  }
}

// --- towers ------------------------------------------------------------------
function buildTower(group, cx) {
  const segs = 5;
  const total = B.towerTopY - B.towerBaseY;
  for (const s of [-1, 1]) {
    const z = s * B.towerLegHalfGap;
    // stacked segments that narrow with height, so the tower tapers instead of
    // reading as a featureless slab
    for (let i = 0; i < segs; i++) {
      const y0 = B.towerBaseY + (total * i) / segs;
      const h = total / segs;
      const k = i / (segs - 1);
      const w = B.towerLegWidth * (1 - 0.26 * k);
      const d = B.towerLegDepth * (1 - 0.20 * k);
      put(group, box(w, h + 0.02, d, MAT.concrete), cx, y0 + h / 2, z);
      // shadow line between segments
      if (i < segs - 1) {
        put(group, box(w + 0.35, 0.35, d + 0.35, MAT.concreteDk), cx, y0 + h, z);
      }
    }
    // saddle on top, where the main cable passes over
    put(group, box(B.towerLegWidth + 1.2, 1.7, B.towerLegDepth + 1.6, MAT.saddle),
        cx, B.towerTopY + 0.85, z);
  }
  // cross braces between the legs
  const inner = B.towerLegHalfGap * 2 - B.towerLegDepth;
  for (const [y, h] of [[B.towerTopY - 3.4, 2.2], [B.deckY + 8.5, 2.0], [B.deckY - 11.0, 2.0]]) {
    put(group, box(B.towerLegWidth * 0.85, h, inner, MAT.concrete), cx, y, 0);
  }
  // foundation block / pier at the base
  put(group, box(B.towerLegWidth + 9, 5.0, B.towerLegHalfGap * 2 + 6, MAT.concreteDk),
      cx, B.towerBaseY + 2.5, 0);
}

// --- land ---------------------------------------------------------------------
// The anchorages must sit on solid ground, not in the water.
function buildLand(group, side) {
  const x0 = side * B.shoreX;
  const topY = -1.0;                 // land surface, just under deck level
  const botY = B.waterY - 34;        // well below the water plane: no floating edge
  const h = topY - botY;
  const cy = botY + h / 2;
  put(group, box(1700, h, 1700, MAT.land), x0 + side * 850, cy, 0);
  // darker bluff facing the water, and a sloped foreshore in front of it
  put(group, box(70, h, 1500, MAT.landDark), x0 + side * 26, cy - 0.4, 0);
  const slope = new THREE.Mesh(new THREE.CylinderGeometry(15, 15, 1400, 3, 1), MAT.cliff);
  slope.rotation.z = Math.PI / 2;
  slope.rotation.y = Math.PI / 2;
  slope.position.set(x0 - side * 8, topY - 11, 0);
  slope.castShadow = true; slope.receiveShadow = true;
  group.add(slope);
}

// --- anchorages --------------------------------------------------------------
function buildAnchorage(group, cx) {
  // A recessed chamber rather than a solid block: floor, back and two side
  // walls, open at the top and open towards the bridge. This is the reference's
  // own device -- take a face off a solid thing so the inside can be seen -- and
  // it is the only way the cable is visibly gripped rather than disappearing
  // into concrete. The open top lets a camera above look straight in.
  const side = cx < 0 ? 1 : -1;            // +x is the bridge side for the -x anchorage
  const Y = B.anchorY;                      // chamber centre, well below the deck

  put(group, box(30, 5, 36, MAT.concrete), cx, Y - 7.5, 0);              // floor
  put(group, box(8, 15, 36, MAT.concreteDk), cx - side * 11, Y + 2.5, 0); // back wall
  put(group, box(30, 15, 8, MAT.concrete), cx, Y + 2.5, -14);            // far side wall
  // The near side wall is cut away. The camera always sits on the +z side, and
  // a full wall there hid the chamber completely. Only a low lip is left, which
  // is the same move the reference makes: remove the near face of a solid thing
  // so its inside can be read.
  put(group, box(30, 4, 8, MAT.concrete), cx, Y - 5.5, 14);
  put(group, box(36, 5, 44, MAT.concreteDk), cx, Y - 12, 0);             // apron on the ground

  // The cable opens into separate strands that grip the concrete.
  const mouthX = cx + side * 15;
  const backX  = cx - side * 5;
  for (const cz of [-B.cableZ, B.cableZ]) {
    const rows = [[0, 0], [1.9, 0], [-1.9, 0], [0, 2.1], [0, -2.1],
                  [1.4, 1.5], [1.4, -1.5], [-1.4, 1.5], [-1.4, -1.5]];
    for (const [dy, dz] of rows) {
      const a  = new THREE.Vector3(mouthX, Y, cz);
      const c2 = new THREE.Vector3(backX, Y + dy, cz * 0.5 + dz);
      const dir = c2.clone().sub(a);
      const len = dir.length();
      const m = new THREE.Mesh(
        new THREE.CylinderGeometry(B.cableRadius * 0.24, B.cableRadius * 0.24, len, 7), MAT.wire);
      m.position.copy(a).add(c2).multiplyScalar(0.5);
      m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), dir.normalize());
      m.castShadow = true;
      group.add(m);
    }
    const plate = box(1.4, 8.0, 8.0, MAT.saddle);
    plate.position.set(backX - side * 1.0, Y, cz * 0.5);
    plate.castShadow = true;
    group.add(plate);
  }
}

// --- truck (the travelling detail the viewer follows) ------------------------
export function buildTruck() {
  const g = new THREE.Group();
  g.scale.setScalar(1.9);   // exaggerated so it still reads at phone size
  put(g, box(3.2, 2.0, 2.6, MAT.truck), 1.9, 1.6, 0);          // cab
  put(g, box(1.6, 1.1, 2.4, MAT.truckDark), 3.1, 2.6, 0);      // cab roof/window band
  put(g, box(7.4, 0.5, 2.7, MAT.truckDark), -1.4, 1.1, 0);     // flatbed
  put(g, box(6.8, 0.9, 0.22, MAT.truck), -1.4, 1.6, 1.35);     // side rails
  put(g, box(6.8, 0.9, 0.22, MAT.truck), -1.4, 1.6, -1.35);
  const wheel = new THREE.CylinderGeometry(0.62, 0.62, 0.5, 14);
  for (const [x, z] of [[2.4, 1.3], [2.4, -1.3], [-3.2, 1.3], [-3.2, -1.3], [-4.5, 1.3], [-4.5, -1.3]]) {
    const w = new THREE.Mesh(wheel, MAT.truckDark);
    w.rotation.x = Math.PI / 2;
    w.position.set(x, 0.62, z);
    w.castShadow = true;
    g.add(w);
  }
  return g;
}

// --- assemble ----------------------------------------------------------------
export function buildBridge() {
  const g = new THREE.Group();
  buildDeck(g);
  buildTower(g, -B.towerX);
  buildTower(g,  B.towerX);
  buildLand(g, -1);
  buildLand(g,  1);
  buildAnchorage(g, -B.anchorX);
  buildAnchorage(g,  B.anchorX);
  for (const z of [-B.cableZ, B.cableZ]) {
    buildMainCable(g, z, z > 0);   // near cable is cut open; far one stays whole
    buildHangers(g, z);
    // no bands inside the cut window, so the exposed bundle stays clean
    cableBands(g, hangerStations().filter((x) => x < B.cutX0 || x > B.cutX1),
               z, mainSpanCableY);
  }
  return g;
}

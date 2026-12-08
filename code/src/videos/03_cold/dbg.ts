// temporary: why does a gate fail at frame f? prints the camera, the subject and the box that blocks it
import * as THREE from 'three';
import {camAt, applyCam, oldF, charPts, ASPECT} from '../../engine/camera/camera';
import {stage, velocities} from '../../engine/core/staging';
import {SOLIDS} from './solids';
type Box = [number, number, number, number, number, number, string];
const inside = (p: THREE.Vector3, b: Box, m = 0.04) => p.x > b[0] - m && p.x < b[1] + m && p.y > b[2] - m && p.y < b[3] + m && p.z > b[4] - m && p.z < b[5] + m;
function segHits(a: THREE.Vector3, b: THREE.Vector3, bx: Box, tail = 0.05) {
  const d = b.clone().sub(a), L = d.length(); let t0 = 0, t1 = 1 - tail / Math.max(L, 1e-6);
  const A = [a.x, a.y, a.z], D = [d.x, d.y, d.z], lo = [bx[0], bx[2], bx[4]], hi = [bx[1], bx[3], bx[5]];
  for (let i = 0; i < 3; i++) { if (Math.abs(D[i]) < 1e-9) { if (A[i] < lo[i] || A[i] > hi[i]) return false; continue; }
    let u = (lo[i] - A[i]) / D[i], v = (hi[i] - A[i]) / D[i]; if (u > v) [u, v] = [v, u];
    t0 = Math.max(t0, u); t1 = Math.min(t1, v); if (t0 > t1) return false; }
  return true;
}
const cam = new THREE.PerspectiveCamera(40, ASPECT, 0.05, 80);
for (const fr of process.argv.slice(2).map(Number)) {
  const rt = fr / 30, f = oldF(rt), st = stage(f), vel = velocities(f, st), c = camAt(rt); applyCam(cam, c);
  console.log(`\nf${fr} key=${c.key} cam=(${c.p.x.toFixed(2)},${c.p.y.toFixed(2)},${c.p.z.toFixed(2)}) fov=${c.fov.toFixed(1)} anchor=(${c.anchor.x.toFixed(2)},${c.anchor.y.toFixed(2)},${c.anchor.z.toFixed(2)})`);
  for (const b of SOLIDS as Box[]) if (inside(c.p, b)) console.log('   CAMERA INSIDE', b[6], b.slice(0, 6).join(' '));
  st.people.forEach((p, i) => {
    const q = charPts(p, f, c.p, vel[i]);
    const hits: string[] = [];
    for (const [n, v] of [['eyes', q.eyes], ['chin', q.chin], ['top', q.top], ['cheekL', q.cheekL], ['cheekR', q.cheekR]] as [string, THREE.Vector3][])
      for (const b of SOLIDS as Box[]) if (!inside(new THREE.Vector3(p.p[0], 1.0, p.p[2]), b, 0.02) && segHits(c.p, v, b)) hits.push(`${n}->${b[6]}`);
    console.log(`   ${p.who} head=(${q.head.x.toFixed(2)},${q.head.y.toFixed(2)},${q.head.z.toFixed(2)}) d=${q.head.distanceTo(c.p).toFixed(2)} ${hits.length ? 'BLOCKED ' + hits.slice(0, 4).join(', ') : ''}`);
  });
}

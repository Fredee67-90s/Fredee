import * as THREE from 'three';
import {camAt, applyCam, ASPECT} from '../camera/camera';
const cam = new THREE.PerspectiveCamera(40, ASPECT, 0.05, 80);
const H = 1920, W = 1080;
// project a world point to px
const proj = (p: THREE.Vector3, c: THREE.PerspectiveCamera) => { const v = p.clone().project(c); return [v.x * W / 2, v.y * H / 2] as [number, number]; };
const N = 1624;
const pos: [number, number][] = [], key: string[] = [];
for (let f = 0; f < N; f++) {
  const c = camAt(f / 30); applyCam(cam, c);
  // track the camera's own aim: a point 10 m down the view axis, projected by the NEXT frame's camera,
  // is the standard way to see frame-to-frame image motion; here use the anchor, which is what the eye follows
  pos.push(proj(c.anchor, cam)); key.push(c.key);
}
let worst: [number, number, string][] = [];
const jit: number[] = [];
for (let f = 1; f < N - 1; f++) {
  const a = pos[f - 1], b = pos[f], d = pos[f + 1];
  const j = Math.hypot(d[0] - 2 * b[0] + a[0], d[1] - 2 * b[1] + a[1]);
  jit.push(j); worst.push([f, j, key[f]]);
}
const sorted = [...jit].sort((x, y) => x - y);
const rms = Math.sqrt(jit.reduce((s, x) => s + x * x, 0) / jit.length);
console.log('frame-to-frame image ACCELERATION of the subject anchor, px @1080x1920');
console.log('  rms', rms.toFixed(2), ' median', sorted[Math.floor(sorted.length / 2)].toFixed(2), ' p95', sorted[Math.floor(sorted.length * 0.95)].toFixed(2), ' max', sorted[sorted.length - 1].toFixed(2));
worst.sort((a, b) => b[1] - a[1]);
console.log('worst 15 frames:');
for (const [f, j, k] of worst.slice(0, 15)) console.log(`  f${f} (${(f / 30).toFixed(2)}s) ${j.toFixed(1)} px  key=${k}`);
// per-take rms
const byTake: Record<string, number[]> = {};
for (let f = 1; f < N - 1; f++) { const k = key[f].replace(/[0-9~].*$/, ''); (byTake[k] ??= []).push(jit[f - 1]); }
console.log('rms per take:');
for (const [k, v] of Object.entries(byTake)) console.log(`  ${k.padEnd(12)} ${Math.sqrt(v.reduce((s, x) => s + x * x, 0) / v.length).toFixed(2)}`);

// Assembles the scene and exposes a single deterministic entry point:
//   window.__renderFrame(frameIndex)
// Everything animated is derived from frameIndex alone -- no Math.random, no
// wall-clock time -- so any frame can be reproduced exactly.
import * as THREE from 'three';
import { RENDER, BRIDGE as B, PALETTE as P, LIGHT as L } from './config.js';
import { FILM as TEST } from './film.js';
import { buildBridge, buildTruck } from './bridge.js';
import { buildTraffic, animateTraffic, buildBoats, animateBoats,
         dressTowers, buildHills, buildClouds } from './detail.js';
import { makeSkyDome, makeWater, makeLights, focusKeyLight } from './world.js';
import { makeCameraPath } from './cameraPath.js';
import { installCaptionStyles, updateCaptions } from './captions.js';

const SS = RENDER.supersample;
const W = RENDER.width * SS;
const H = RENDER.height * SS;

const canvas = document.getElementById('c');
canvas.width = W; canvas.height = H;
canvas.style.width = RENDER.width + 'px';
canvas.style.height = RENDER.height + 'px';

const renderer = new THREE.WebGLRenderer({
  canvas, antialias: true, preserveDrawingBuffer: true, alpha: false,
});
renderer.setPixelRatio(1);
renderer.setSize(W, H, false);
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.NoToneMapping;   // reference shows no tonemapped look

const scene = new THREE.Scene();
const skyDome = makeSkyDome();
scene.add(skyDome);
scene.fog = new THREE.Fog(P.fog, L.fogNear, L.fogFar);

const lights = makeLights(scene);
const water = makeWater();
scene.add(water);
const bridge = buildBridge();
dressTowers(bridge);
scene.add(bridge);
scene.add(buildHills());
scene.add(buildClouds());

const traffic = buildTraffic();
scene.add(traffic);
const boats = buildBoats();
scene.add(boats);

const truck = buildTruck();
scene.add(truck);

const camera = new THREE.PerspectiveCamera(46, RENDER.width / RENDER.height, 0.5, 2000);
const path = makeCameraPath(TEST.camera);
const lookTarget = (t) => path.targetAt(t);

const capEl = installCaptionStyles();

function frameTime(i) { return i / RENDER.fps; }

window.__renderFrame = function (i) {
  const t = frameTime(i);
  path.apply(camera, t);
  skyDome.position.copy(camera.position);
  // centre the shadow map on what the camera is looking at
  focusKeyLight(lights.key, lookTarget(t));
  water.material.uniforms.uTime.value = t;
  truck.position.set(TEST.truck.startX + TEST.truck.speed * t, B.deckY + 0.4, TEST.truck.z ?? 0);
  truck.rotation.y = TEST.truck.facing ?? 0;
  animateTraffic(traffic, t);
  animateBoats(boats, t);
  updateCaptions(capEl, TEST.captions, t);
  renderer.render(scene, camera);
};

window.__meta = {
  width: RENDER.width, height: RENDER.height, fps: RENDER.fps,
  supersample: SS, duration: TEST.duration,
  frames: Math.round(TEST.duration * RENDER.fps),
  triangles: renderer.info.render.triangles,
};

// Development hook: render an arbitrary viewpoint, used to design the camera
// path against real frames rather than guesswork.
window.__survey = function (pos, target, fov) {
  camera.fov = fov; camera.updateProjectionMatrix();
  camera.position.set(pos[0], pos[1], pos[2]);
  camera.lookAt(new THREE.Vector3(target[0], target[1], target[2]));
  camera.updateMatrixWorld();
  skyDome.position.copy(camera.position);
  focusKeyLight(lights.key, new THREE.Vector3(target[0], target[1], target[2]));
  water.material.uniforms.uTime.value = 2.0;
  truck.position.set(-10, B.deckY + 0.4, 0);
  animateTraffic(traffic, 2.0);
  animateBoats(boats, 2.0);
  updateCaptions(capEl, [], 0);
  renderer.render(scene, camera);
};

window.__renderFrame(0);
window.__meta.triangles = renderer.info.render.triangles;
window.__ready = true;

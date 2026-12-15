// Sky, water and lighting. All procedural -- no image assets.
import * as THREE from 'three';
import { BRIDGE as B, PALETTE as P, LIGHT as L } from './config.js';


// Sky dome.
//
// An equirectangular background texture was tried first and abandoned. Its
// azimuth seam produced a hard-edged slab across the sky where the sampler
// returned the gradient's average instead of the right elevation -- two flat
// regions about 35 levels of blue apart. Disabling mipmaps did not clear it.
// A dome whose colour is computed from the view direction has no texture to
// sample, so the failure cannot occur. It is drawn first with depth test off,
// so it sits behind everything regardless of its radius.
export function makeSkyDome() {
  const geo = new THREE.SphereGeometry(900, 32, 20);
  const mat = new THREE.ShaderMaterial({
    side: THREE.BackSide,
    depthTest: false,
    depthWrite: false,
    fog: false,
    uniforms: {
      uTop:    { value: new THREE.Color(P.skyTop) },
      uMid:    { value: new THREE.Color(P.skyBottom) },
      uBottom: { value: new THREE.Color(P.fog) },
    },
    vertexShader: `
      varying vec3 vDir;
      void main() {
        vDir = normalize(position);
        gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
      }`,
    fragmentShader: `
      precision highp float;
      uniform vec3 uTop, uMid, uBottom;
      varying vec3 vDir;
      void main() {
        float h = normalize(vDir).y;
        vec3 c = (h >= 0.0)
          ? mix(uMid, uTop, pow(clamp(h, 0.0, 1.0), 0.72))
          : mix(uMid, uBottom, pow(clamp(-h, 0.0, 1.0), 0.45));
        gl_FragColor = vec4(c, 1.0);
      }`,
  });
  const m = new THREE.Mesh(geo, mat);
  m.renderOrder = -1000;
  m.frustumCulled = false;
  return m;
}

// Water: flat plane, procedural ripples and glints in the fragment shader.
// Animated purely from the uTime uniform, so a given frame is reproducible.
export function makeWater() {
  const geo = new THREE.PlaneGeometry(2600, 2600, 1, 1);
  geo.rotateX(-Math.PI / 2);
  const mat = new THREE.ShaderMaterial({
    uniforms: {
      uTime:  { value: 0 },
      uBase:  { value: new THREE.Color(P.water) },
      uGlint: { value: new THREE.Color(P.waterGlint) },
      uFogColor: { value: new THREE.Color(P.fog) },
      uFogNear: { value: L.fogNear },
      uFogFar:  { value: L.fogFar },
    },
    vertexShader: `
      varying vec3 vWorld;
      varying float vDepth;
      void main() {
        vec4 wp = modelMatrix * vec4(position, 1.0);
        vWorld = wp.xyz;
        vec4 mv = viewMatrix * wp;
        vDepth = -mv.z;
        gl_Position = projectionMatrix * mv;
      }`,
    fragmentShader: `
      precision highp float;
      uniform float uTime; uniform vec3 uBase, uGlint, uFogColor;
      uniform float uFogNear, uFogFar;
      varying vec3 vWorld; varying float vDepth;
      float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
      float noise(vec2 p){
        vec2 i = floor(p), f = fract(p);
        f = f * f * (3.0 - 2.0 * f);
        return mix(mix(hash(i), hash(i + vec2(1,0)), f.x),
                   mix(hash(i + vec2(0,1)), hash(i + vec2(1,1)), f.x), f.y);
      }
      float fbm(vec2 p){
        float v = 0.0, a = 0.5;
        for (int i = 0; i < 5; i++) { v += noise(p) * a; p *= 2.02; a *= 0.5; }
        return v;
      }
      void main() {
        vec2 uv = vWorld.xz * 0.055;
        float w = fbm(uv + vec2(uTime * 0.16, uTime * 0.07));
        float w2 = fbm(uv * 2.7 - vec2(uTime * 0.21, 0.0));
        vec3 col = mix(uBase * 0.84, uBase * 1.16, w);
        float glint = smoothstep(0.70, 0.95, w2 * 0.65 + w * 0.45);
        col = mix(col, uGlint, glint * 0.5);
        float f = smoothstep(uFogNear, uFogFar, vDepth);
        gl_FragColor = vec4(mix(col, uFogColor, f), 1.0);
      }`,
  });
  const m = new THREE.Mesh(geo, mat);
  m.position.y = B.waterY;
  m.receiveShadow = false;
  return m;
}

const LIGHT_DIR = LIGHT_KEYDIR();
function LIGHT_KEYDIR() { return L.keyDir; }

export function makeLights(scene) {
  const hemi = new THREE.HemisphereLight(L.hemiSky, L.hemiGround, L.hemiIntensity);
  scene.add(hemi);

  const amb = new THREE.AmbientLight(L.ambient, L.ambientIntensity);
  scene.add(amb);

  const key = new THREE.DirectionalLight(L.keyColor, L.keyIntensity);
  const d = L.keyDir;
  key.position.set(d[0] * 180, d[1] * 180, d[2] * 180);
  key.castShadow = true;
  key.shadow.mapSize.set(L.shadowMapSize, L.shadowMapSize);
  // A tight shadow frustum that follows the look target (see focusKeyLight)
  // rather than a wide one fixed at the origin. At 300 units across 2048 texels
  // the shadow edges were visibly stepped; 190 across 4096 is about 7x finer.
  const s = L.shadowRadius;
  key.shadow.camera.left = -s; key.shadow.camera.right = s;
  key.shadow.camera.top = s;   key.shadow.camera.bottom = -s;
  key.shadow.camera.near = 20; key.shadow.camera.far = 620;
  key.shadow.bias = -0.0012;
  key.shadow.normalBias = 0.05;
  scene.add(key);
  scene.add(key.target);

  // Bounce light from the water: lifts the deck underside without casting
  // shadows, so it reads as indirect light rather than a second sun.
  const bounce = new THREE.DirectionalLight(L.bounceColor, L.bounceIntensity);
  const bd = L.bounceDir;
  bounce.position.set(bd[0] * 180, bd[1] * 180, bd[2] * 180);
  bounce.castShadow = false;
  scene.add(bounce);
  scene.add(bounce.target);

  // Rim light, also shadowless, to separate silhouettes from the sky.
  const rim = new THREE.DirectionalLight(L.rimColor, L.rimIntensity);
  const rd = L.rimDir;
  rim.position.set(rd[0] * 180, rd[1] * 180, rd[2] * 180);
  rim.castShadow = false;
  scene.add(rim);
  scene.add(rim.target);

  return { hemi, amb, key, bounce, rim };
}

// Keeps the shadow map centred on whatever the camera is looking at, so its
// limited resolution is spent where it shows.
export function focusKeyLight(key, target) {
  const d = LIGHT_DIR;
  key.target.position.copy(target);
  key.target.updateMatrixWorld();
  key.position.set(target.x + d[0] * 260, target.y + d[1] * 260, target.z + d[2] * 260);
  key.updateMatrixWorld();
  key.shadow.camera.updateProjectionMatrix();
}

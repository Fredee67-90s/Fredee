// Camera path: smooth, continuously eased, never fully stopping -- matching the
// reference, which contains no cuts and whose motion never reaches zero.
import * as THREE from 'three';


export function makeCameraPath(keys) {
  const times = keys.map((k) => k.t);
  const posPts = keys.map((k) => new THREE.Vector3(...k.pos));
  const tgtPts = keys.map((k) => new THREE.Vector3(...k.target));
  const fovs = keys.map((k) => (k.fov === undefined ? 46 : k.fov));
  const posCurve = new THREE.CatmullRomCurve3(posPts, false, 'centripetal', 0.5);
  const tgtCurve = new THREE.CatmullRomCurve3(tgtPts, false, 'centripetal', 0.5);

  // Map wall-clock time to curve parameter.
  //
  // This is deliberately LINEAR within each segment. Easing inside each segment
  // drives velocity to zero at every keyframe, which measured as a dead stop at
  // each knot -- the reference never stops moving (its motion energy floor is
  // 1.64/255 across all 31.4s). Catmull-Rom is already C1 continuous, so a
  // linear time map gives continuous velocity through the knots; the shape of
  // the speed curve is controlled by keyframe spacing instead.
  function u(t) {
    const last = times.length - 1;
    if (t <= times[0]) return 0;
    if (t >= times[last]) return 1;
    let i = 0;
    while (i < last && t > times[i + 1]) i++;
    const local = (t - times[i]) / (times[i + 1] - times[i]);
    return (i + local) / last;
  }

  return {
    targetAt(t) { return tgtCurve.getPoint(u(t)); },
    apply(camera, t) {
      const uu = u(t);
      camera.position.copy(posCurve.getPoint(uu));
      camera.lookAt(tgtCurve.getPoint(uu));
      // field of view eased between keyframes alongside position
      const last = times.length - 1;
      const f = uu * last;
      const i = Math.min(last - 1, Math.floor(f));
      const local = Math.min(1, Math.max(0, f - i));
      camera.fov = fovs[i] + (fovs[i + 1] - fovs[i]) * local;
      camera.updateProjectionMatrix();
      camera.updateMatrixWorld();
    },
  };
}

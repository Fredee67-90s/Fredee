// STORY set for "There Is No Such Thing As Cold": a 1930s kitchen built by hand, and its hero -
// a Monitor-Top refrigerator. That fridge is the right machine for this script: its condenser and
// compressor sit in a drum ON TOP of the cabinet instead of hidden behind it, so the moment the
// narration says the heat leaves, the part doing it is already on screen.
// Built the kit way: flat toon bodies, unlit canvas-painted faces, dark ink outlines from the post chain.
import React, {useMemo} from 'react';
import * as THREE from 'three';
import type {Tod} from '../../engine/look/look';
import {lookToon} from '../../engine/look/look';
import {useMats, type Mats} from '../../engine/kits/grocery/store';
import {drawTin} from '../../engine/look/draw';
import {drawCutaway, drawDial, drawHeat} from './props';
import type {Stage} from './stage';
import {FRIDGE, CHART} from './stage';

export const AUDIO: {voice: string | null; bed: string | null} = {voice: 'voice_cold.wav', bed: null};

const box = new THREE.BoxGeometry(1, 1, 1);
const plane = new THREE.PlaneGeometry(1, 1);
const cyl = new THREE.CylinderGeometry(0.5, 0.5, 1, 18);
const unlit = (t: THREE.Texture) => new THREE.MeshBasicMaterial({map: t});

const usePropMats = () => useMemo(() => ({
  // the chart has five faces: one per leg of the circuit, plus a dark one for the shots that are not on it
  chart: [-1, 0, 1, 2, 3].map((i) => unlit(drawCutaway(i))),
  dial: unlit(drawDial('-12')),
  heat: new THREE.MeshBasicMaterial({map: drawHeat(), transparent: true, depthWrite: false}),
  enamel: lookToon({color: '#f3efe4'}),            // the fridge's white enamel cabinet
  enamelD: lookToon({color: '#ded8c8'}),           // its shaded inner face
  drum: lookToon({color: '#3b3640'}),              // the condenser drum: dark, so the heat waves read against it
  cold: lookToon({color: '#cfe2e0'}),              // the lining inside the cold box
  milk: lookToon({color: '#93aaa6'}),               // milk-glass. Anything lighter lands in the top band of the toon ramp and clips to a blank white column
  cap: lookToon({color: '#c4452f'}),
  lino: lookToon({color: '#b7472f'}),
  // pressed tin, the right ceiling for a 1930s kitchen - and it stops the wide shots looking over the set wall into sky
  ceil: (() => { const t = drawTin(); t.repeat.set(5, 4.5); return lookToon({map: t}); })(),
}), []);

type P = {d: {m: Mats; q: ReturnType<typeof usePropMats>}; f: number; st: Stage; cam: THREE.Vector3; vel: (THREE.Vector3 | null)[]; tod: Tod};
export const useSetData = () => { const m = useMats(), q = usePropMats(); return {m, q}; };

const M: React.FC<{m: THREE.Material; p: [number, number, number]; s: [number, number, number]; r?: [number, number, number]}> =
  ({m, p, s, r}) => <mesh geometry={box} material={m} position={p} scale={s} rotation={r} />;
const C: React.FC<{m: THREE.Material; p: [number, number, number]; r?: number; h?: number; rot?: [number, number, number]}> =
  ({m, p, r = 0.1, h = 0.2, rot}) => <mesh geometry={cyl} material={m} position={p} scale={[r * 2, h, r * 2]} rotation={rot} />;

/** the Monitor Top: cabinet on short legs, one door, and the condenser drum standing on the lid */
const Fridge: React.FC<{q: ReturnType<typeof usePropMats>; m: Mats; open: number; heat: number; f: number}> = ({q, m, open, heat, f}) => {
  const [x, , z] = FRIDGE;
  const ang = -open * 1.95;                        // hinged on the left jamb, swinging toward the camera
  return (
    <group position={[x, 0, z]}>
      {[-0.24, 0.24].map((dx) => [-0.2, 0.2].map((dz) => <C key={`${dx}${dz}`} m={m.iron} p={[dx, 0.06, dz]} r={0.028} h={0.12} />))}
      {/* cabinet: a shell, so that with the door open the camera sees a lined box rather than a solid lump */}
      <M m={q.enamel} p={[0, 0.63, -0.25]} s={[0.62, 1.02, 0.04]} />
      <M m={q.enamel} p={[-0.29, 0.63, 0]} s={[0.04, 1.02, 0.54]} />
      <M m={q.enamel} p={[0.29, 0.63, 0]} s={[0.04, 1.02, 0.54]} />
      <M m={q.enamel} p={[0, 1.12, 0]} s={[0.66, 0.06, 0.58]} />
      <M m={q.enamel} p={[0, 0.14, 0]} s={[0.66, 0.06, 0.58]} />
      <M m={q.cold} p={[0, 0.63, -0.22]} s={[0.54, 0.94, 0.02]} />
      {/* shelves and what is on them - the things the heat is being taken out of */}
      {[0.45, 0.78].map((y) => <M key={y} m={m.chrome} p={[0, y, -0.02]} s={[0.5, 0.015, 0.44]} />)}
      <C m={q.milk} p={[-0.13, 0.9, -0.04]} r={0.05} h={0.22} />
      <C m={q.cap} p={[-0.13, 1.03, -0.04]} r={0.026} h={0.045} />
      <M m={m.red} p={[0.1, 0.84, -0.04]} s={[0.16, 0.1, 0.14]} />
      <M m={m.green} p={[0.08, 0.51, -0.02]} s={[0.2, 0.1, 0.16]} />
      {/* the door, hinged at the left jamb */}
      <group position={[-0.31, 0.63, 0.27]} rotation={[0, ang, 0]}>
        <M m={q.enamel} p={[0.31, 0, 0]} s={[0.62, 1.02, 0.05]} />
        <M m={q.enamelD} p={[0.31, 0, -0.03]} s={[0.54, 0.94, 0.01]} />
        <M m={m.chrome} p={[0.56, 0, 0.04]} s={[0.035, 0.16, 0.035]} />
        {/* the maker's badge: without it the door is a blank white rectangle and every CU on it reads as nothing */}
        <C m={m.iron} p={[0.31, 0.26, 0.032]} r={0.078} h={0.012} rot={[Math.PI / 2, 0, 0]} />
        <C m={m.chrome} p={[0.31, 0.26, 0.039]} r={0.058} h={0.012} rot={[Math.PI / 2, 0, 0]} />
        <C m={m.iron} p={[0.31, 0.26, 0.046]} r={0.022} h={0.012} rot={[Math.PI / 2, 0, 0]} />
      </group>
      {/* the drum on the lid: compressor and condenser, the bit that gets rid of the heat */}
      {/* the gauge stands on the lid, clear of the door, so it is still there when the door is open */}
      <mesh geometry={plane} material={q.dial} position={[0.3, 1.28, 0.13]} rotation={[-0.12, 0, 0]} scale={[0.19, 0.19, 1]} />
      <M m={m.iron} p={[0.3, 1.17, 0.13]} s={[0.21, 0.03, 0.03]} />
      <C m={q.drum} p={[0, 1.27, 0]} r={0.235} h={0.26} />
      {[1.17, 1.27, 1.37].map((y) => <C key={y} m={m.iron} p={[0, y, 0]} r={0.255} h={0.02} />)}
      <C m={m.iron} p={[0, 1.41, 0]} r={0.08} h={0.04} />
      {/* the pipe run down the back */}
      {[-0.16, 0, 0.16].map((dx) => <C key={dx} m={m.iron} p={[dx, 0.66, -0.3]} r={0.018} h={0.9} />)}
      {/* heat coming off the drum - the whole point of the last third of the film */}
      {heat > 0.01 && [0, 1].map((i) => (
        <mesh key={i} geometry={plane} material={q.heat} position={[i ? 0.22 : -0.22, 1.72 + ((f / 30 + i * 0.5) % 1) * 0.22, 0.02]}
          scale={[0.34, 0.5 + ((f / 30 + i * 0.5) % 1) * 0.1, 1]} />
      ))}
    </group>
  );
};

export const SetBefore: React.FC<P> = ({d, f, st}) => {
  const {m, q} = d;
  return (<>
    {/* ---- the room: three walls and an open fourth side for the camera ---- */}
    <mesh geometry={plane} material={m.floor} position={[0, 0, 0]} rotation={[-Math.PI / 2, 0, 0]} scale={[5.5, 5, 1]} />
    <mesh geometry={plane} material={m.wall} position={[0, 1.5, -2.45]} scale={[5.5, 3.0, 1]} />
    <mesh geometry={plane} material={m.wall} position={[-2.65, 1.5, 0]} rotation={[0, Math.PI / 2, 0]} scale={[5, 3.0, 1]} />
    <mesh geometry={plane} material={m.wall} position={[2.65, 1.5, 0]} rotation={[0, -Math.PI / 2, 0]} scale={[5, 3.0, 1]} />
    <mesh geometry={plane} material={q.ceil} position={[0, 3.0, -0.2]} rotation={[Math.PI / 2, 0, 0]} scale={[5.5, 5, 1]} />
    <M m={q.lino} p={[0, 0.9, -2.44]} s={[5.5, 0.06, 0.02]} />
    {[[-2.63, 0, Math.PI / 2], [2.63, 0, -Math.PI / 2]].map(([px, , ry], i) =>
      <M key={i} m={q.lino} p={[px as number, 0.9, 0]} s={[0.02, 0.06, 5]} />)}

    {/* window on the back wall, between the fridge and the chart */}
    <M m={m.woodFrame} p={[0.05, 1.62, -2.42]} s={[0.92, 0.78, 0.06]} />
    <mesh geometry={plane} material={m.glass} position={[0.05, 1.62, -2.38]} scale={[0.8, 0.66, 1]} />
    <M m={m.woodFrame} p={[0.05, 1.62, -2.37]} s={[0.04, 0.66, 0.02]} />

    {/* ---- the hero ---- */}
    <Fridge q={q} m={m} open={st.door} heat={st.heat} f={f} />

    {/* the wall chart: the refrigerant's round trip, lit one leg at a time */}
    <group position={CHART}>
      <M m={m.woodD} p={[0, 0, -0.03]} s={[0.92, 0.70, 0.05]} />
      <mesh geometry={plane} material={q.chart[st.chart + 1]} position={[0, 0, 0.005]} scale={[0.86, 0.645, 1]} />
    </group>

    {/* ---- dressing: the stove that makes the heat, the counter, the table ---- */}
    <group position={[2.02, 0, -2.05]}>
      <M m={m.counter} p={[0, 0.46, 0]} s={[1.0, 0.92, 0.66]} />
      <M m={m.iron} p={[0, 0.93, 0]} s={[1.02, 0.03, 0.68]} />
      {[[-0.24, -0.16], [0.24, -0.16], [-0.24, 0.16], [0.24, 0.16]].map(([dx, dz], i) =>
        <C key={i} m={m.iron} p={[dx, 0.955, dz]} r={0.1} h={0.02} />)}
      <C m={m.red} p={[0, 1.03, -0.16]} r={0.135} h={0.17} />
      <C m={m.red} p={[0, 1.14, -0.16]} r={0.095} h={0.06} />
      <C m={m.chrome} p={[0, 1.185, -0.16]} r={0.032} h={0.035} />
      <C m={m.chrome} p={[0.15, 1.10, -0.16]} r={0.026} h={0.17} rot={[0, 0, Math.PI / 3.4]} />
      <C m={m.iron} p={[0, 1.22, -0.16]} r={0.012} h={0.16} rot={[Math.PI / 2, 0, 0]} />
    </group>
    <M m={m.counter} p={[-2.15, 0.45, -0.58]} s={[0.8, 0.9, 1.85]} />
    <M m={m.counterTop} p={[-2.15, 0.91, -0.58]} s={[0.82, 0.04, 1.87]} />
    <M m={m.chrome} p={[-2.1, 0.9, -0.58]} s={[0.46, 0.03, 0.62]} />
    <group position={[1.05, 0, 0.92]}>
      <M m={m.wood} p={[0, 0.72, 0]} s={[1.2, 0.05, 1.15]} />
      {[[-0.5, -0.47], [0.5, -0.47], [-0.5, 0.47], [0.5, 0.47]].map(([dx, dz], i) =>
        <C key={i} m={m.woodD} p={[dx, 0.36, dz]} r={0.035} h={0.72} />)}
    </group>
    {/* pendant over the table */}
    <C m={m.iron} p={[1.05, 2.3, 0.92]} r={0.012} h={0.5} />
    <mesh geometry={cyl} material={m.shade} position={[1.05, 2.0, 0.92]} scale={[0.46, 0.22, 0.46]} />
    <C m={m.lamp} p={[1.05, 1.92, 0.92]} r={0.07} h={0.06} />
  </>);
};

export const SetAfter: React.FC<P> = () => null;

// STORY set for "The Nine": the grocery kit + the downtown block, plus the story's own price cards,
// the sidewalk dress rack, the three nine-ending signs and the chain's round-number board.
// Every new prop is built the kit way: flat toon bodies, unlit canvas-painted faces, dark ink outlines from the post chain.
import React, {useMemo} from 'react';
import * as THREE from 'three';
import type {Tod} from '../../engine/look/look';
import {lookToon} from '../../engine/look/look';
import {useMats, Set, type Mats} from '../../engine/kits/grocery/store';
import {Town, StreetClock} from '../../engine/kits/downtown/town';
import {Car, ThingsView} from '../../engine/kits/downtown/street';
import {W} from '../../engine/core/clock';
import {SHOT_START as S} from './timeline';
import {drawPrice, drawBoard, drawTagS, drawNewspaper} from './props';
import type {Stage} from './stage';
import {TAG, CARD, NEWS, T34, T39, T44, SIGN1, SIGN2, SIGN3, WIN} from './stage';

export const AUDIO: {voice: string | null; bed: string | null} = {voice: 'voice.wav', bed: null};

const box = new THREE.BoxGeometry(1, 1, 1), plane = new THREE.PlaneGeometry(1, 1), cyl = new THREE.CylinderGeometry(0.5, 0.5, 1, 14);
const unlit = (t: THREE.Texture) => new THREE.MeshBasicMaterial({map: t});

const usePropMats = () => useMemo(() => ({
  tag399: unlit(drawPrice('3', '99', {label: 'PEACHES'})),            // the hero shelf card
  cardRound: unlit(drawPrice('1', '', {label: 'COFFEE', band: '#2f6f73'})),   // over the till, before
  cardNine: unlit(drawPrice('', '99c', {label: 'COFFEE', band: '#b2391f'})),  // over the till, after "dropped"
  news: unlit(drawNewspaper()),
  t34: unlit(drawTagS('34')), t39: unlit(drawTagS('39')), t44: unlit(drawTagS('44')),
  sign1: unlit(drawBoard([['EVERYTHING', 1], ['99c', 1.9, '#f2b234']], {bg: '#27493f'})),
  sign2: unlit(drawBoard([['LUNCH', 1], ['39c', 1.9, '#f2b234']], {bg: '#b2391f'})),
  sign3: unlit(drawBoard([['GASOLINE', 1], ['15 9/10c', 1.5, '#f2b234']], {bg: '#2a5f9a'})),
  win: unlit(drawBoard([['ONE FAIR PRICE', 1], ['20  30  40', 1.6, '#f6e7b4'], ['NO COUPONS', 0.8]], {bg: '#3d4a66', h: 320})),
  wood: lookToon({color: '#7a3b22'}), iron: lookToon({color: '#2e2a33'}),
  cream: lookToon({color: '#f4ead6'}), barrel: lookToon({color: '#b8864e'}),
  dress: [lookToon({color: '#2f6f73'}), lookToon({color: '#d0532f'}), lookToon({color: '#3d4a66'})],
}), []);
type Props = ReturnType<typeof usePropMats>;

const M: React.FC<{m: THREE.Material; g?: THREE.BufferGeometry; p: [number, number, number]; s: [number, number, number]; r?: [number, number, number]; sh?: boolean}> =
  ({m, g = box, p, s, r = [0, 0, 0], sh = true}) => <mesh geometry={g} material={m} position={p} scale={s} rotation={r} castShadow={sh} receiveShadow={sh} />;

/** a flat sign face on a post, facing +z (the camera side of the near sidewalk) */
const PostSign: React.FC<{q: Props; m: THREE.Material; p: [number, number, number]; w: number; h: number; tilt?: number}> = ({q, m, p, w, h, tilt = 0}) => (
  <group position={p} rotation={[0, 0, tilt]}>
    <M m={q.iron} g={cyl} p={[0, (p[1] - h / 2) / 2 - p[1], -0.04]} s={[0.05, p[1] - h / 2, 0.05]} />
    <M m={q.wood} p={[0, 0, -0.03]} s={[w + 0.07, h + 0.07, 0.05]} />
    <mesh geometry={plane} material={m} position={[0, 0, 0.005]} scale={[w, h, 1]} />
  </group>
);

export const useSetData = () => { const m = useMats(), q = usePropMats(); return {m, q}; };
type P = {d: ReturnType<typeof useSetData>; f: number; st: Stage; cam: THREE.Vector3; vel: (THREE.Vector3 | null)[]; tod: Tod};

export const SetBefore: React.FC<P> = ({d, f, st, tod}) => {
  const {m, q} = d;
  const nine = f >= S.myth + W('myth', 'ninety-nine');             // the card over the till drops a penny ON the number (it is only on screen from "Prices", so flipping on "dropped" is too quick to read)
  const lean = Math.max(0, Math.min(1, (f - S.karma) / 240)) * 0.22; // the chain's board leans over as the year goes
  return (<>
    <Set m={m} f={f} /><Town tod={tod} /><StreetClock hours={st.clock} />
    {st.cars.map((c, i) => <Car key={i} c={c} />)}
    <ThingsView t={st.things} f={f} cam={new THREE.Vector3(0, 1.5, 6)} />

    {/* ---- hero shelf card: a wire arm off the left gondola, card facing the aisle ---- */}
    <group position={TAG}>
      <M m={q.iron} g={cyl} p={[-0.1, 0, -0.07]} s={[0.014, 0.22, 0.014]} r={[0, 0, Math.PI / 2]} sh={false} />
      <M m={q.cream} p={[0, 0, -0.012]} s={[0.33, 0.25, 0.025]} />
      <mesh geometry={plane} material={q.tag399} position={[0, 0, 0.006]} scale={[0.31, 0.23, 1]} />
    </group>

    {/* ---- the card hanging over the till: 1.00 until the price "dropped", then 99c ---- */}
    <group position={CARD}>
      {[-0.13, 0.13].map((x) => <M key={x} m={q.iron} g={cyl} p={[x, 0.9, 0]} s={[0.01, 1.8, 0.01]} sh={false} />)}
      <M m={q.cream} p={[0, 0, 0]} s={[0.42, 0.32, 0.025]} />
      <mesh geometry={plane} material={nine ? q.cardNine : q.cardRound} position={[0, 0, 0.014]} scale={[0.4, 0.3, 1]} />
      <mesh geometry={plane} material={nine ? q.cardNine : q.cardRound} position={[0, 0, -0.014]} rotation={[0, Math.PI, 0]} scale={[0.4, 0.3, 1]} />
    </group>

    {/* ---- the 1880s newspaper, spread on a flour barrel in the side aisle ---- */}
    <group position={[NEWS[0], 0, NEWS[2]]}>
      <M m={q.barrel} g={cyl} p={[0, 0.35, 0]} s={[0.58, 0.7, 0.58]} />
      <M m={q.iron} g={cyl} p={[0, 0.17, 0]} s={[0.6, 0.05, 0.6]} sh={false} /><M m={q.iron} g={cyl} p={[0, 0.55, 0]} s={[0.6, 0.05, 0.6]} sh={false} />
      {/* flat on the barrel head, not a card stood up through it: barrel top is y 0.70 (centre 0.35 + half
          of height 0.7), so the sheet lies at 0.735 with a 0.12 rad tilt, and 0.36 x 0.45 keeps its corners
          inside the 0.29 m rim instead of hanging in the air */}
      <mesh geometry={plane} material={q.news} position={[0, NEWS[1] - 0.04, 0.01]} rotation={[-Math.PI / 2 + 0.12, 0, 0.1]} scale={[0.36, 0.45, 1]} />
    </group>

    {/* ---- the sidewalk dress rack: three dresses, three tags ---- */}
    <group>
      {[5.7, 8.1].map((x) => <M key={x} m={q.iron} g={cyl} p={[x, 0.7, 4.78]} s={[0.05, 1.4, 0.05]} />)}
      <M m={q.iron} g={cyl} p={[6.9, 1.37, 4.78]} s={[0.04, 2.4, 0.04]} r={[0, 0, Math.PI / 2]} />
      {[T34, T39, T44].map((t, i) => <group key={i}>
        <M m={q.dress[i]} p={[t[0], 0.9, 4.84]} s={[0.46 + i * 0.03, 0.72, 0.05]} />
        <M m={q.dress[i]} p={[t[0], 1.28, 4.84]} s={[0.3, 0.16, 0.05]} />
        <M m={q.iron} g={cyl} p={[t[0], 1.33, 4.8]} s={[0.012, 0.14, 0.012]} sh={false} />
        <M m={q.cream} p={[t[0], t[1], t[2] - 0.012]} s={[0.24, 0.19, 0.02]} />
        <mesh geometry={plane} material={[q.t34, q.t39, q.t44][i]} position={[t[0], t[1], t[2]]} scale={[0.22, 0.17, 1]} />
      </group>)}
    </group>

    {/* ---- the nine went everywhere: a shop board, a diner menu, a gas sign ---- */}
    <PostSign q={q} m={q.sign1} p={SIGN1} w={0.6} h={0.46} />
    <PostSign q={q} m={q.sign2} p={SIGN2} w={0.56} h={0.44} />
    <PostSign q={q} m={q.sign3} p={SIGN3} w={0.58} h={0.46} />
    {/* ---- the chain: round numbers, no coupons - and a board that leans over by the end of the year ---- */}
    <PostSign q={q} m={q.win} p={WIN} w={0.86} h={0.56} tilt={lean} />
  </>);
};
export const SetAfter: React.FC<P> = () => null;

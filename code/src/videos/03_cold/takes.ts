// STORY camera for "There Is No Such Thing As Cold": 14 takes / 53.8 s = ASL 3.8 s (03_CAMERA_GRAMMAR.md
// wants 3.4-5.0). The film never leaves one room, so the cuts cannot be location changes - every cut here
// falls on a turn in the explanation instead, and inside a take the camera always travels to the next
// thing and LANDS ON the narrated word (lead = dur, so the move finishes exactly as the word is said).
import {K, type Take, type Kick, type Whip, type Flash, type Props} from '../../engine/camera/takes_api';
import {T} from '../../engine/core/clock';
import {SHOT_REAL as R} from './timeline';
import {FRIDGE, DRUM, BADGE, INSIDE, CHART, DIAL, KETTLE, MILK} from './stage';

/** set props the camera can frame (centre + radius), kept in step with set.tsx */
export const PROPS: Props = {
  fridge: [FRIDGE, 0.45], drum: [DRUM, 0.27], badge: [BADGE, 0.11], inside: [INSIDE, 0.30],
  chart: [CHART, 0.46], dial: [DIAL, 0.13], kettle: [KETTLE, 0.18], milk: [MILK, 0.15],
};

export const TAKES: Take[] = [
  // ---- the claim ----
  {name: 'hook', why: 'open on the machine itself, then pull back so the room can disagree with the sentence', keys: [
    K(R.hook, 'prop:drum', 'CU', 12, 3, 40, {push: 1.12, why: 'open on the drum on top - the strangest shape in the room, and the part the whole film is about. Low elevation (3, not 14) so it is seen against the WALL: look down on it and the background is the white cabinet lid, i.e. nothing'}),
    K(T('hook', 'such'), ['prop:fridge', 'woman'], 'FS', -14, 8, 48, {move: 'pullpush', lead: 0.8, dur: 0.8, push: 1.04, why: 'lands on "no such thing" with the whole cabinet in frame'})]},
  // ---- heat is the only thing there is ----
  {name: 'heat', why: 'cut to the thing in the room that IS making heat - the stove - then back to the cold box', keys: [
    K(R.heat, 'prop:kettle', 'MCU', 24, 10, 42, {push: 1.06, why: 'a kettle is heat you can see; the fridge is only the absence of it'}),
    K(T('heat', 'Cold'), 'prop:fridge', 'MS', -8, 8, 44, {move: 'dolly', lead: 1.6, dur: 1.6, push: 1.05, why: 'the word "Cold" arrives on the cabinet, not on the stove. 1.6 s, not 0.7: it is 3 m from the stove to the fridge, and at 0.7 s the shake meter read 6.4 px - a visible jolt. Starting on "it has not reached" also means the camera is travelling to the place heat has not reached WHILE that is said, and lands as it is named'})]},
  // ---- the job ----
  {name: 'job', why: 'she opens it on the word, and the camera goes in with the door', keys: [
    K(R.job, ['woman', 'prop:fridge'], 'FS', -12, 6, 48, {push: 1.05}),
    K(T('job', 'heat'), 'prop:inside', 'MS', -4, 10, 44, {move: 'dolly', lead: 0.75, dur: 0.75, push: 1.06, why: 'inside the box ON "heat" - the thing being looked for'}),
    K(T('job', 'out'), ['prop:inside', 'prop:drum'], 'MS', 6, 16, 46, {move: 'pullpush', lead: 0.6, dur: 0.6, push: 1.04, why: 'box and drum together on "carry it out": the whole journey in one frame'})]},
  // ---- the liquid ----
  {name: 'liquid', why: 'the number is the whole trick, so it gets a cut and a frame of its own', keys: [
    K(R.liquid, 'prop:dial', 'CU', 4, 8, 38, {push: 1.08, why: 'minus twelve, alone. Everything after this follows from it'}),
    K(T('liquid', 'Inside'), 'prop:inside', 'MS', -6, 10, 44, {move: 'dolly', lead: 1.0, dur: 1.0, push: 1.13, why: '1.0 s because this is a CU on a small dial going to an MS - the same acceleration shows more on a tight frame than a wide one. The 0.6 s pause after "twelve" absorbs the longer move'})]},
  {name: 'liquidchart', why: 'cut to the chart as the liquid starts to boil - the first leg of the circuit lights', keys: [
    K(T('liquid', 'boils', 2), 'prop:chart', 'MS', 0, 4, 42, {push: 1.07, why: 'a take start is a hard cut: the diagram arrives, it is not travelled to'})]},
  // ---- boiling takes the heat ----
  {name: 'boil', why: 'down onto the things the heat is actually being pulled out of', keys: [
    K(R.boil, 'prop:inside', 'MCU', 18, 2, 44, {push: 1.06, why: 'into the box from the other side and lower, so this is not the same frame as the liquid shot a moment ago'}),
    K(T('boil', 'milk'), 'prop:milk', 'MS', -2, 6, 38, {move: 'dolly', lead: 0.55, dur: 0.55, push: 1.06, why: 'the bottle ON the word - the abstract claim gets an object. MCU not CU: the bottle is near-white and at CU under the lamp it blew out to a featureless column'}),
  ]},
  {name: 'boilchart', why: 'CUT back to the circuit holding the heat it just took', keys: [
    K(T('boil', 'holds'), 'prop:chart', 'MS', 0, 4, 42, {push: 1.05, why: 'a take start is a hard cut. As a move inside the take this swept the lens the whole width of the back wall, from the bottle to the chart, and spent a second of the film on empty wallpaper and a window'})]},
  // ---- the pump ----
  {name: 'pump', why: 'up to the drum: the only part of the loop doing any work', keys: [
    K(R.pump, 'prop:drum', 'MCU', -8, 4, 42, {push: 1.15, why: 'from the left and nearly level: the drum against the wall, not against its own lid. A 2.7 s hold on a dark cylinder needs a push you can SEE - at 1.06 the quietest half-second here measured 0.9 against a median of 5.9, which reads as a stall'}),
  ]},
  {name: 'pumpchart', why: 'CUT to the circuit on "squeezes": the pump leg is the one lit, so the diagram is doing the explaining', keys: [
    K(T('pump', 'squeezes'), 'prop:chart', 'MS', 0, 4, 42, {push: 1.07, why: 'the drum is a dark cylinder against a white cabinet and it barely changes; held from 27 s to 33 s it measured 0.9 against a median of 5.9 - five and a half seconds of one still picture. The chart is already showing leg 1, squeezed by the pump, so this cut carries the sentence instead of repeating the drum'})]},
  {name: 'pumpdrum', why: 'cut wider as the gas arrives on top and the drum begins to shed heat', keys: [
    K(T('pump', 'drum'), ['prop:drum', 'prop:fridge'], 'MS', -26, 8, 46, {push: 1.05, why: 'the drum in the context of the cabinet it sits on - wide off-axis so this is plainly a different set-up from the two CUs either side of it'})]},
  // ---- it lets the heat go ----
  {name: 'dump', why: 'the heat coming off the drum, then out into the room it is going into', keys: [
    K(R.dump, ['prop:drum', 'prop:fridge'], 'MS', 20, 0, 46, {push: 1.07, why: 'level with the drum and wider than the CU two shots back - the drum is a cylinder of revolution, so a new azimuth alone gives the identical picture; only a new SIZE reads as a new shot. Wider also lets the heat waves rise through the frame'}),
    K(T('dump', 'round'), 'prop:chart', 'MS', 0, 4, 42, {move: 'dolly', lead: 0.65, dur: 0.65, push: 1.05, why: 'the circuit closes ON "round again"'})]},
  // ---- the loop ----
  {name: 'loop', why: 'the whole circuit running, one leg at a time', keys: [
    K(R.loop, 'prop:chart', 'CU', 0, 4, 38, {push: 1.08, why: 'close on the diagram while it cycles: the picture is doing the moving here'}),
    K(T('loop', 'outside'), ['prop:chart', 'prop:drum'], 'MS', -8, 6, 76, {move: 'pullpush', lead: 0.7, dur: 0.7, push: 1.04, why: 'the chart and the drum are 2 m apart, so on a 48 lens this pull put the camera at z=+5.2, outside the room and above the wall - open sky along the top of the frame. Same wide-lens fix as the other two wides'})]},
  // ---- the turn ----
  {name: 'twist', why: 'cut wide: the machine, the woman and the room it is quietly heating', keys: [
    K(R.twist, ['woman', 'prop:fridge'], 'FS', -20, 3, 76, {push: 1.06, why: 'near eye level and on a wide lens: a room you are standing IN. At WS/52 the camera had to sit 9 m back - outside the set, over the top of the wall - and the kitchen read as a doll house'}),
    K(T('twist', 'Always'), 'woman', 'MCU', -6, 6, 40, {move: 'dolly', lead: 0.65, dur: 0.65, push: 1.05, why: 'she says it to the lens'})]},
  // ---- the pay-off ----
  {name: 'end', why: 'the kid does what everybody has done, and it does not work', keys: [
    K(R.end, ['kid', 'prop:inside'], 'FS', -16, 8, 48, {push: 1.05}),
    K(T('end', 'warmer'), 'kid', 'MCU', -10, 6, 40, {move: 'dolly', lead: 0.7, dur: 0.7, push: 1.06, why: 'lands on "warmer" - on his face, as it stops being funny'})]},
  {name: 'endwide', why: 'cut out to the whole room for the last line: the heat never left, it just moved', keys: [
    K(T('end', 'moving'), ['kid', 'woman', 'prop:drum'], 'FS', -22, 4, 78, {push: 1.05, why: 'eye level on a wide lens for the last wide, same reason: at WS/54 this one sat 11 m back'}),
    K(T('end', 'trip'), 'prop:drum', 'CU', -4, 3, 38, {move: 'pullpush', lead: 0.8, dur: 0.8, push: 1.06, why: 'end on the drum still shedding it - the bill, in pictures'})]},
];
export const KICKS: Kick[] = [];
export const WHIPS: Whip[] = [];
export const FLASHES: Flash[] = [];

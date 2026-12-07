// STORY camera for "The Nine": one continuous take per beat (11 takes / 54.1 s = ASL 4.9 s, the reference band is
// 3.4-5.0 s). Inside a take the camera TRAVELS to the next subject and lands on the narrated word; it never holds
// still (every key carries a push). Cuts fall only on a location change or on the turn of the story.
// Sizes are solved by engine/camera: a key names a subject + size + angle, not a coordinate.
import {K, type Take, type Kick, type Whip, type Flash, type Props} from '../../engine/camera/takes_api';
import {T} from '../../engine/core/clock';
import {SHOT_REAL as R} from './timeline';
import {TAG, CARD, NEWS, T34, T39, T44, SIGN1, SIGN2, SIGN3, WIN} from './stage';

/** set props the camera can frame (centre + radius / half-extents), kept in step with set.tsx */
export const PROPS: Props = {
  tag: [TAG, 0.17], card: [CARD, 0.32], news: [[NEWS[0], NEWS[1] - 0.04, NEWS[2] + 0.01], 0.28],
  t34: [T34, 0.14], t39: [T39, 0.14], t44: [T44, 0.14],
  sign1: [SIGN1, 0.42], sign2: [SIGN2, 0.4], sign3: [SIGN3, 0.42], win: [WIN, 0.55],
};

export const TAKES: Take[] = [
  // ---- grocery: the hook ----
  {name: 'hook', why: 'open on the price itself, then pull back to find the shopper it is aimed at', keys: [
    K(R.hook, 'prop:tag', 'CU', 10, 4, 40, {push: 1.14, why: 'the nine, before you know it is a trick. 2.2 s on one card needs a push you can SEE: 1.06 read as a freeze'}),
    K(T('hook', 'store'), 'shopper', 'FS', -10, 8, 58, {move: 'pullpush', lead: 0.9, dur: 0.9, push: 1.04, why: 'wide down the aisle: pulling back ACROSS it puts the camera in the shelves'})]},
  // ---- grocery: the myth everybody repeats ----
  {name: 'myth', why: 'the shopkeeper, then travel to the clerk on the word "clerk"', keys: [
    K(R.myth, ['goldman', 'youngman'], 'MCU', 90, 15, 42, {push: 1.05, why: 'along the counter, not across it: at 1.05 m it is head height for this cast'}),
    K(T('myth', 'clerk'), 'youngman', 'MCU', 90, 12, 40, {move: 'arc', lead: 0.3, dur: 0.8, push: 1.06})]},
  {name: 'mythprice', why: 'cut on the turn of the myth: the card over the till drops a penny, then back to the two of them', keys: [
    K(T('myth', 'Prices'), 'prop:card', 'CU', 10, 20, 40, {push: 1.05, settle: [0.08, 0.35]}),
    K(T('myth', 'register'), ['goldman', 'youngman'], 'MCU', 75, 18, 42, {move: 'pullpush', lead: 0.85, dur: 0.85, bump: 0.2, push: 1.05, why: 'lands ON "register": at lead 0.3 / dur 0.85 the swing was still mid-air on the word and the frame was bare wall'})]},
  // ---- grocery: no proof ----
  {name: 'noproof', why: 'the grocer shrugs off the myth - the claim, before the evidence', keys: [
    K(R.noproof, 'goldman', 'MCU', -120, 8, 40, {push: 1.06, why: 'shoots toward the shop front: the other way the HELP WANTED / CART PUSHERS sign from video 1 is behind him'})]},
  {name: 'noproofnews', why: 'CUT to the evidence on "printing": claim, then proof, is an edit - not a camera move', keys: [
    K(T('noproof', 'printing'), 'prop:news', 'MS', 0, 38, 44, {push: 1.05, why: 'a take start is a hard cut. This was an arc, and the orbit from the grocer to the barrel passed THROUGH him: his hat and face swept across the bottom of frame for ~8 frames, which reads as a glitch'}),
    K(T('noproof', 'eighteen'), 'prop:news', 'CU', 6, 46, 36, {move: 'dolly', lead: 0.6, dur: 0.6, push: 1.08, why: 'tighten into the column of 99c prices on the date'})]},
  // ---- grocery: how you read a price ----
  {name: 'read', why: 'her eyes, then a lateral sweep ACROSS the card - the move is the sentence', keys: [
    K(R.read, 'shopper', 'MCU', -15, 8, 40, {push: 1.05, why: 'from the door side of the aisle: at +az the shelf is between her and the lens'}),
    K(T('read', 'Left'), 'pos:-0.984,1.054,-4.19,0.13', 'CU', 10, 2, 36, {move: 'dolly', lead: 0.65, dur: 0.65, push: 1.03, why: 'the big digit dominant, landing ON "Left". Radius 0.13 not 0.075: at 0.075 the lens sits 0.25 m off the card and the travel from her face snapped 31 px a frame'}),
    K(T('read', 'right'), 'prop:tag', 'CU', 12, 2, 36, {move: 'dolly', lead: 0.32, dur: 0.32, push: 1.04, why: 'the move IS the sentence: it leaves the digit on "Left" and reaches the whole price just after "right,"'})]},
  {name: 'three', why: 'ECU on the big digit on "three", then pull back as she files it and walks on', keys: [
    K(R.three, 'pos:-0.984,1.054,-4.19,0.095', 'ECU', 8, 2, 34, {push: 1.08, why: 'the big 3 alone on "Three". Radii here are 0.095/0.075, not 0.07/0.055: tighter than this the lens is 0.2 m off the card and every hop between digits reads as a jolt'}),
    K(T('three', 'ninety-nine', 2), 'pos:-0.912,1.100,-4.19,0.075', 'ECU', 8, 2, 34, {move: 'dolly', lead: 0.5, dur: 0.5, push: 1.05, why: 'slide up-right onto the raised cents - the part she does not read'}),
    K(T('three', 'three', 3), 'pos:-0.984,1.054,-4.19,0.095', 'ECU', 8, 2, 34, {move: 'dolly', lead: 0.5, dur: 0.5, push: 1.06, why: 'back to the 3 on "It is three." - the punchline of the beat'}),
    K(T('three', 'moves'), 'shopper', 'MS', -12, 8, 44, {move: 'pullpush', lead: 0.8, dur: 0.8, push: 1.04, why: 'the longest throw in the film - a close card to her at 2 m - so it gets 0.8 s; at 0.6 s it jolted'})]},
  // ---- street: the catalog test (one take across three beats, no cuts) ----
  {name: 'catalog', why: 'the rack two-shot, then travel tag to tag to tag on each price, then onto the first digit', keys: [
    K(R.catalog, ['woman', 'youngwoman'], 'FS', 0, 6, 54, {push: 1.12, why: 'straight down the rack axis: angled, the travel to the tags flies through a shopper face'}),
    K(T('catalog', 'thirty-four'), 'prop:t34', 'MS', 0, 12, 40, {move: 'dolly', lead: 0.25, dur: 0.75, push: 1.05}),
    K(T('catalog', 'thirty-nine'), 'prop:t39', 'CU', 0, 4, 40, {move: 'dolly', lead: 0.25, dur: 0.75, push: 1.06}),
    K(T('catalog', 'third'), 'woman', 'MCU', 0, 8, 42, {move: 'dolly', lead: 0.3, dur: 0.85, push: 1.05, why: 'her reaction, not a second wide: a wide here makes the next move fly past her face'}),
    K(T('fortyfour', 'forty-four'), 'prop:t44', 'MS', 10, 12, 40, {move: 'dolly', lead: 0.25, dur: 0.8, push: 1.05}),
    K(T('digit', 'price'), ['prop:t34', 'prop:t44'], 'MS', 0, 10, 46, {move: 'pullpush', lead: 0.3, dur: 0.8, push: 1.04, why: 'all three prices together on "the price": holding one tag for four seconds is a dead frame'}),
    K(T('digit', 'digit'), 'prop:t39', 'ECU', 0, 2, 34, {move: 'pullpush', lead: 0.45, dur: 0.5, push: 1.08, why: 'lands ON the word, not a beat after it'})]},
  // ---- street: it spreads ----
  {name: 'everywhere', why: 'one truck along the sidewalk: a shop board, a menu, a gas sign, one per word', keys: [
    K(R.everywhere, 'prop:sign1', 'MS', -10, 8, 44, {push: 1.04}),
    K(T('everywhere', 'Shelf'), 'prop:sign1', 'CU', -6, 6, 40, {move: 'dolly', lead: 0.5, dur: 0.5, push: 1.05, why: 'settles ON "Shelf" so the board is up for the whole of "shelf tags"'}),
    K(T('everywhere', 'Menus'), 'prop:sign2', 'CU', 0, 6, 40, {move: 'dolly', lead: 0.25, dur: 0.25, push: 1.04, why: 'the words are 0.46s apart: an 0.8s travel lands on blank wall, so whip and hold'}),
    K(T('everywhere', 'Gas'), 'prop:sign3', 'CU', 8, 6, 40, {move: 'dolly', lead: 0.25, dur: 0.25, push: 1.05})]},
  // ---- street: the chain that rounded its prices ----
  {name: 'chain', why: 'the boss, onto his round-number board on "twenty", back to him on "coupons"', keys: [
    K(R.chain, 'banker', 'MS', -25, 8, 42, {push: 1.05, sx: -0.22, why: 'him left of centre so his round-number board has room instead of being cut by the frame'}),
    K(T('chain', 'beneath'), 'banker', 'MCU', -12, 10, 40, {move: 'arc', lead: 0.6, dur: 0.6, push: 1.06, why: 'in on him for the sneer'}),
    K(T('chain', 'honest'), 'prop:win', 'MS', 4, 8, 44, {move: 'dolly', lead: 0.55, dur: 0.55, push: 1.1, why: 'his own board says it - ONE FAIR PRICE 20 30 40 NO COUPONS - and keeps pushing through "became twenty"'}),
    K(T('chain', 'coupons'), 'arms:banker', 'MCU', -20, 6, 40, {move: 'pullpush', lead: 0.6, dur: 0.6, push: 1.06})]},
  {name: 'karma', why: 'cut on the turn: him and the board, the board alone, then wide as the street empties out', keys: [
    K(R.karma, ['banker', 'prop:win'], 'FS', -18, 10, 46, {push: 1.07, why: 'him AND the board; WS fitted the board but left him a speck for 2.1 s'}),
    K(T('karma', 'billion'), 'prop:win', 'ECU', -5, 4, 38, {move: 'dolly', lead: 0.6, dur: 0.6, push: 1.07, why: 'into NO COUPONS, not back to the whole board: at CU this was the same image as the "became twenty" key six seconds earlier, so the cost of the decision landed on a frame the viewer had already read'}),
    K(T('karma', 'seventeen'), 'banker', 'FS', -30, 6, 46, {move: 'pullpush', lead: 0.75, dur: 0.75, push: 1.04})]},
  // ---- back inside: the punchline ----
  {name: 'last', why: 'the queue that came back, then push through them onto the nine over the till - the callback', keys: [
    K(R.last, ['grandma', 'oldman', 'shopper'], 'FS', 140, 20, 44, {push: 1.04, why: 'high enough that the sight line to the front of the queue clears the counter'}),
    K(T('last', 'nine'), 'prop:card', 'CU', 185, 14, 52, {move: 'pullpush', lead: 0.9, dur: 0.85, push: 1.06, why: 'from inside the shop: the nine in the foreground, the queue behind it. Long lead so the move LANDS on the word - the video ends 0.3 s later'})]},
];
export const KICKS: Kick[] = [];
export const WHIPS: Whip[] = [];
export const FLASHES: Flash[] = [];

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
  tag: [TAG, 0.17], card: [CARD, 0.32], news: [[NEWS[0], NEWS[1] - 0.04, NEWS[2] + 0.1], 0.28],
  t34: [T34, 0.14], t39: [T39, 0.14], t44: [T44, 0.14],
  sign1: [SIGN1, 0.42], sign2: [SIGN2, 0.4], sign3: [SIGN3, 0.42], win: [WIN, 0.55],
};

export const TAKES: Take[] = [
  // ---- grocery: the hook ----
  {name: 'hook', why: 'open on the price itself, then pull back to find the shopper it is aimed at', keys: [
    K(R.hook, 'prop:tag', 'CU', 10, 4, 40, {push: 1.06, why: 'the nine, before you know it is a trick'}),
    K(T('hook', 'store'), 'shopper', 'FS', -10, 8, 58, {move: 'pullpush', lead: 0.3, dur: 0.9, push: 1.04, why: 'wide down the aisle: pulling back ACROSS it puts the camera in the shelves'})]},
  // ---- grocery: the myth everybody repeats ----
  {name: 'myth', why: 'the shopkeeper, then travel to the clerk on the word "clerk"', keys: [
    K(R.myth, ['goldman', 'youngman'], 'MCU', 90, 15, 42, {push: 1.05, why: 'along the counter, not across it: at 1.05 m it is head height for this cast'}),
    K(T('myth', 'clerk'), 'youngman', 'MCU', 90, 12, 40, {move: 'arc', lead: 0.3, dur: 0.8, push: 1.06})]},
  {name: 'mythprice', why: 'cut on the turn of the myth: the card over the till drops a penny, then back to the two of them', keys: [
    K(T('myth', 'Prices'), 'prop:card', 'CU', 10, 20, 40, {push: 1.05, settle: [0.08, 0.35]}),
    K(T('myth', 'register'), ['goldman', 'youngman'], 'MCU', 75, 18, 42, {move: 'pullpush', lead: 0.3, dur: 0.85, push: 1.04})]},
  // ---- grocery: no proof ----
  {name: 'noproof', why: 'the grocer shrugs, then down onto the 1880s newspaper that already has the nines in it', keys: [
    K(R.noproof, 'goldman', 'MCU', -70, 8, 40, {push: 1.05}),
    K(T('noproof', 'eighteen'), 'prop:news', 'CU', 0, 42, 40, {move: 'arc', lead: 0.35, dur: 0.9, push: 1.06})]},
  // ---- grocery: how you read a price ----
  {name: 'read', why: 'her eyes, then a lateral sweep ACROSS the card - the move is the sentence', keys: [
    K(R.read, 'shopper', 'MCU', -15, 8, 40, {push: 1.05, why: 'from the door side of the aisle: at +az the shelf is between her and the lens'}),
    K(T('read', 'Left'), 'pos:-1.05,1.08,-4.18,0.07', 'CU', 10, 2, 36, {push: 1.03, why: 'framed on the LEFT edge of the card: the big digit, nothing else'}),
    K(T('read', 'right'), 'prop:tag', 'CU', 12, 2, 36, {move: 'dolly', lead: 0.12, dur: 0.55, push: 1.04, why: 'slides right to take in the whole price - the move IS the sentence (an arc here swings the lens into the shelf)'})]},
  {name: 'three', why: 'ECU on the big digit on "three", then pull back as she files it and walks on', keys: [
    K(R.three, 'prop:tag', 'ECU', 8, 2, 34, {push: 1.08}),
    K(T('three', 'moves'), 'shopper', 'MS', -12, 8, 44, {move: 'pullpush', lead: 0.3, dur: 0.9, push: 1.04})]},
  // ---- street: the catalog test (one take across three beats, no cuts) ----
  {name: 'catalog', why: 'the rack two-shot, then travel tag to tag to tag on each price, then onto the first digit', keys: [
    K(R.catalog, ['woman', 'youngwoman'], 'FS', -40, 6, 54, {push: 1.04, why: 'wide enough for the rack between them without backing into the far side of the street'}),
    K(T('catalog', 'thirty-four'), 'prop:t34', 'CU', -12, 4, 40, {move: 'dolly', lead: 0.25, dur: 0.75, push: 1.05}),
    K(T('catalog', 'thirty-nine'), 'prop:t39', 'CU', 0, 4, 40, {move: 'dolly', lead: 0.25, dur: 0.75, push: 1.06}),
    K(T('catalog', 'third'), 'woman', 'MCU', -20, 8, 42, {move: 'arc', lead: 0.3, dur: 0.85, push: 1.05, why: 'her reaction, not a second wide: a wide here makes the next move fly past her face'}),
    K(T('fortyfour', 'forty-four'), 'prop:t44', 'CU', 10, 4, 40, {move: 'dolly', lead: 0.25, dur: 0.8, push: 1.05}),
    K(T('digit', 'digit'), 'prop:t39', 'ECU', 0, 2, 34, {move: 'pullpush', lead: 0.2, dur: 0.7, push: 1.08})]},
  // ---- street: it spreads ----
  {name: 'everywhere', why: 'one truck along the sidewalk: a shop board, a menu, a gas sign, one per word', keys: [
    K(R.everywhere, 'prop:sign1', 'CU', -10, 6, 40, {push: 1.04}),
    K(T('everywhere', 'Menus'), 'prop:sign2', 'CU', 0, 6, 40, {move: 'dolly', lead: 0.25, dur: 0.8, push: 1.04}),
    K(T('everywhere', 'Gas'), 'prop:sign3', 'CU', 8, 6, 40, {move: 'dolly', lead: 0.25, dur: 0.8, push: 1.04})]},
  // ---- street: the chain that rounded its prices ----
  {name: 'chain', why: 'the boss, onto his round-number board on "twenty", back to him on "coupons"', keys: [
    K(R.chain, 'banker', 'MS', -25, 8, 42, {push: 1.05}),
    K(T('chain', 'twenty'), 'prop:win', 'CU', 0, 6, 40, {move: 'arc', lead: 0.3, dur: 0.8, push: 1.05}),
    K(T('chain', 'coupons'), 'arms:banker', 'MCU', -20, 6, 40, {move: 'pullpush', lead: 0.25, dur: 0.7, push: 1.06})]},
  {name: 'karma', why: 'cut on the turn: him and the board, the board alone, then wide as the street empties out', keys: [
    K(R.karma, ['banker', 'prop:win'], 'MS', -18, 10, 44, {push: 1.04}),
    K(T('karma', 'billion'), 'prop:win', 'CU', -5, 4, 38, {move: 'dolly', lead: 0.25, dur: 0.7, push: 1.05}),
    K(T('karma', 'seventeen'), 'banker', 'FS', -30, 6, 46, {move: 'pullpush', lead: 0.3, dur: 0.9, push: 1.03})]},
  // ---- back inside: the punchline ----
  {name: 'last', why: 'the queue that came back, then push through them onto the nine over the till - the callback', keys: [
    K(R.last, ['grandma', 'oldman', 'shopper'], 'FS', 140, 20, 44, {push: 1.04, why: 'high enough that the sight line to the front of the queue clears the counter'}),
    K(T('last', 'nine'), 'prop:card', 'CU', 5, 14, 52, {move: 'pullpush', lead: 0.3, dur: 0.9, push: 1.06, why: 'wider lens keeps the camera a metre off the shopfront at the end of the push'})]},
];
export const KICKS: Kick[] = [];
export const WHIPS: Whip[] = [];
export const FLASHES: Flash[] = [];

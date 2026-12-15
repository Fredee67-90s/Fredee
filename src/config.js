// All tunable values for the animation live here: dimensions, palette, timing,
// camera path and render settings. Nothing below this file needs editing to
// restyle or retime the video.

export const RENDER = {
  width: 1080,              // delivery size (9:16, matches reference aspect)
  height: 1920,
  fps: 30,
  supersample: 2,           // render at 2x then downsample: the thin-cable fix
};

// ---------------------------------------------------------------------------
// Bridge geometry. This is an ORIGINAL, ILLUSTRATIVE bridge, not a model of any
// real structure. Member sizes are deliberately exaggerated for legibility at
// phone size, exactly as the reference exaggerates pipe and cable sizes.
// Units are arbitrary "scene units", not metres.
// ---------------------------------------------------------------------------
export const BRIDGE = {
  mainSpan: 260,            // tower to tower
  towerX: 130,              // towers at x = +/- towerX
  anchorX: 196,             // anchorage blocks at x = +/- anchorX
  shoreX: 232,              // land begins beyond the anchorages
  deckY: 0,
  deckWidth: 15,            // deck spans z = +/- 7.5
  deckThickness: 0.8,
  girderDepth: 2.2,         // edge girders under the deck
  crossBeamEvery: 6,
  outriggerZ: 9.0,          // floor beams reach out to the hanger line

  // Tower height is ~0.26 of the main span here. Real suspension bridges are
  // nearer 0.07-0.10; this is exaggerated for a vertical 9:16 frame, which is
  // an illustrative choice, not a claim about real proportions.
  towerTopY: 34,
  towerBaseY: -30,
  towerLegHalfGap: 8.6,     // legs sit just outside the deck edge
  towerLegWidth: 3.2,
  towerLegDepth: 2.6,

  cableMidY: 2.6,           // cable comes close to the deck at midspan, as real ones do
  cableRadius: 0.78,
  cableZ: 8.6,              // one main cable each side, directly above the legs
  anchorY: -12,          // cable ends inside the anchorage chamber, not buried in solid concrete

  hangerSpacing: 8,
  hangerRadius: 0.30,       // kept thick enough to survive downsampling
  hangerMinLen: 1.2,

  // Cutaway through one stretch of main cable, revealing the wire bundle.
  cutX0: -103.5,
  cutX1: -96.5,
  cutWireRings: [0, 1, 2, 3, 4, 5, 6],
  cutWireRadius: 0.055,

  waterY: -30,
  deckEndX: 300,            // approach roads run off past the anchorages
};

// ---------------------------------------------------------------------------
// Palette. Principle taken from the reference: muted environment, saturated
// accent on whatever the beat is about. Values are hex.
// ---------------------------------------------------------------------------
export const PALETTE = {
  skyTop:     0x6f9dc4,
  skyBottom:  0xc3d6e3,
  fog:        0xb9cbd6,

  water:      0x4e717c,
  waterGlint: 0x9fc4cf,

  asphalt:    0x4b463f,
  deckEdge:   0x6d6659,
  girder:     0x7c7365,

  concrete:   0xb4aea1,     // towers, anchorage
  concreteDk: 0x8d887d,

  mainCable:  0xc87a35,     // the accent: the load path
  hanger:     0x9aa3a8,
  saddle:     0x7d8488,

  truck:      0xb33a2b,
  truckDark:  0x2a2724,

  lineWhite:  0xe8e4d8,     // deck markings
  land:       0x6f7a5c,     // headlands the anchorages sit on
  landDark:   0x555d46,
  cliff:      0x8a8373,
  wire:       0xb9bec2,     // steel wires inside the main cable
  wireDark:   0x6e7478,
  cutFace:    0x8e5f2c,     // exposed casing thickness at the cut
};

// ---------------------------------------------------------------------------
// Lighting. Ambient-dominant soft fill with a weak directional key, matching
// the reference's rasteriser look (no GI, no bloom, no depth of field).
// ---------------------------------------------------------------------------
export const LIGHT = {
  hemiSky: 0xd6e3ee,
  hemiGround: 0x7d7059,
  hemiIntensity: 1.95,
  keyColor: 0xfff0d2,
  keyIntensity: 1.9,
  keyDir: [0.45, 1.0, 0.55],

  // Light bounced up off the water. Without it the whole underside of the deck
  // falls into a flat dark slab, which is most of what the hook shot shows.
  bounceColor: 0x8fc3d6,
  bounceIntensity: 0.85,
  bounceDir: [-0.25, -1.0, 0.35],

  // Weak back light so cables and towers separate from the sky instead of
  // flattening into it.
  rimColor: 0xdfe8f2,
  rimIntensity: 0.55,
  rimDir: [-0.7, 0.35, -0.9],
  ambient: 0x9aa3a4,
  ambientIntensity: 0.8,
  shadowMapSize: 4096,
  shadowRadius: 95,        // half-width of the shadow camera, kept tight for texel density
  fogNear: 170,
  fogFar: 760,
};

// ---------------------------------------------------------------------------
// Motion test timeline: the hook plus the single most important reveal
// (the main cable). Full video timeline lives in a separate file in Phase 4.
// ---------------------------------------------------------------------------
export const TEST = {
  duration: 9.0,

  // Camera keyframes: time, position, look-at target, vertical field of view.
  //
  // The move starts looking ACROSS the bridge and pans along it. Two problems
  // at STOP 3 both came from looking down the span from the first frame: the
  // cutaway sat in shot from about 2.6s but was not named until 7.9s, spending
  // the reveal early, and the far tower intruded at the lower left of the hook
  // while the caption read "nothing below holds this up".
  //
  // Looking across at midspan puts both towers far off-axis, so neither is in
  // the hook, and it keeps the cutaway outside the frustum until the pan brings
  // it in at about 7s, just before its caption.
  //
  // Every axis is monotonic -- x decreases, y and z increase, and the look
  // target travels steadily along the span -- so the camera never doubles back
  // and never stalls.
  camera: [
    { t: 0.0, pos: [-16, -16, 44], target: [ -16, -6,   0  ], fov: 50 },
    { t: 1.4, pos: [-24, -10, 46], target: [ -28, -1,   0  ], fov: 49 },
    { t: 2.8, pos: [-34,  -2, 48], target: [ -44,  6,   0  ], fov: 47 },
    { t: 4.5, pos: [-46,   7, 51], target: [ -62, 13,   0  ], fov: 45 },
    { t: 6.4, pos: [-59,  15, 53], target: [ -82, 18,   0  ], fov: 42 },
    { t: 9.0, pos: [-74,  21, 55], target: [-100, 21.2, 8.6], fov: 34 },
  ],

  captions: [
    { in: 0.10, out: 2.30, fade: 0.25, lines: [
        { text: "Nothing below", accent: false },
        { text: "holds this up", accent: true  } ] },
    { in: 4.40, out: 6.20, fade: 0.25, lines: [
        { text: "The main cable", accent: false } ] },
    { in: 7.60, out: 8.95, fade: 0.25, lines: [
        { text: "Steel wire inside", accent: false } ] },
  ],

  truck: { startX: -150, speed: 13.0 },
};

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
  anchorY: -4,

  hangerSpacing: 8,
  hangerRadius: 0.30,       // kept thick enough to survive downsampling
  hangerMinLen: 1.2,

  // Cutaway through one stretch of main cable, revealing the wire bundle.
  cutX0: -84,
  cutX1: -58,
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
  fog:        0xaec6d6,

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
  hemiSky: 0xcfe0ee,
  hemiGround: 0x6b6355,
  hemiIntensity: 1.95,
  keyColor: 0xfff3e0,
  keyIntensity: 1.5,
  keyDir: [0.45, 1.0, 0.55],
  ambient: 0x8fa2b0,
  ambientIntensity: 0.8,
  shadowMapSize: 2048,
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
  // Designed against rendered survey frames, not guessed. The camera never
  // comes to a complete stop, matching the reference.
  camera: [
    { t: 0.0, pos: [ -86, -14, 15], target: [ 26, -2,   0  ], fov: 52 },
    { t: 1.4, pos: [ -96,  -5, 19], target: [ 16,  3,   0  ], fov: 50 },
    { t: 2.8, pos: [-116,   4, 26], target: [  6,  8,   0  ], fov: 48 },
    { t: 4.5, pos: [-150,  13, 34], target: [-10, 14,   0  ], fov: 46 },
    { t: 6.2, pos: [-172,  20, 42], target: [-48, 15,   0  ], fov: 46 },
    { t: 9.0, pos: [-121,  17, 31], target: [-71, 12.2, 8.6], fov: 44 },
  ],

  // Captions: white bold sans, centred, with the hook's second line in amber.
  // Kept short so they stay inside the safe area measured in the reference.
  captions: [
    { in: 0.10, out: 2.30, fade: 0.25, lines: [
        { text: "Nothing below", accent: false },
        { text: "holds this up", accent: true  } ] },
    { in: 4.50, out: 6.30, fade: 0.25, lines: [
        { text: "The main cable", accent: false } ] },
    { in: 7.10, out: 8.95, fade: 0.25, lines: [
        { text: "Steel wire inside", accent: false } ] },
  ],

  truck: { startX: -150, speed: 16.0 },   // crosses the deck left to right
};

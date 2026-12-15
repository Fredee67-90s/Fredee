// Timeline for the full video. Separate from config.js's TEST so the approved
// motion test still renders exactly as it was.
//
// Times are video time. The narration (audio/take_B_v3c.mp3, 29.07s) is laid in
// at VO_OFFSET, and every beat below is placed against the measured gaps in that
// recording rather than guessed, so the pictures land on the words.

export const VO_OFFSET = 0.35;          // narration starts here
export const VO_FILE = '../audio/take_B_v3c.mp3';

export const FILM = {
  duration: 31.0,

  // One unbroken move, as the reference does across all 31.4s of its clip.
  // x decreases, y and z increase throughout, so the camera never doubles back
  // and never stalls. The look target travels with it and pans back right only
  // at the very end, to take in the whole bridge.
  camera: [
    { t:  0.0, pos: [ -10, -19,  40], target: [ -12,  -8,   0  ], fov: 51 },
    { t:  2.2, pos: [ -30, -12,  46], target: [ -34,  -2,   0  ], fov: 50 },
    { t:  4.4, pos: [ -44,  -5,  48], target: [ -52,   3,   0  ], fov: 48 },
    { t:  6.6, pos: [ -50,   0,  48], target: [ -60,   7,   0  ], fov: 47 },
    { t:  8.9, pos: [ -62,   7,  50], target: [ -74,  12,   0  ], fov: 46 },
    { t: 12.0, pos: [ -78,  14,  52], target: [ -90,  17,   0  ], fov: 44 },
    { t: 15.4, pos: [ -96,  20,  55], target: [-100,  21.2, 8.6], fov: 38 },
    { t: 17.6, pos: [-110,  25,  60], target: [-126,  28,   0  ], fov: 42 },
    { t: 19.9, pos: [-122,  32,  62], target: [-132,  22,   0  ], fov: 46 },
    { t: 22.5, pos: [-142,  36,  66], target: [-166,   2,   0  ], fov: 42 },
    { t: 25.1, pos: [-168,  38,  70], target: [-196, -10,   2  ], fov: 34 },
    { t: 27.6, pos: [-220,  55, 106], target: [-150,   4,   0  ], fov: 46 },
    { t: 31.0, pos: [-330,  95, 150], target: [ -30,   6,   0  ], fov: 46 },
  ],

  // Captions name the part the narration is naming, AND only while that part is
  // actually on screen. Checked against rendered frames: an earlier pass had
  // "The anchorage" up at 20.5s while the shot was still on the tower, and
  // "The towers" up before the tower had entered frame. Both were moved.
  // Nothing is captioned after 25.3s, as the reference goes wordless for its
  // final 12.9s.
  captions: [
    { in:  0.30, out:  3.70, fade: 0.25, lines: [
        { text: "Nothing below", accent: false },
        { text: "holds this up", accent: true  } ] },
    { in:  4.50, out:  6.20, fade: 0.22, lines: [ { text: "The deck",      accent: false } ] },
    { in:  6.55, out:  8.70, fade: 0.22, lines: [ { text: "Steel hangers", accent: false } ] },
    { in:  9.20, out: 11.70, fade: 0.25, lines: [ { text: "The main cable",accent: false } ] },
    { in: 14.25, out: 15.45, fade: 0.20, lines: [ { text: "Pure tension",  accent: true  } ] },
    { in: 17.20, out: 19.40, fade: 0.22, lines: [ { text: "The towers",    accent: false } ] },
    { in: 23.00, out: 25.30, fade: 0.25, lines: [ { text: "The anchorage", accent: false } ] },
  ],

  // The red truck runs leftward, ahead of the camera, so it stays followable
  // for the whole journey -- the reference keeps one small thing travelling
  // through its shots for the same reason.
  truck: { startX: -30, speed: -6.0, z: -3.5, facing: Math.PI },
};

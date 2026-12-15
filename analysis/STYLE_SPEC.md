# STYLE_SPEC.md — 3D underground cutaway format

Analysis of one reference clip, for an original video on **how a suspension bridge stands**.

- **Reference:** `references/clipA.mp4` (referred to below as **clipA**)
- **Provenance:** supplied by the project owner, downloaded from a post by @itsmarinasid on X
  (status 2132543058805744101). It is the "Under the Street" demo that the Astra Animation
  Playbook cites as its own worked example.
- **Use:** analysis only. The file is stored read-only and unmodified
  (md5 `a5a105e9c32f39486fc5fd0259cb7b9f`, identical to the upload), and is git-ignored.
- **Written:** 2026-12-15

Every point is labelled **[O] Observed** (measured or seen directly, with timestamps) or
**[I] Interpretation** (inference, with confidence). Timestamps are clip-absolute seconds.

> **Single-clip caveat.** There is only one reference. Nothing here can distinguish *the format*
> from *this one episode's choices* on evidence. Section 10 makes that split explicitly as
> **[I] Interpretation** throughout.

---

## 0. Technical properties

**[O]** Measured with `ffprobe`:

| Property | Value |
| --- | --- |
| Duration | 31.400 s |
| Resolution | 720 x 1280 (9:16 vertical) |
| Frame rate | 30/1 constant, 942 video frames |
| Video | H.264 High, yuv420p, ~1 563 kbps |
| Audio | AAC-LC, 48 kHz, stereo, ~128 kbps, 31.400 s |
| Container | MP4 |

---

## 1. The format in one paragraph

**[O/I]** A vertical, wordless-narration explainer that answers one concrete question by cutting
a familiar everyday object open and travelling through it. clipA asks "What's under this street?"
(caption, 0.03–1.87 s) and then descends continuously through soil, revealing one buried system
at a time — water main, power cables, ventilation, storm drain, storm sewer, subway — before
pulling back to a single wide shot at 28.8–31.4 s in which every layer is visible at once.
**[I, high confidence]** Viewers keep watching because each few seconds promises one more
unseen layer, and because the camera never cuts: the whole video is one unbroken move, so there
is no natural exit point. The payoff is spatial rather than verbal — the reward is finally seeing
how the pieces stack up relative to each other.

---

## 2. Frame and composition

- **[O]** 9:16 vertical, 720 x 1280. Composed for a phone held upright.
- **[O]** A persistent horizontal split: ground/street surface across the upper part of the
  frame, cut-open earth filling the lower part. Visible at 2.0–13.0 s, clearest at 5.60–7.57 s
  (`analysis/transitions/T2_back_up_to_street.png`), where the street band sits in the top
  ~25% and the cutaway below it.
- **[O]** The subject of each beat is placed centrally and roughly at 35–55% of frame height;
  captions sit below it at ~65–77% of frame height.
- **[O]** Depth is created by recessing the cutaway: the openings are boxes with visible dark
  side walls, not flat holes. Measured in the full-resolution crop of 3.00 s — the water-main
  recess has lit inner faces and a darkened back wall.
- **[O]** Generous empty soil is left around each object; the soil is not busy.
- **[O]** Caption safe area, measured on the clean single-line caption at 3.00 s: horizontally
  centred, text box within ~31–69% of width; vertically ~68.6–75.7% of height. Nothing important
  is placed in the bottom ~20% or the top ~10%.

## 3. Visual language

- **[O]** **Rendering style: real-time / simple-raster 3D, not path-traced.** Evidence, all from
  full-resolution frames: no soft contact shadows under the water main (3.00 s); no colour
  bleeding between surfaces; no bloom around the lit lamps in the sewer (20.00 s); no depth of
  field at any depth; and **no motion blur even at the fastest camera moment** (0.57 s, the
  clip's peak motion, where the "BOOKS" shop sign and the "TAXI" roof sign stay crisply
  readable). Lighting is ambient-dominant with a broad soft key and weak directional shadowing.
- **[I, high confidence]** This look is reachable with a rasteriser (WebGL/OpenGL class) and does
  **not** require a path tracer. That materially changes the technology choice — see section 13.
- **[O]** **Geometry:** simple primitives — cylinders for pipes, torus/ring flanges with bolt
  studs, a swept barrel vault for the brick sewer, boxes for equipment housings. Low-to-moderate
  polygon counts; the paper boat (20.00 s) is flat-shaded faceted origami.
- **[O]** **Materials:** flat base colours with a single soft specular highlight (the blue water
  main at 3.00 s), plus tiled image/procedural textures for soil, concrete aggregate and brick.
  The soil is one low-frequency brown noise texture, with faint banding.
- **[O]** **Palette** (6-colour quantisation of full-resolution key frames):
  - Earth/soil, dominant throughout: `#8F5935`, `#73482C`, `#925A35`, `#6D492B`, `#A96842`
  - Dark interiors/tunnel: `#1E1D1B`, `#262320`, `#1C211D`
  - Sky and concrete: `#7A8089`, `#A3ABB6`, `#839097`, `#C5C2BB`
  - Accents: taxi yellow `#C7A244`, brick orange `#B85C34`, valve red, cable red/amber,
    fan yellow, water teal `#6F94A4`
  - **[I]** The scheme is warm earth tones behind, saturated accents on the object of interest,
    so the subject always separates from its surroundings.
- **[O]** **Lighting:** daylight above ground; underground objects are lit as if by a soft fill
  with no visible source. Warm practical lamps appear inside the sewer (18.5–22 s) and the subway
  tunnel (22.5–28 s), giving pools of warm light against cool concrete.

## 4. Camera

- **[O]** **There is not a single cut in the entire clip.** `ffmpeg` scene detection returned zero
  changes at threshold 0.3 **and** at 0.15. All 31.4 s are one continuous move.
- **[O]** Movement types, in order: fast descent through the street surface (0.0–2.0 s);
  slow lateral drift along the water main (2.0–5.6 s); smooth pull-back to reveal the street
  again (5.60–7.57 s); continued descent past cables and ventilation (8–13 s); drop past the
  storm drain into the sewer (16–22 s); dive down and swing into the subway tunnel
  (21.80–23.37 s, `analysis/transitions/T4_drain_to_subway.png`); and a long decelerating
  pull-back into the final wide (28.0–31.4 s).
- **[O]** Perspective (not orthographic) throughout; vanishing points are clearly visible down
  the sewer at 20.00 s and the subway tunnel at 25.50 s.
- **[I, medium confidence]** A moderately wide lens — roughly 40–55 mm full-frame equivalent.
  Inferred from the convergence rate down the tunnels; not directly measurable.
- **[O]** The camera never comes to a complete stop. Minimum measured motion energy is 1.64/255
  at 31.10 s, during the final settle.

## 5. Motion and timing

**[O]** Per-frame global motion energy (mean absolute difference between consecutive frames,
downscaled greyscale; full curve from `analysis/tools/motion_profile.py`):

| Moment | Energy | Reading |
| --- | --- | --- |
| 0.57 s | **31.69** (clip maximum) | The opening dive is the fastest thing in the video |
| 0.0–0.5 s | 14.65 | Already moving on frame 1 — no static opening |
| 2.0–4.5 s | 6.6–7.9 | Slowest sustained stretch, while the water main is read |
| 13.0 s | 25.00 | Second big acceleration, leaving the ventilation beat |
| 25.0–25.5 s | 3.5–3.7 | Camera nearly holds while the train moves toward it instead |
| 28.0–28.5 s | 20.3–20.9 | Final pull-back begins fast |
| 29.0→31.1 s | 6.84 → 1.70 | Long deceleration into the closing frame |

- **[I, high confidence]** The pattern is: hook fast, settle to read each object, accelerate
  between beats, and ease out hard at the end. Acceleration is always eased, never linear —
  no step changes appear anywhere in the per-frame curve.
- **[O]** A new element is introduced roughly every 3–5 s (captions at 0.03, 2.50, 7.90, 11.50,
  16.33 s; unlabelled reveals at ~18.5 s and ~23 s).
- **[O]** At 25.0–25.5 s the camera slows and lets the subway train carry the motion instead.
  **[I]** This is the one moment where the subject moves rather than the camera, and it is the
  clip's single biggest "event".

## 6. Transitions and reveals

- **[O]** There are no cuts, dissolves, wipes or flashes. Every transition is achieved purely by
  moving the camera. Verified frame-by-frame at 1.00–2.30 s, 5.60–7.60 s, 21.80–23.40 s and
  28.00–29.40 s (strips in `analysis/transitions/`).
- **[O]** Reveal mechanism: objects enter frame from an edge as the camera travels. The water
  main first appears as a blue stub entering from the left at ~1.30 s and is fully framed by
  ~2.27 s.
- **[O]** Objects already revealed stay in the scene and recede — at 13.5–15.5 s the ventilation
  fan, cables and water main are all still visible together, and all of them reappear in the
  final wide at 31.00 s. **[I, high confidence]** The whole video takes place in one continuous
  piece of 3D space; nothing is ever thrown away.

## 7. Text and captions

**[O]** Timings measured per frame, using static-pixel detection (text holds still while the
continuously-moving scene does not) — `analysis/tools/caption_timing.py`:

| # | On | Off | On screen | Text |
| --- | --- | --- | --- | --- |
| 1 | 0.03 s | 1.87 s | 1.84 s | "What's under" / "this street?" (two lines) |
| 2 | 2.50 s | 3.93 s | 1.43 s | "Water main" |
| 3 | 7.90 s | 9.77 s | 1.87 s | "Power cables" |
| 4 | 11.50 s | 13.03 s | 1.53 s | "Tunnel ventilation" |
| 5 | 16.33 s | 18.53 s | 2.20 s | "Storm drain" |

- **[O]** **The final 12.9 s (18.53 s → 31.40 s) carry no captions at all.** Confirmed by two
  independent methods: the per-frame detector, and visual inspection of the 0.5 s contact sheet
  `analysis/sheets/sheetA2.png`. The sewer, the subway train and the payoff wide are all wordless.
  (A detector hit at 28.80 s is a false positive — the train's white bodywork tracking with the
  camera, ruled out by viewing frames at 29.50 s and 30.50 s.)
- **[O]** Style: heavy bold sans-serif, white fill, hard black outline plus a soft drop shadow,
  horizontally centred. Labels are one line; the opening hook is two lines with the **second line
  in amber/gold** and the first in white.
- **[O]** Captions appear and disappear by fading, roughly 0.2–0.3 s, not by cutting.
- **[O]** Captions are short: 2–3 words for labels, 4 words for the hook. They name the object;
  they never explain it.
- **[I, medium confidence]** The font is a geometric/humanist bold grotesque. I did not identify
  the exact typeface and will not guess one.

## 8. Sound

**[O]** Measured, not guessed:

- Integrated loudness **-15.3 LUFS**, loudness range 9.1 LU, true peak **-1.5 dBFS**,
  mean volume -17.7 dB.
- **No silence** anywhere: `silencedetect` at -40 dB / 0.3 s found zero segments. The bed is
  continuous for all 31.4 s.
- The waveform (`analysis/audio/waveform.png`) is an even, gently swelling bed with no
  speech-shaped gaps and no isolated transient spikes.
- The spectrogram (`analysis/audio/spectrogram.png`) shows energy concentrated below ~2 kHz with
  broadband content to a hard ~15.5 kHz ceiling (a lossy-codec artefact of this 128 kbps AAC
  copy, not a property of the original music). Regular vertical striations indicate a steady
  percussive pulse. A clear broad lift in the 1.9–5.8 kHz band begins at **~17.3 s**, suggesting
  a musical section change that lands just after the "Storm drain" caption.
- **No voiceover.** No formant structure or harmonic voice bands are present.

**[I, medium confidence]** It is instrumental music only. I could **not** reliably separate sound
effects from the music bed by spectrogram alone, so I make **no claim** about whether
object-specific SFX (water, fan, train) are present. Treat SFX as **not determined**.

## 9. Structure

**[O]**

| Phase | Time | Content |
| --- | --- | --- |
| Hook | 0.0–2.0 s | Street level, yellow taxi, question caption. Camera already diving at frame 1 |
| Beat 1 | 2.0–6.0 s | Water main |
| Lift | 6.0–7.9 s | Pull back to street, re-establish where we are |
| Beat 2 | 7.9–10.5 s | Power cables |
| Beat 3 | 10.5–13.0 s | Tunnel ventilation |
| Beat 4 | 16.0–18.5 s | Storm drain |
| Beat 5 | 18.5–22.0 s | Brick storm sewer (no caption) |
| Beat 6 | 22.5–28.0 s | Subway tunnel, train approaches and passes (no caption) |
| Payoff | 28.0–31.4 s | Decelerating pull-back to a wide showing every layer at once |

- **[O]** **It does not loop.** Mean absolute difference between the first frame and the frame at
  31.3 s is 65.7/255 — the opening close-up street and the closing wide cross-section are
  entirely different images.
- **[O]** The escalation is by scale: a pipe, then cables, then a room-sized fan, then a
  person-sized sewer, then a full subway train. The largest and most dramatic object comes last.
- **[I, high confidence]** The ending works because it rewards the question asked in the first
  two seconds with a single image containing every answer.

## 10. Recurring vs episode-specific — **[I] Interpretation throughout**

With one clip there is no evidence for this split. The following is inference only, informed by
the playbook's own format guide for 3D cutaways.

| Likely **format** (reusable) | Likely **this episode only** |
| --- | --- |
| 9:16, 30 fps, ~30 s | Street / underground-utilities subject |
| One unbroken camera move, no cuts | The specific descent-through-soil path |
| Question hook in first ~2 s | The exact wording "What's under this street?" |
| Short 2–3 word object labels, white bold with outline | The particular labels used |
| Amber second line on the hook only | — |
| Last third wordless | — |
| Escalating object scale | Pipe → cables → fan → sewer → train ordering |
| Final pull-back wide showing all layers | The specific final composition |
| One familiar object bookending the video | The **yellow taxi** |
| One small detail travelling through | The **paper boat** in the sewer |
| Continuous instrumental bed, no voiceover | The specific track |

**Off-limits for our video** (signature elements of this specific episode, named here so they are
consciously avoided): the yellow taxi, the paper boat, the "6 DOWNTOWN" train and its livery,
the brick storm sewer, the "BOOKS"/"MARKET"/"BAKERY" shopfronts, the "WEST 12 ST" street sign,
and the phrasing "What's under this street?".

## 11. Hardest to reproduce with code

1. **[I, high] Thin cable geometry and aliasing.** A suspension bridge is mostly thin lines —
   hangers and main cables. Sub-pixel-wide geometry aliases and crawls badly under a software
   rasteriser, and this is the single biggest technical risk for *this* subject. Mitigation:
   render at 2x and downsample, give cables real tube geometry with a minimum screen-space
   width, and avoid pure 1-pixel strands. Expect to spend real effort here.
2. **[I, high] Soft ambient lighting without a path tracer.** clipA's even, shadow-light look
   is deceptively hard: naive single-light shading looks harsh and plasticky. Mitigation:
   hemisphere/ambient term plus a weak directional key, plus baked or screen-space occlusion in
   the recesses.
3. **[I, high] Cutaway cut faces.** A cut-open solid must show capped faces, not a hollow shell.
   The playbook's own guide flags this. Mitigation: model cut faces explicitly, or use clipping
   planes with a stencil-filled cap.
4. **[I, medium] One continuous camera move.** With no cuts there is nowhere to hide a mistake,
   and the path must be authored as a single eased spline through the whole scene.
5. **[I, medium] Legible text at phone size** with outline and shadow, composited consistently.
6. **[I, medium] Believable scale cues.** Without a figure or vehicle for reference, a bridge
   tower reads as a toy.
7. **[I, low] Animated water** — not needed for this subject, so this risk drops away.

---

## 12. Plan for the new subject: **how a suspension bridge stands**

**Proposed format values** (reference is 720x1280; these match its aspect and frame rate):

| Setting | Proposal | Why |
| --- | --- | --- |
| Size | **1080 x 1920** | Same 9:16 as clipA, at the standard social delivery resolution |
| Frame rate | **30 fps** | Matches clipA exactly |
| Duration | **~31 s** | Matches clipA's 31.4 s and its 3–5 s beat rhythm |

**The idea.** clipA travels *down* through hidden layers. Our subject inverts that: a suspension
bridge's answer is *above* the road, so the camera follows the **load path upward and outward** —
from a vehicle's weight on the deck, up a hanger, along the main cable, over the tower, and down
into the anchorage. Same grammar (one unbroken move, escalating scale, wordless final third,
payoff wide), different direction and different subject.

**Travelling detail** (the format's "one small thing to follow", original to us): a single
**red flatbed truck** crossing the deck, present in the hook and still crossing in the final wide.
Not a taxi, and it carries meaning here — it is the load whose path we are tracing.

**Beat sheet**

| # | Time | On screen | Camera | Caption |
| --- | --- | --- | --- | --- |
| Hook | 0.0–2.3 s | Camera under the deck: road above, open water below, **nothing underneath holding it up** | Fast rise from beneath the deck, already moving at frame 1 | "Nothing holds this road up" / "from below" (2nd line amber) |
| 1 | 2.3–6.0 s | Deck and stiffening truss; the truck's weight spreads into the deck structure | Slow drift along the deck | "The deck" |
| 2 | 6.0–10.0 s | Vertical hanger cables lifting the deck | Camera rises along one hanger | "Hangers pull up" |
| 3 | 10.0–15.0 s | Main cable; every hanger hangs from it; its curve is drawn by the load it carries | Pull back to show the cable's full sweep | "The main cable" |
| 4 | 15.0–19.5 s | Cable passes over the tower saddle; tension turns into compression pressing straight down the tower into its foundation | Rise to the tower top, then descend its face | "The tower pushes down" |
| 5 | 19.5–24.5 s | The cable's far end buried in a massive concrete anchorage, holding against the pull | Travel along the cable to the shore, then into a cutaway of the anchorage block | "The anchorage holds" |
| 6 | 24.5–28.5 s | **Wordless.** The complete load path lights up as one continuous line: truck → hanger → main cable → tower + anchorage | Long pull back | *(none)* |
| Payoff | 28.5–31.0 s | Full bridge in one wide frame, truck still crossing, every element visible at once | Decelerating settle | *(none)* |

This gives 7 beats, a new element every 3–5 s, a wordless final 6.5 s, and a pull-back ending —
matching the measured rhythm of clipA without copying its content.

**Accuracy and sources.** The bridge will be an **original, illustrative** design, not a model of
any real bridge, and it will be labelled as illustrative. The physical claims in the captions are
standard structural engineering, and I will cite a named reference for each before Phase 4:

| Claim | Status |
| --- | --- |
| Deck load transfers to hangers, hangers to main cable, cable over towers to anchorages | Needs a named source |
| Main cable and hangers act in **tension**; towers act in **compression** | Needs a named source |
| A main cable under a uniform deck load takes a **parabolic** curve (a catenary is the self-weight-only case) | Needs a named source; worth stating precisely or omitting |
| Any span, height, cable diameter or weight figure | **Will be omitted** unless sourced |

I have not yet looked up sources — that belongs in Phase 4, and I will not put a number on screen
that I cannot cite.

---

## 13. Three ways to build this on this machine

Machine, measured (full detail in `analysis/ENVIRONMENT.md`): Ubuntu 24.04, Intel Xeon 2.30 GHz,
**4 cores, 15 GiB RAM, no GPU**, 61 G free, ffmpeg 6.1.1, Node 22, Python 3.13 (numpy + Pillow
only), Playwright 1.63 with bundled Chromium, Rust 1.97. **Blender is not installed.**

### Option A — Three.js in headless Chromium, frames via Playwright *(recommended)*

- **How:** build the scene with Three.js, drive time manually (fixed step, fixed seeds), screenshot
  each frame, encode with ffmpeg.
- **Verified, not assumed:** WebGL **2.0** works headless here through ANGLE on SwiftShader
  (software Vulkan), `MAX_TEXTURE_SIZE` 8192.
- **Measured throughput at 1080x1920**, raw WebGL, 20 000 triangles, 5-octave procedural fragment
  shader, draw + PNG screenshot: **202 ms/frame with the geometry filling the frame**
  (and 62 ms/frame when it covered only a sliver — I report the full-coverage figure because the
  first measurement was misleadingly cheap). That is **~3.0 min for 900 frames** at that
  complexity. A real scene with shadow mapping, more materials and 2x supersampling will be
  several times heavier; **the full-video render time is unknown** until the real scene exists.
- **Fits the reference:** clipA's look is rasteriser-class (section 3), so this targets the
  observed style rather than exceeding it.
- **Won't do well:** no path-traced soft shadows or GI; thin-cable aliasing needs explicit work;
  SwiftShader is CPU-bound, so fill rate is the budget.
- **Install cost:** `three` as a local npm package (~1–2 MB of runtime code). Small, project-local.

### Option B — Blender Python

- **Fits the reference:** Cycles would exceed clipA's look; EEVEE would be closer.
- **Blocking problems:** Blender is **not installed** (a ~300 MB+ system-wide install, which I
  would need your approval for); with **no GPU**, Cycles is very slow on 4 cores; and headless
  EEVEE needs a working GL context, which is not established on this machine.
- **[I, medium confidence]** Likely slower than Option A for a look the references do not require.
  The playbook's format guide recommends Blender for cutaways, but that guidance is based on a
  realistic target — my own frame inspection says clipA is not path-traced.

### Option C — Custom CPU rasteriser in Rust or Python/numpy

- **Pros:** total control, fully deterministic, zero install, and exact control of cable
  antialiasing (the main risk).
- **Cons:** a textured, z-buffered, shadowed renderer plus a camera-path system is a large amount
  of work before anything looks like the reference. Highest effort, highest risk of looking worse.
- **[I]** Worth keeping as a fallback if cable aliasing proves unfixable in Option A.

**Recommendation: Option A.** It matches the observed rendering class, needs only a small
project-local install, and is the only option whose throughput I have actually measured here.

---

## 14. Questions for you

1. **Bridge identity:** an original, generic suspension bridge labelled *illustrative* (my
   recommendation, and it keeps us clear of both copying and factual risk), or a specific real
   bridge with sourced figures on screen?
2. **Captions:** keep clipA's terse 2–3-word labels, or allow slightly longer ones
   ("Hangers pull up" is 3 words; "The tower pushes down" is 4) since our subject explains a
   mechanism rather than naming objects?
3. **Sound:** clipA has a continuous instrumental bed and no voiceover. I have no licensed music
   here and will not use an AI generation service. Options: (a) deliver silent, (b) I synthesise
   a simple original bed in code, (c) you supply a track you have rights to. Which?
4. **Direction:** are you happy with the upward load-path inversion, or would you rather the
   camera descend (into the foundations/caisson) to stay closer to clipA's downward motion?
5. **Duration:** ~31 s to match the reference, or shorter?

---

## 15. Files produced

| Path | What |
| --- | --- |
| `analysis/ENVIRONMENT.md` | Measured machine and toolchain capability report |
| `analysis/sheets/sheetA1.png` | Contact sheet, 0.0–15.5 s, one frame per 0.5 s, timestamped |
| `analysis/sheets/sheetA2.png` | Contact sheet, 16.0–31.0 s |
| `analysis/frames/t_*.png` | 63 timestamped sample frames at 0.5 s intervals |
| `analysis/transitions/T1_street_to_underground.png` | Frame-by-frame, 1.00–2.30 s |
| `analysis/transitions/T2_back_up_to_street.png` | Frame-by-frame, 5.60–7.60 s |
| `analysis/transitions/T4_drain_to_subway.png` | Frame-by-frame, 21.80–23.40 s |
| `analysis/transitions/T5_subway_to_final_wide.png` | Frame-by-frame, 28.00–29.40 s |
| `analysis/keyframes/k_*.png` | 8 full-resolution key frames |
| `analysis/keyframes/captions.png` | Full-resolution caption typography crops |
| `analysis/keyframes/captions_late.png` | Evidence that 18.5–31.4 s has no captions |
| `analysis/audio/waveform.png` | Stereo waveform |
| `analysis/audio/spectrogram.png` | Log-scale spectrogram with legend |
| `analysis/tools/caption_timing.py` | Per-frame caption on/off detector |
| `analysis/tools/caption_bbox.py` | Caption position/safe-area measurement |
| `analysis/tools/motion_profile.py` | Per-frame camera motion energy |
| `analysis/tools/loop_and_bbox.py` | Loop check |

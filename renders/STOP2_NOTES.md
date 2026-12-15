# STOP 2 — motion test

Delivered: `renders/motion-test-v3.mp4` (v1 and v2 kept, not overwritten).

| | |
| --- | --- |
| Size / rate | 1080x1920, 30 fps, 270 frames, 9.000 s, H.264 High, yuv420p |
| Covers | the hook, the main-cable reveal, and the cable cutaway |
| Renderer | three.js 0.182 in headless Chromium, software WebGL 2.0 (SwiftShader) |
| Audio | none yet (still an open question) |

## Measured render times

All measured on this machine (4-core Xeon 2.30 GHz, no GPU), at 1080x1920 with
2x supersampling, 18,818 triangles drawn.

| Version | Frames | Mean/frame | Median | Min | Max | Frames total | Encode | Total |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| v1 (8.0 s) | 240 | 546 ms | 536 ms | 467 ms | 749 ms | 131.1 s | 7.6 s | **139.8 s** |
| v2 (9.0 s) | 270 | 607 ms | 597 ms | 502 ms | 902 ms | 164.0 s | 8.8 s | **173.9 s** |
| v3 (9.0 s) | 270 | 622 ms | 610 ms | 512 ms | 867 ms | 167.9 s | 9.8 s | **178.9 s** |

Extrapolating to a 31 s full video at this scene complexity: roughly **11 minutes**
of render. That is an extrapolation, not a measurement — the full scene will be
heavier, so treat it as a floor, not a figure.

## Checks run on the output

- `ffprobe`: 1080x1920, 30/1 fps, 270 frames, duration exactly 9.000 s, yuv420p.
- No black frames (minimum mean frame brightness 98.2/255).
- No duplicated frames (zero identical consecutive pairs).
- Camera motion profile measured with the same script used on the reference.

## What was fixed between versions

**v1 → v2**
- Tower height was 0.32 of the span, so the cable sagged like a skipping rope.
  Span widened to 260 and the cable now reaches close to the deck at midspan,
  giving a sag ratio near 1:8.
- Land masses added under the anchorages, which previously floated in open water,
  and extended past the fog distance so their edges never show.
- Scene was too dark: hemisphere and ambient light raised, asphalt, girders,
  deck edges and water lightened.
- The truck was an invisible speck; scaled up 1.9x so it reads at phone size.
- **Cable cutaway added.** v1 was a fly-around, not a cutaway. The near main
  cable now has its casing cut away over one stretch, exposing a 127-wire bundle
  and a cut face. This is the format's defining move and v1 did not have it.

**v2 → v3 (one defect, found by measurement)**
- The camera came to a dead stop at every keyframe. Measured motion energy floor
  was **0.02/255 at 2.80 s**, against the reference's floor of **1.64** across its
  whole 31.4 s. Cause: `cameraPath.js` applied smootherstep *within* each segment,
  forcing velocity to zero at each knot. Fixed by using a linear time map over a
  C1-continuous Catmull-Rom curve, with speed shaped by keyframe spacing instead.
  Floor is now **0.50**, and the per-0.5 s profile decays smoothly from 2.81 with
  no stalls.

## What still differs from the reference format

Ordered by how much a viewer would notice. These are differences, not defects to
be apologised for — several are consequences of the subject.

1. **Detail density is far lower.** Reference frames are packed with secondary
   detail: shopfronts, hydrants, traffic lights, street trees, brickwork, lamps,
   ladders, moving water. Mine are sky, water, bridge and nothing else. This is
   the single largest visual gap and it is fixable, with work.
2. **No surface texture anywhere.** The reference uses tiled textures for soil,
   concrete aggregate and brick. Every material here is a flat colour with one
   soft specular. Procedural texturing would close much of this.
3. **Overall camera motion is ~6.5x slower.** Mean motion energy 1.78 against the
   reference's 11.57. Partly intrinsic: the reference's subject is close and fills
   the frame, so the same camera speed changes far more pixels. Closing it fully
   would mean composing much tighter, not simply moving faster.
4. **Colour is cooler and more monochrome.** The reference is warm earth tones
   with several saturated accents per beat (blue pipe, red valve, amber cables,
   yellow fan). Mine is blue-grey with a single orange accent.
5. **No recessed cutaway box.** The reference cuts a rectangular recess with lit
   inner walls and a dark back face, which is most of where its depth comes from.
   My cutaway is a tube with its casing removed, which is flatter.
6. **The subject sits small in a wide landscape.** The reference nearly always
   fills the frame with the object being named.
7. **Caption timing is slightly off its subject.** "Steel wire inside" starts at
   7.10 s, but the bundle only becomes clearly legible around 8.2 s. The caption
   currently runs ahead of what the frame shows, which needs fixing.
8. **No decelerating ending.** The reference eases hard into its final wide over
   its last 2.5 s. This test ends mid-move because it is a fragment, not a whole
   video; the full build will need the settle.
9. **The far shoreline is a flat band** with a hard top edge, and reads as dull.
10. **A slowdown at 6.0–6.5 s** where the camera reverses direction to turn back
    toward the cutaway. Visible as a brief hesitation.

### What this technology cannot close

- **Soft path-traced shadows and global illumination.** Shadows here are shadow
  maps and they do render (visible as diagonal bands cast by the hangers across
  the deck). They will not match a path tracer. The reference does not appear to
  use one either, so this is not expected to be a problem.
- **Thin cables at true scale.** Hanger radius is 0.30 units against a 15-unit
  deck, roughly 8x thicker than a real hanger relative to a real deck. At true
  proportion they would be well under a pixel and would crawl. This is an
  illustrative exaggeration and is recorded as one.
- **Tower height relative to span** is similarly exaggerated (0.26 of the span
  against ~0.07-0.10 in real bridges) so the towers read in a vertical frame.

## Assets and licences

| Asset | Source | Licence |
| --- | --- | --- |
| three.js 0.182.0 | npm | MIT |
| Inter (captions) | system font | SIL Open Font Licence 1.1 |
| DejaVu Sans (fallback) | system font | DejaVu licence (permissive) |
| All geometry, materials, water shader, sky | written for this project | — |

No stock assets, no imported models, no AI-generated video, no footage or frames
from the reference.

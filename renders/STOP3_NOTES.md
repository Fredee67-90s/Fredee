# STOP 3 — review round 1 (v3 -> v4)

Delivered: `renders/motion-test-v4.mp4`. v1, v2 and v3 all kept.
Before/after sheet: `analysis/compare/v3_vs_v4.png`.

## Issues from STOP 2, and what happened to each

| # | Issue (STOP 2 ranking) | Status | Evidence |
| --- | --- | --- | --- |
| 1 | Detail density far below the reference | **Fixed** | Traffic (34 vehicles, both directions), 5 boats, 22 cloud billboards, distant hills, tower ladders/platforms/warning lights, cable bands at every hanger. Triangles drawn went 18,818 -> 24,704. |
| 2 | No surface texture anywhere | **Fixed** | New `textures.js`: procedural concrete, darker concrete, asphalt, land, wrapped-cable and steel textures, all from a seeded PRNG. |
| 3 | Camera motion ~6.5x slower than reference | **Improved, not closed** | Mean motion energy 1.78 -> **3.64**. The floor rose to **1.82**, now above the reference's own floor of 1.64. Still below the reference's mean of 11.57. |
| 4 | Colour cooler and more monochrome | **Improved** | Warmer key light and hemisphere ground, warmer fog; traffic adds six accent colours. Still cooler overall than the reference's earth palette. |
| 5 | No recessed cutaway box | **Unchanged** | Deliberately deferred; the cable cutaway was strengthened instead. |
| 6 | Subject sits small in a wide landscape | **Fixed** | Camera is much closer throughout; compare t=5.00s in `v3_vs_v4.png`. |
| 7 | Caption ran ahead of its subject | **Fixed** | "Steel wire inside" moved from 7.10s to 7.90s, by which point the bundle is clearly legible. |
| 8 | No decelerating ending | **Unchanged** | Belongs with the payoff in Phase 4. |
| 9 | Far shoreline a flat dull band | **Improved** | Distant hills added behind the shoreline. |
| 10 | Hesitation at 6.0-6.5s where the camera doubled back | **Fixed** | Camera path is now monotonic: x decreases and z increases throughout, and the close-up is reached by narrowing the field of view rather than dollying in. Frame-stepping showed the old version barely changed between 5.90s and 6.87s. |

## Defects found and fixed during this round

- **Hard-edged pale slab across the sky.** Tracked down by elimination: not the
  hills, not the clouds, not mipmapping. A magenta-background test proved no
  geometry was involved, so it was the equirectangular background itself —
  its azimuth seam made the sampler return the gradient's average instead of
  the correct elevation, two flat regions about 35 levels of blue apart.
  Replaced with a sky dome that computes colour from the view direction, so
  there is no texture to sample. Measured after: the sky line across the frame
  is now perfectly uniform.
- **The main cable looked like corrugated hose.** The wrap texture repeated 150
  times along its length (roughly 2,400 bands) and the cable bands at each
  hanger were chunky. Repeat cut to 34, contrast halved, bands slimmed.
- **The hook contradicted its own caption.** One version framed a tower leg
  while the caption read "nothing below holds this up". The hook was moved to
  midspan, where there is genuinely nothing under the deck but open water.
- **Crash on load:** `Object.assign` onto `Object3D.position`, which is
  read-only. Fixed to use `position.set`.

## Verified on the v4 file

- 1080x1920, 30/1 fps, 270 frames, duration exactly 9.000 s, yuv420p.
- No black frames (brightness 93.4-118.6), zero identical consecutive frames.
- Motion energy: mean 3.64, min 1.82 at 6.43 s, max 5.33 at 8.00 s.

## Measured render times

| Version | Mean/frame | Median | Min | Max | Frames | Encode | Total |
| --- | --- | --- | --- | --- | --- | --- | --- |
| v3 | 622 ms | 610 | 512 | 867 | 167.9 s | 9.8 s | 178.9 s |
| v4 | **795 ms** | 767 | 645 | 1397 | 214.6 s | 13.2 s | **229.0 s** |

The added detail and texture cost about 28% more per frame. A 31 s video at
this complexity extrapolates to roughly **14 minutes**. That is an
extrapolation, not a measurement.

## Open issues, highest first

1. **The cutaway is visible from about 2.6 s but only named at 7.9 s.** In the
   reference, each hidden thing is revealed as its caption arrives. Showing the
   cut cable for five seconds before naming it spends the reveal early. Fix:
   move the cutaway further along the span, or route the camera so it comes into
   view around 7 s.
2. **The far tower still intrudes at the lower left during the hook** (clearest
   around 0.9 s). A concrete mass under the deck weakens a caption that says
   nothing is holding the road up from below. Fix: tilt the hook up slightly, or
   shift it further from the tower.
3. **Composition is now busy at 5-7 s.** Hangers cross the frame repeatedly and
   the cable, bundle and traffic compete. Needs checking at phone size.
4. **Camera motion is still well short of the reference** (3.64 against 11.57).
5. **No recessed cutaway box**, which is where much of the reference's depth
   comes from.
6. **Traffic reads as toy-like** at close range: simple boxes with no wheels
   arches or detail.

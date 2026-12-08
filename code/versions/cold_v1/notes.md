# 03_cold v1 - "There Is No Such Thing As Cold"

53.75 s | 192 words | 3.57 words/s | 14 takes | ASL 3.84 s | 1613 frames @ 540x960

Narration: Kokoro am_fenrir, speed 0.94, loudnormed to -16 LUFS (`public/voice_cold.wav`).
The timeline is built from the real recording, so every camera move lands on the word it
belongs to rather than on an estimate: `shots 10 words 192 caps 76 dur 53.75 unmapped 0 misheard 0`.

## Checks (code, not eye)

| check | result | The Nine at ship |
|---|---|---|
| gates (LOGIC/FLOOR/CAMIN/CAMFACE/CROP/OCCL/FGBLOCK + soft) | PASS hard=0 waived=0 warnings=0 | PASS hard=0 warnings=2 |
| shake (image acceleration of the subject anchor) | rms 0.25 px, max 2.59 px | rms 0.53, max 3.93 |
| typecheck | 0 errors beyond the kit-wide baseline | baseline |

The 363 `JSX.IntrinsicElements` and 16 `process` errors are kit-wide: `npm run typecheck` on
02_the_nine reports the identical set. They are not introduced by this video.

## What the probe stills caught that the gates could not

Rendering 20 stills across all 14 takes BEFORE the full render found seven faults. None of
them is visible to a geometric check, because in every case the camera was pointed correctly
at a target that was wrong, missing, or indistinguishable from the shot next to it.

1. **The first frame of the film was blank white.** The hook framed `prop:badge` in CU, and
   no badge mesh existed - only a position constant. Added the badge; opened on the drum.
2. **The "minus twelve" beat never showed the gauge.** The dial was drawn at local y 0.20,
   ankle height, while `DIAL` aimed the camera at y 1.20. The crux of the explanation was a
   shot of empty enamel.
3. **Ten seconds of three near-identical drum shots.** All were shot down from el 14-20, which
   frames the drum against the blank white cabinet lid. Fixed by dropping to eye level so the
   drum reads against the wall, and by varying SIZE rather than azimuth: the drum is a cylinder
   of revolution, so a new azimuth produces the identical picture.
4. **The wide shots read as a doll house in open sky.** A WS of a *group* in a 9:16 frame drove
   the camera to z=+7.1 and z=+9.1 - metres outside the set, looking in over the wall. A 9:16
   frame tolerates a big vertical fov (76 vertical is only ~47 horizontal), so widening the lens
   brings the camera back inside the room: 3.5 m and 4.2 m. A pressed-tin ceiling closes the box.
5. **The kettle was an unreadable dark blob** - a bare chrome cylinder at MCU. Rebuilt with a
   body, shoulder, spout, handle and knob in red enamel, which reads against the black stove.
6. **The milk bottle clipped to a featureless white column.** `#f8f4ea` lands in the top band of
   the toon ramp. Milk-glass `#93aaa6` plus a red cap.
7. **A second of film was spent panning across empty wallpaper** between the bottle and the
   chart. Split into its own take, so it is a cut.

## Render notes

The software-GL renderer in this container corrupts roughly 6% of frames by splicing a copy of
part of the picture into the same frame. TWO independent detectors are required, and the
thirds-tiling test written for The Nine does NOT work here - the bands do not align to thirds,
and it flagged zero of 1613. The two that work:

- `fixframes.sh` - neighbour ratio: a corrupt frame differs from its predecessor far more than
  the predecessor differs from its successor, because the change reverts. 76 flagged.
- `dup.py` - intra-frame duplication: a band of rows appears twice within the same frame at
  different heights. 96 flagged. Independent of any neighbour comparison.

A horizontal-seam test was tried and rejected: the wall chart's own borders are seams, so it
flagged 100-frame runs of clean chart footage.

73 frames agreed; the union of 99 was re-rendered one at a time, which has never produced a
bad frame.

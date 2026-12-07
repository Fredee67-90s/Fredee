# v2 — "The Nine"

54.12 s · 184 words · 3.40 words/s · 11 takes · ASL 4.92 s · 1080x1920 @30

Gates: **PASS — hard 0, waived 0, warnings 21** (down from 23)

## What v2 fixes
v1 passed every gate and still had a pacing problem the gates cannot see:
**dead holds**. Read as a contact sheet, whole seconds of the film had nothing
moving in the frame. All of this was fixed with camera keys, not re-staging.

| beat | v1 | v2 |
|---|---|---|
| `chain` 39.4-44.8 | **5.4 s on one MS of the boss**, only his arms move | MS -> MCU on "beneath" -> his own board on "honest prices", pushing through "became twenty" |
| `three` 19.9-24.1 | **4.2 s on the same price card** | the 3 on "three ninety-nine", the raised cents on "dollars and ninety-nine", the 3 again on "It is three." |
| `noproof` 11.5-15.3 | **3.8 s of the grocer standing still**; the 1880s newspaper (the proof) arrived after the line ended | on the paper at "printing", tightening into the column of 99c prices on the date |
| `karma` 46.5-48.6 | 2.1 s wide, the boss a speck | WS -> FS: him and the board, both readable |
| `mythprice` 9.6 | "so the register" played over **bare wall** | lands on the word, on the two of them |
| `hook` 0.2-3.0 | 2.8 s on the card, read as a freeze | push 1.06 -> 1.14 |
| `catalog` 25.2-27.2 | near-static 2.1 s wide | push 1.04 -> 1.12 |
| `read` 18.2-18.5 | "Left to right," played over bare aisle | the move leaves the digit on "Left" and reaches the whole price on "right," |

## Two root causes
1. **`lead` is how long BEFORE the word the move starts; `dur` is how long it
   runs.** The kit default (`lead 0.3 / dur 0.8`) therefore settles *half a
   second after* the word. That is fine on a slow beat and wrong on a fast one.
   Where words are 0.3-0.6 s apart — the `everywhere` triple, `read`, `three` —
   the camera was still travelling when the next word arrived, so the frame was
   bare wall on the line it was meant to illustrate. `lead = dur` lands it on
   the word.
2. **The sub-card framings were guessed coordinates.** The hero card plane is
   0.31 x 0.23 m painted from a 512 x 384 canvas, so the big "3" sits at
   (-0.984, 1.054) and the raised cents "99" at (-0.912, 1.100), z -4.19. The
   guessed points were 7 cm off, which put the cents ECU on blank card with one
   digit falling off the edge. Measured off `drawPrice` + the mesh in `set.tsx`.

Also: the pull-back in `three` was keyed to "files", which started it 0.03 s
after the 3 landed and swallowed the beat's punchline. Keyed to "moves".

## Accepted warnings
- 18 x EDGE `goldman face cut by the frame edge` on the two counter shots. He
  is framed hard left on purpose so the till and the price card own the frame.
- 3 x OFFC, one frame each, mid-travel.

## Lite vs Full
`lite_vs_full.jpg` — the same three frames in both tiers. Full adds face
shading and brush line weight: softer modelling on the faces, and the grocer's
spectacles read properly instead of as a hard brow. **Recommended: Full.**
Both are shippable; Lite renders faster.

## Still open
Timings are estimated from the script (`estimate_timeline.py`, 6.5 cps) and
there is no voice track yet (`AUDIO = {voice: null, bed: null}`). Record the VO
and regenerate `timeline.ts` with `timeline.py`: every camera key is keyed to a
word, so the whole camera plan follows the real timings automatically.

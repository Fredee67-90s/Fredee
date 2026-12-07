# v1 — "The Nine"

54.12 s · 184 words · 3.40 words/s · 11 takes · ASL 4.92 s · 1080x1920 @30

Gates: **PASS — hard 0, waived 0, warnings 23**
(21 x EDGE "goldman face cut by the frame edge" across the two counter shots,
kept on purpose: he is deliberately framed hard left so the till and the price
card own the frame; 2 x OFFC, one frame each, mid-whip in the `everywhere`
triple.)

## What this version is
The script the user approved, staged in the grocery + downtown kits, with the
camera plan from `references/03_CAMERA_GRAMMAR.md`. All framing was verified by
rendering stills and reading them as contact sheets, not by eye on the timeline.

## Fixed before v1, found by reading the sheets (not catchable by the gates)
1. **Cast scale.** Characters are ~1.25 m tall (heads at y ~ 1.08). Every prop
   had been placed at 1.45-1.8 m and floated above the cast; the 1.05 m counter
   sat at head height. All props dropped to ~1.0-1.2 m, rack/barrel/sign posts
   shortened, counter beat restaged to shoot *along* the counter.
2. **Dress tags were mounted behind the dresses** (tag z 4.70 vs dress z 4.84,
   street is +z), so every $34/$39/$44 close-up rendered as a flat colour field.
   Tags moved to z 4.95, the street side of the rail.
3. **A leftover "HELP WANTED / CART PUSHERS" sign** from the kit's other story
   sat behind the grocer on `noproof`. Camera turned to az -120.
4. **The hanging till card was one-sided**, so the final push from inside the
   shop would have shown its back. Made two-sided; `last1` set to az 185 so the
   nine is foreground and the queue is behind it.
5. **The final push never landed** — lead 0.3 / dur 0.9 started it at 53.6 s and
   ended at 54.5 s, past END 54.12. Now lead 0.9 / dur 0.85.
6. **A 4.3 s dead hold** on the $44 tag through the `digit` beat. Replaced with
   a pull back to all three prices on "the price", then an ECU that settles on
   the word "digit" (lead 0.5 = dur 0.5).
7. **The `everywhere` triple arrived late.** "Shelf tags / Menus / Gas signs" are
   0.46 s and 0.61 s apart, and the travels were 0.8 s long with 0.25 s lead, so
   each sign reached the frame *after* its word — "menus." and "gas signs." both
   played over blank wall. Travels cut to 0.25 s whips that settle on the word.
8. **The till card now flips to 99c on the word** ("ninety-nine"), not a beat
   after it, so the penny coming off the 1 is readable.
9. **`karma` widened to WS** so the chain's round-number board fits beside the
   boss instead of being cut by the frame.

## Known / accepted
- Timings are estimated from the script (`estimate_timeline.py`, 6.5 cps). No
  voice track yet: `AUDIO = {voice: null, bed: null}`. Record the VO and
  regenerate `timeline.ts` with `timeline.py` before the final render — every
  camera key is keyed to a word, so they follow the real timings automatically.
- `catalog` is one 10.85 s take with six camera keys; it is a continuous travel
  tag-to-tag, not a static hold.

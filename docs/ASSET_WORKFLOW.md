# Asset workflow

## Current state: no usable artwork in the project

Two things were supplied so far. Neither contains usable sprite data:

| Supplied | What it actually is | Usable? |
|---|---|---|
| `...NZC_Sprites_80....url` | A 425-byte Windows shortcut pointing at a DeviantArt page | **No** — zero pixel data |
| Screen recording (9.2 s) | Anime footage of the final-battle clash | **No** as sprites — useful as *direction* reference |
| Preview image | JPEG, 182 × 1684, RGB, no alpha, ~45k colours | **No** — see below |

The preview image fails three independent tests for pixel-art source material:

- **JPEG, so no alpha channel.** Every sprite sits on a baked-in blue
  background instead of transparency.
- **Lossy compression.** ~45,000 unique colours in what should be a limited
  palette means colour boundaries are smeared, so pixels cannot be recovered
  cleanly.
- **Downscaled.** The filename indicates a 798 × 4593 original; this is
  182 × 1684, and not even a uniform reduction. The pixel grid is destroyed.

Running `tools/inspect_sprites.py` on it finds 11 smeared blobs rather than
clean frames, which confirms it cannot be sliced.

## What is needed

Download the original PNG from the source page yourself and place it in
`assets/characters/naruto/` (and Sasuke's in his folder). It was not fetched
automatically, per the project rule against downloading character assets on
your behalf.

Then:

```bash
python3 tools/inspect_sprites.py assets/characters/naruto/sheet.png
python3 tools/inspect_sprites.py assets/characters/naruto/sheet.png --export /tmp/frames/
```

This reports the real dimensions, transparency, and the measured frame
boundaries — it does not assume a grid, and it does not invent animation names.

## Mapping artwork into the game

1. Build a `SpriteFrames` resource from the sliced frames.
2. Open the character's `*_sprite_set.tres` and assign it to `sprite_frames`.
3. Fill `animation_map` with logical key → animation name:

```gdscript
{ "idle": "idle", "walk": "walk", "run": "run_lean" }
```

4. Set `direction_mode` to match the facings the art genuinely covers
   (`SIDE_ONLY`, `FOUR_WAY`, `EIGHT_WAY`). The movement code already handles
   all three; it mirrors for left when the art is side-only.
5. Set `pivot_offset` so the feet sit on the node origin — depth sorting and
   collision both key off that.
6. Record the licence terms in `source_notes`.

Nothing else has to change. No gameplay code references a raw animation name.

## Animation inventory

Movement (required):

| Key | Naruto | Sasuke |
|---|---|---|
| `idle` | missing | missing |
| `walk` | missing | missing |
| `run` | missing | missing |

`run` must be Naruto's signature forward-lean, arms-trailing sprint, and a
separate upright sprint for Sasuke. They are distinct resources, so this cannot
happen by accident — but it does have to be mapped deliberately.

Clash (required before the sequence will play): `clash_windup`,
`clash_strike`, `clash_block`, `clash_deflect`, `clash_counter`,
`clash_clinch`, `clash_win`, `clash_lose`, `knockback` — **for both
characters**.

Optional, degrade gracefully if absent: `turn`, `skid`, `recover`.

## Why the clash will not play yet

`ClashSequence` checks both characters against the keys the choreography needs
*before* starting. If any are missing it refuses, logs exactly which are
absent, and **does not consume the once-per-match flag**. It will not dress up
idle frames as a clash.

During development it instead plays a short, clearly-labelled *detection
diagnostic* (freeze + shake + an on-screen notice naming the missing keys) so
the trigger conditions can still be verified. That diagnostic is not the clash
and is never presented as one.

## Choreography reference

Timing read off the supplied reference footage (frames sampled at 4 fps):

| Phase | Duration |
|---|---|
| Approach / converge | ~3.0 s |
| **Contact — the fist exchange** | **~1.0 s** |
| Reaction close-ups | ~2.5 s |
| Separation, shockwave | ~2.0 s |

The implemented beat timeline totals ~1.3 s of exchange, deliberately matching
that ~1 s of actual trading rather than becoming a cutscene. The reference also
pushes the camera in hard at contact; `ClashSequence.clash_zoom` reproduces
that. Beats live in `ClashChoreography` and are data, so they can be retimed in
the inspector once real frames exist.

## Licensing — separate from the technical problem

This is a non-technical note and does not affect any of the above.

The intended sheet is a fan-made work hosted on DeviantArt, derived from
characters owned by their rights holders. Two layers sit on top of each other:
the underlying character IP, and the spriter's own rights in the sheet they
authored. "NZC"-style MUGEN sheets are also frequently edited from assets
ripped from official games, so a "by me" credit may not describe the whole
file — the source page's own description is worth reading.

For a private, non-commercial prototype the practical risk is low, which is the
stated scope here. None of that amounts to a licence, and it does not extend to
release, distribution or commercial use. If this is ever to go further than a
local prototype, both layers need clearing — or the movement system is designed
so original artwork can replace the sprites with no code changes.

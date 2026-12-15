# STOP 4 — the full video

**Deliverable: `renders/bridge-final-v2.mp4`** — 1080x1920, 30 fps, 31.000 s,
H.264 High / yuv420p, AAC-LC 48 kHz stereo at about -16.5 LUFS.

Earlier versions kept, not overwritten: `full-v1.mp4` (silent render),
`bridge-final-v1.mp4` (first mux), and every motion test `v1`–`v6`.

## Beat sheet as built

Video time. The narration (`audio/take_B_v3c.mp3`) is laid in at +0.35 s, and
every beat was placed against the measured gaps in that recording, not guessed.

| Beat | Time | Narration | On screen | Caption |
| --- | --- | --- | --- | --- |
| Hook | 0.0–4.4 | "Nothing under this road is holding it up. Nothing at all." | Under the deck at midspan, open water below, red truck already crossing | "Nothing below / holds this up" 0.3–3.7 |
| Deck | 4.4–6.4 | "The weight sits on the deck" | Rise past the deck edge, traffic both ways | "The deck" 4.5–6.2 |
| Hangers | 6.4–9.1 | "…a line of steel hangers lifts it" | Climbing the hanger line | "Steel hangers" 6.55–8.7 |
| Cable | 9.1–15.4 | "…one main cable… carries the whole load, purely in tension" | Cable sweep, then the wire-bundle cutaway | "The main cable" 9.2–11.7; "Pure tension" 14.25–15.45 |
| Towers | 15.4–19.9 | "It runs over the towers, pressing them straight down into the rock" | Cable over the saddle, tower at full height | "The towers" 17.2–19.4 |
| Anchorage | 19.9–25.1 | "At each end, it's anchored in a block of concrete sunk deep into the ground" | Travel to the open anchorage chamber, cable splaying into strands | "The anchorage" 23.0–25.3 |
| Payoff | 25.1–29.4 | "So the road hangs from the sky. And the ground holds the rope." | Long pull back; the whole bridge in one frame | *(wordless)* |
| Ending | 29.4–31.0 | *(silence)* | Settling on the wide | *(wordless)* |

Wordless for the final 5.7 s, and no caption after 25.3 s. The reference goes
wordless for its last 12.9 s; this one has narration to carry instead.

## Checks run on the final file

| Check | Result |
| --- | --- |
| Container / codecs | MP4, H.264 High, yuv420p, AAC-LC — accepted by the usual social platforms |
| Duration | exactly 31.000 s, 930 frames at 30/1 fps |
| Black frames | none (brightness range 71.3–128.7 of 255) |
| Duplicate frames | none (zero identical consecutive pairs) |
| Motion pops | none (no frame exceeds 2.6x its local median motion) |
| Motion profile | mean 3.86, min 1.35 at 5.10 s, max 8.38 at 15.87 s |
| Flicker | largest frame-to-frame brightness change 2.47/255 |
| Audio loudness | -16.5 LUFS integrated, true peak -4.3 dBFS |
| Audio sync | narration laid at a fixed offset, no drift possible: it is one continuous file muxed against a constant-rate video |
| Captions vs picture | every caption checked against rendered frames — see below |

### Caption accuracy

Each caption was checked against the frames it appears over, not against the
plan. Two were wrong on the first full render and were fixed:

- **"The anchorage"** was up from 20.3 s, while the shot was still on the
  tower; the anchorage is not readable until about 23 s. Moved to 23.0–25.3 s.
- **"The towers"** was up from 15.95 s, before the tower had entered frame.
  Moved to 17.2–19.4 s.

### Factual claims

The bridge is **original and illustrative** — not a model of any real structure
— and carries no figures at all. Every claim made on screen or in the narration
is a general property of suspension bridges:

| Claim | Where |
| --- | --- |
| Nothing supports the deck from beneath between the towers | hook |
| Deck load is carried up by hangers to the main cable | beats 2–3 |
| The main cable works in tension | "Pure tension" |
| The towers work in compression, carrying load straight down | beat 4 |
| The cable is anchored at each end in a concrete anchorage | beat 5 |
| The main cable between towers takes a parabola under a deck load spread evenly along the horizontal | built into the geometry (`mainSpanCableY`), not stated on screen |

No span, height, weight or cable-diameter figure appears anywhere, because none
could be sourced for a bridge that does not exist.

## Measured render times

All on this machine: 4-core Xeon 2.30 GHz, **no GPU**, software WebGL.

| Stage | Measured |
| --- | --- |
| Full render, 930 frames | **631.5 s** (mean 679 ms/frame, median 649, min 431, max 1489) |
| Encode | 34.2 s |
| Total for one full pass | **666.8 s — about 11 minutes** |
| Audio preparation and mux | under 5 s |

The per-frame cost climbs through the video, from about 500 ms early to 1346 ms
at the widest shots, because the final pull-back puts far more of the scene
inside the frustum.

The first full pass (`full-v1.mp4`) took 659.6 s; the corrected pass took
666.8 s. Both are measured, not estimated.

## Known weaknesses

Honest list, most noticeable first.

1. **There is no music.** The reference carries a continuous instrumental bed;
   this has narration over silence. That is a real gap and it is audible. The
   music question was never settled, and I did not want to add a bed you had
   not asked for.
2. **Detail density is still below the reference.** It has traffic, boats,
   clouds, hills and tower dressing now, but the reference packs far more into
   every frame.
3. **Camera motion is well short of the reference**: mean energy 3.80 against
   11.57, measured the same way. Partly intrinsic — the reference's subject
   fills the frame, so the same camera speed moves many more pixels.
4. **The shoreline reads as a flat pale wedge** whenever it is in shot,
   especially 20–26 s.
5. **The hook is still among the slower stretches** (motion floor 1.35 at
   5.10 s, against 0.76 at 0.93 s before the fix), where the reference's hook is the *fastest* thing in its clip
   (31.69 at 0.57 s). It was quickened between v1 and v2 but not reversed.
   With narration carrying the opening this is defensible, but it is a real
   divergence from the format.
6. **Illustrative exaggerations**, recorded rather than hidden: tower height is
   about 0.26 of the main span where real suspension bridges are nearer
   0.07–0.10, and hangers are roughly eight times thicker relative to the deck
   than real ones. Both are needed to read in a 9:16 frame.
7. **No motion blur and no depth of field** — deliberate; neither appears in
   the reference.
8. **Voiceover licensing is unconfirmed.** See `audio/ASSETS.md`.
9. **I have not heard the narration.** Loudness, pacing, pauses and sync offset
   are measured. Whether the delivery sounds right needs a listener.

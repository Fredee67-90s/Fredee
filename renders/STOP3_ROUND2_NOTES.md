# STOP 3 — review round 2 (v4 -> v5)

Delivered: `renders/motion-test-v5.mp4`. v1-v4 all kept.
Before/after: `analysis/compare/v4_vs_v5_fixes.png`; contact sheet
`analysis/compare/v5_sheet.png`.

Two issues were asked for. Both came from the same cause: the camera looked
*along* the span from the first frame, so the cutaway sat in view the whole
time and a tower always closed off the end of the shot. The move now starts
looking **across** the bridge at midspan and pans along it.

## 1. Cutaway reveal timing — fixed

| | v4 | v5 |
| --- | --- | --- |
| Cutaway first visible | ~2.6 s | **7.00 s** (cut-face ring entering frame left) |
| Caption "Steel wire inside" begins | 7.90 s (fade from 7.65) | 7.60 s (fade from **7.35**) |
| Gap between appearing and being named | **5.3 s** | **0.35 s** |

Measured by stepping frames at 10 fps through 6.40–7.80 s. The cutaway was
also moved into the gap between the hanger stations at x=-104 and x=-96, so
no hanger or cable band crosses the exposed bundle.

## 2. Tower in the hook — fixed

Framing the hook across the span puts both towers roughly 70 degrees off
axis, well outside a 27-degree horizontal field of view, so neither appears.
The hook now shows the deck above, open water below and nothing between,
which is what the caption claims.

Getting there took three attempts, each judged on rendered frames:
- looking across but too close — the deck filled the frame and the bridge
  stopped being readable;
- pulled back but tilted too far up — the frame showed only sky beneath the
  deck, never the water, so "nothing below" had nothing to read against;
- pulled back and levelled, with the camera between deck and water — deck
  above, water below, which is the version shipped.

A side effect: framing across also keeps the shoreline out of shot. It had
been showing as a pale slab apparently floating above the water (its bright
top surface overhanging a cliff face 216 units away).

## Verified on v5

- 1080x1920, 30/1 fps, 270 frames, duration exactly 9.000 s, yuv420p.
- No black frames (brightness 96.0–122.2), zero identical consecutive frames.
- Motion energy: mean **4.21** (v4 3.64, v3 1.78), min **2.36**, max 7.48.
  The floor stays above the reference's own floor of 1.64. The mean is still
  well short of the reference's 11.57.

## Measured render times

| Version | Mean/frame | Median | Min | Max | Frames | Encode | Total |
| --- | --- | --- | --- | --- | --- | --- | --- |
| v4 | 795 ms | 767 | 645 | 1397 | 214.6 s | 13.2 s | 229.0 s |
| v5 | **542 ms** | 526 | 386 | 893 | 146.5 s | 9.7 s | **157.1 s** |

v5 is faster despite holding the same scene: the camera sits further from the
detail-heavy deck, so frustum culling drops far more of it (10,940 triangles
drawn against 24,704).

## Still open

1. The shoreline reads as a flat pale wedge whenever it is in shot (5.5–8.5 s).
2. Composition from 6.5 s on is mostly sky with two cables; the lower third
   carries the deck and traffic, the rest is empty.
3. Camera motion remains well short of the reference (4.21 against 11.57).
4. No recessed cutaway box.
5. Traffic reads as toy-like at close range.
6. The towers are never seen in this 9 s test, so the viewer does not yet see
   what the cables hang from. That belongs to beat 4 of the full video.

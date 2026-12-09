#!/usr/bin/env python3
"""Key a flat sheet background to transparency and slice it into frames.

Many fan sprite sheets ship on a solid background colour rather than with a
real alpha channel. This keys that colour out, then finds the actual frame
boundaries by scanning content islands -- it does not assume a uniform grid,
because these sheets rarely have one.
"""
from __future__ import annotations
import argparse, json, sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:
    sys.exit("Pillow required: pip install Pillow")


def key_background(im: Image.Image, bg=None, tol: int = 0) -> tuple[Image.Image, tuple]:
    """Return an RGBA copy with the background colour made transparent."""
    im = im.convert("RGBA")
    px = im.load()
    w, h = im.size
    if bg is None:
        corners = [px[0, 0][:3], px[w - 1, 0][:3], px[0, h - 1][:3], px[w - 1, h - 1][:3]]
        bg = max(set(corners), key=corners.count)
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if abs(r - bg[0]) <= tol and abs(g - bg[1]) <= tol and abs(b - bg[2]) <= tol:
                px[x, y] = (0, 0, 0, 0)
    return im, bg


def build_mask(im: Image.Image):
    a = im.split()[-1].load()
    w, h = im.size
    return [[a[x, y] > 8 for x in range(w)] for y in range(h)], w, h


def bands(mask, h, min_gap=3):
    rows = [any(r) for r in mask]
    out, start, gap = [], None, 0
    for y in range(h):
        if rows[y]:
            if start is None: start = y
            gap = 0
        else:
            if start is not None:
                gap += 1
                if gap >= min_gap:
                    out.append((start, y - gap)); start = None
    if start is not None: out.append((start, h - 1))
    return out


def frames_in_band(mask, y0, y1, w, min_gap=3):
    cols = [any(mask[y][x] for y in range(y0, y1 + 1)) for x in range(w)]
    boxes, start, gap = [], None, 0
    for x in range(w):
        if cols[x]:
            if start is None: start = x
            gap = 0
        else:
            if start is not None:
                gap += 1
                if gap >= min_gap:
                    boxes.append((start, x - gap)); start = None
    if start is not None: boxes.append((start, w - 1))
    out = []
    for x0, x1 in boxes:
        ys = [y for y in range(y0, y1 + 1) if any(mask[y][x] for x in range(x0, x1 + 1))]
        if ys and (x1 - x0) > 2 and (ys[-1] - ys[0]) > 2:
            out.append((x0, ys[0], x1, ys[-1]))
    return out


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("sheet", type=Path)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--tol", type=int, default=0)
    ap.add_argument("--min-gap", type=int, default=3)
    ap.add_argument("--keyed-name", default="sheet_keyed.png")
    args = ap.parse_args()

    im = Image.open(args.sheet)
    keyed, bg = key_background(im, tol=args.tol)
    args.out.mkdir(parents=True, exist_ok=True)
    keyed_path = args.out / args.keyed_name
    keyed.save(keyed_path)

    mask, w, h = build_mask(keyed)
    opaque = sum(sum(1 for v in row if v) for row in mask)
    print(f"source      {args.sheet}  {im.size[0]}x{im.size[1]}")
    print(f"background  {bg} keyed out (tolerance {args.tol})")
    print(f"opaque px   {opaque} ({100.0*opaque/(w*h):.1f}% of sheet)")
    print(f"keyed sheet {keyed_path}\n")

    report = []
    for i, (y0, y1) in enumerate(bands(mask, h, args.min_gap)):
        fs = frames_in_band(mask, y0, y1, w, args.min_gap)
        if not fs:
            continue
        ws = [b[2] - b[0] + 1 for b in fs]
        hs = [b[3] - b[1] + 1 for b in fs]
        print(f"  band {i:>2}  rows {y0:>4}-{y1:<4}  {len(fs):>2} frames  "
              f"w {min(ws)}-{max(ws)}  h {min(hs)}-{max(hs)}")
        bd = args.out / f"band{i:02d}"
        bd.mkdir(exist_ok=True)
        for j, (x0, by0, x1, by1) in enumerate(fs):
            keyed.crop((x0, by0, x1 + 1, by1 + 1)).save(bd / f"{j:02d}.png")
        report.append({"band": i, "rows": [y0, y1], "frames":
                       [{"x0": b[0], "y0": b[1], "x1": b[2], "y1": b[3]} for b in fs]})
    (args.out / "frames.json").write_text(json.dumps(report, indent=2))
    print(f"\nframe data -> {args.out / 'frames.json'}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

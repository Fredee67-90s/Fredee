#!/usr/bin/env python3
"""Inspect a sprite sheet before it is sliced.

Phase 1 of the project README requires reporting what a sheet ACTUALLY
contains -- real dimensions, transparency, and the true arrangement of frames --
rather than assuming a grid. This finds the sprite islands by scanning the
alpha channel, groups them into rows, and reports what it measured.

Usage:
    python3 tools/inspect_sprites.py path/to/sheet.png
    python3 tools/inspect_sprites.py path/to/sheet.png --export out_dir/

It reports facts. It does not guess animation names.
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:
    sys.exit("Pillow is required:  pip install Pillow")


def load(path: Path) -> Image.Image:
    im = Image.open(path)
    return im


def alpha_mask(im: Image.Image, bg_tolerance: int = 10):
    """Return a 2D list of booleans: True where a pixel is sprite content.

    Prefers a real alpha channel. Falls back to treating the most common
    corner colour as the background, which is what flat-background rips need.
    """
    if im.mode in ("RGBA", "LA"):
        a = im.convert("RGBA").split()[-1]
        px = a.load()
        w, h = im.size
        return [[px[x, y] > 8 for x in range(w)] for y in range(h)], "alpha channel"

    rgb = im.convert("RGB")
    px = rgb.load()
    w, h = im.size
    corners = [px[0, 0], px[w - 1, 0], px[0, h - 1], px[w - 1, h - 1]]
    bg = max(set(corners), key=corners.count)

    def is_bg(c):
        return all(abs(c[i] - bg[i]) <= bg_tolerance for i in range(3))

    return [[not is_bg(px[x, y]) for x in range(w)] for y in range(h)], f"flat background {bg}"


def row_bands(mask, h, w, min_gap=2):
    """Horizontal bands of rows that contain any content."""
    rows = [any(mask[y]) for y in range(h)]
    bands, start, gap = [], None, 0
    for y in range(h):
        if rows[y]:
            if start is None:
                start = y
            gap = 0
        else:
            if start is not None:
                gap += 1
                if gap >= min_gap:
                    bands.append((start, y - gap))
                    start = None
    if start is not None:
        bands.append((start, h - 1))
    return bands


def islands_in_band(mask, y0, y1, w, min_gap=2):
    """Vertical splits inside one band -> individual frame boxes."""
    cols = [any(mask[y][x] for y in range(y0, y1 + 1)) for x in range(w)]
    boxes, start, gap = [], None, 0
    for x in range(w):
        if cols[x]:
            if start is None:
                start = x
            gap = 0
        else:
            if start is not None:
                gap += 1
                if gap >= min_gap:
                    boxes.append((start, x - gap))
                    start = None
    if start is not None:
        boxes.append((start, w - 1))
    # Tighten each box vertically.
    tight = []
    for x0, x1 in boxes:
        ys = [y for y in range(y0, y1 + 1) if any(mask[y][x] for x in range(x0, x1 + 1))]
        if ys:
            tight.append((x0, ys[0], x1, ys[-1]))
    return tight


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("sheet", type=Path)
    ap.add_argument("--export", type=Path, default=None,
                    help="write each detected frame as a numbered PNG")
    ap.add_argument("--min-gap", type=int, default=2,
                    help="blank pixels needed to separate frames (default 2)")
    args = ap.parse_args()

    if not args.sheet.exists():
        return print(f"No such file: {args.sheet}") or 2

    im = load(args.sheet)
    print("=" * 64)
    print(f"FILE        {args.sheet}")
    print(f"FORMAT      {im.format}")
    print(f"MODE        {im.mode}")
    print(f"SIZE        {im.size[0]} x {im.size[1]}")
    has_alpha = im.mode in ("RGBA", "LA") or (im.mode == "P" and "transparency" in im.info)
    print(f"TRANSPARENT {'yes' if has_alpha else 'NO - needs a transparent background'}")
    colours = len(im.convert('RGB').getcolors(maxcolors=1 << 24) or [])
    print(f"COLOURS     {colours}")
    if im.format == "JPEG":
        print("  !! JPEG is lossy and has no alpha. Pixel art must be PNG.")
    if colours > 4000:
        print("  !! Very high colour count for pixel art - likely rescaled or recompressed.")
    print("=" * 64)

    mask, source = alpha_mask(im)
    w, h = im.size
    print(f"Content detected via: {source}\n")

    bands = row_bands(mask, h, w, args.min_gap)
    print(f"{len(bands)} row band(s) found:\n")
    total = 0
    if args.export:
        args.export.mkdir(parents=True, exist_ok=True)
    for i, (y0, y1) in enumerate(bands):
        boxes = islands_in_band(mask, y0, y1, w, args.min_gap)
        total += len(boxes)
        heights = {b[3] - b[1] + 1 for b in boxes}
        widths = {b[2] - b[0] + 1 for b in boxes}
        print(f"  Band {i:>2}: rows {y0:>5}-{y1:<5} | {len(boxes):>3} frame(s) "
              f"| w {min(widths) if widths else 0}-{max(widths) if widths else 0} "
              f"h {min(heights) if heights else 0}-{max(heights) if heights else 0}")
        if args.export:
            for j, (x0, by0, x1, by1) in enumerate(boxes):
                im.crop((x0, by0, x1 + 1, by1 + 1)).save(
                    args.export / f"band{i:02d}_frame{j:03d}.png")
    print(f"\nTOTAL detected frames: {total}")
    if args.export:
        print(f"Exported to: {args.export}")
    print("\nNOTE: these are measured content islands, not named animations.")
    print("Identify which band is idle / walk / run by eye before mapping them.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

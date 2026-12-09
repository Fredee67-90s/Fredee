#!/usr/bin/env python3
"""Pack chosen frames into a uniform, feet-aligned animation sheet.

Sprite sheets store frames tightly cropped at different sizes. Playing those
back directly makes a character jitter, because every frame has a different
origin. This repacks selected frames into one grid with a single cell size and
aligns each frame on its FOOT CENTROID, so the feet stay planted and the
sprite sits correctly on the arena floor.

Input is the keyed sheet plus frames.json from slice_sheet.py.
"""
from __future__ import annotations
import argparse, json, sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:
    sys.exit("Pillow required")


def foot_anchor(im: Image.Image) -> tuple[int, int]:
    """Horizontal centre of the lowest slice of opaque pixels, plus its bottom."""
    a = im.split()[-1].load()
    w, h = im.size
    rows = [y for y in range(h) if any(a[x, y] > 8 for x in range(w))]
    if not rows:
        return w // 2, h
    bottom = rows[-1]
    lo = max(bottom - max(2, (bottom - rows[0]) // 4), rows[0])
    xs = [x for y in range(lo, bottom + 1) for x in range(w) if a[x, y] > 8]
    cx = (min(xs) + max(xs)) // 2 if xs else w // 2
    return cx, bottom


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--keyed", type=Path, required=True)
    ap.add_argument("--frames-json", type=Path, required=True)
    ap.add_argument("--out-png", type=Path, required=True)
    ap.add_argument("--spec", required=True,
                    help="name:band:start-end,... e.g. idle:2:0-3,walk:4:0-5")
    ap.add_argument("--pad", type=int, default=2)
    args = ap.parse_args()

    sheet = Image.open(args.keyed).convert("RGBA")
    data = {b["band"]: b["frames"] for b in json.loads(args.frames_json.read_text())}

    anims = []
    for part in args.spec.split(","):
        name, band, rng = part.split(":")
        a, b = rng.split("-")
        boxes = data[int(band)][int(a):int(b) + 1]
        crops = [sheet.crop((f["x0"], f["y0"], f["x1"] + 1, f["y1"] + 1)) for f in boxes]
        anims.append((name, crops))

    # One cell size for the whole file keeps every AtlasTexture region uniform.
    cw = max(c.width for _, cs in anims for c in cs) + args.pad * 2
    ch = max(c.height for _, cs in anims for c in cs) + args.pad * 2
    cols = max(len(cs) for _, cs in anims)
    out = Image.new("RGBA", (cw * cols, ch * len(anims)), (0, 0, 0, 0))

    layout = []
    for r, (name, crops) in enumerate(anims):
        for c, im in enumerate(crops):
            ax, ab = foot_anchor(im)
            x = c * cw + cw // 2 - ax
            y = r * ch + (ch - args.pad) - (ab + 1)
            out.paste(im, (x, y), im)
        layout.append({"name": name, "row": r, "frames": len(crops)})
        print(f"  {name:>6}: {len(crops)} frames  row {r}")

    args.out_png.parent.mkdir(parents=True, exist_ok=True)
    out.save(args.out_png)
    meta = {"cell": [cw, ch], "cols": cols, "animations": layout}
    args.out_png.with_suffix(".json").write_text(json.dumps(meta, indent=2))
    print(f"\ncell {cw}x{ch}  ->  {args.out_png}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

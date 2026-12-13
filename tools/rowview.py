"""Render one band of a sheet as numbered, separated frames.

Automatic splitting is only a starting point - every row still gets looked at
before it goes into anim_defs - so this lays the frames out with their index
and source x-range visible, which is what makes a row readable in one picture.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageDraw
import sheet_tools as st

SHEETS = {"naruto": "naruto_sheet_ORIGINAL.png",
          "sasuke": "sasuke_sheet_ORIGINAL.png",
          "itadori": "sheetA_ORIGINAL.png",
          "sasuke_adult": "sheetB_ORIGINAL.png",
          "boruto": "sheetC_ORIGINAL.png",
          "sasuke_cloak": "sheetD_ORIGINAL.jpg",
          "rasengan_fx": "../Effects/rasengan_fx_strip_ORIGINAL.png"}
TOL = {"sasuke_cloak": 130}
ROOT = "/home/user/Fredee/AssetsSource/SpriteSheets"
OUT = "/tmp/claude-0/s/911959872998/scratchpad"


def runs(mask_band, min_px=12, gap=4):
    cols = mask_band.sum(axis=0)
    out, start = [], None
    for x, v in enumerate(cols):
        if v and start is None:
            start = x
        elif not v and start is not None:
            out.append([start, x])
            start = None
    if start is not None:
        out.append([start, len(cols)])
    merged = []
    for r in out:
        if merged and r[0] - merged[-1][1] <= gap:
            merged[-1][1] = r[1]
        else:
            merged.append(r)
    return [tuple(r) for r in merged if int(cols[r[0]:r[1]].sum()) >= min_px]


def view(who, y0, y1, tag, boxes=None, zoom=3, per_row=6):
    im, a, m = st.load(os.path.join(ROOT, SHEETS[who]), st.KEY[who],
                       TOL.get(who, 14), who == "sasuke_cloak")
    band = m[y0:y1]
    if boxes is None:
        boxes = runs(band)
    tiles = []
    for x0, x1 in boxes:
        sub = band[:, x0:x1]
        ys = np.nonzero(sub.any(axis=1))[0]
        tiles.append((x0, x1, a[y0 + ys[0]:y0 + ys[-1] + 1, x0:x1].astype("uint8")))
    cw = max(t[2].shape[1] for t in tiles) + 8
    ch = max(t[2].shape[0] for t in tiles) + 16
    rows = (len(tiles) + per_row - 1) // per_row
    canvas = Image.new("RGB", (cw * min(per_row, len(tiles)), ch * rows), (24, 24, 32))
    dr = ImageDraw.Draw(canvas)
    for i, (x0, x1, t) in enumerate(tiles):
        cx, cy = (i % per_row) * cw, (i // per_row) * ch
        canvas.paste(Image.fromarray(t), (cx + 4, cy + 14))
        dr.text((cx + 4, cy + 2), "%d  %d-%d" % (i, x0, x1), fill=(255, 230, 120))
        dr.rectangle([cx, cy, cx + cw - 1, cy + ch - 1], outline=(70, 70, 90))
    canvas = canvas.resize((canvas.width * zoom, canvas.height * zoom), Image.NEAREST)
    path = os.path.join(OUT, "rv_%s.png" % tag)
    canvas.save(path)
    print(tag, [(b[0], b[1]) for b in boxes])
    print("  ->", path, canvas.size)


if __name__ == "__main__":
    who, y0, y1, tag = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]
    zoom = int(sys.argv[5]) if len(sys.argv) > 5 else 3
    per_row = int(sys.argv[6]) if len(sys.argv) > 6 else 6
    view(who, y0, y1, tag, zoom=zoom, per_row=per_row)

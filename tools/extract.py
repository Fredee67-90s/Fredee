"""Cut the labelled animations out of the original sheets into per-frame PNGs.

Never writes to AssetsSource/.  Frames keep their original pixels exactly; the
only change is the flat key colour becoming transparent.

Every frame of one animation is pasted onto a common canvas, horizontally
centred and bottom-anchored to the band's ground line, so the character does
not jitter between frames and all animations share one floor.
"""
import json, os, sys, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
import numpy as np
import sheet_tools as st
from anim_defs import CHARACTERS

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHEETS = {"Naruto": ("naruto", "naruto_sheet_ORIGINAL.png"),
          "Sasuke": ("sasuke", "sasuke_sheet_ORIGINAL.png")}
PAD = 2


def cut(character, name, spec, im, mask):
    by0, by1 = spec["band"]
    band_h = by1 - by0
    boxes = []
    for x0, x1 in spec["frames"]:
        sub = mask[by0:by1, x0:x1]
        ys = np.nonzero(sub.sum(axis=1))[0]
        xs = np.nonzero(sub.sum(axis=0))[0]
        if len(ys) == 0:
            raise SystemExit(f"{character}/{name}: empty frame {x0}-{x1}")
        boxes.append((x0 + int(xs[0]), x0 + int(xs[-1]) + 1,
                      by0 + int(ys[0]), by0 + int(ys[-1]) + 1))

    # Anchor on the animation's own content, not the raw band: the band can be
    # stretched by unrelated artwork sitting on the same line.
    top = min(b[2] for b in boxes)
    bottom = max(b[3] for b in boxes)      # lowest pixel = the floor the feet stand on
    cw = max(b[1] - b[0] for b in boxes) + PAD * 2
    ch = (bottom - top) + PAD * 2
    ground = ch - PAD                      # y of the floor on the canvas

    out_dir = os.path.join(ROOT, "Characters", character, spec["folder"], name)
    if os.path.isdir(out_dir):
        shutil.rmtree(out_dir)
    os.makedirs(out_dir)

    align = spec.get("align", "center")
    frames = []
    for i, (fx0, fx1, fy0, fy1) in enumerate(boxes):
        crop = im.crop((fx0, fy0, fx1, fy1)).convert("RGBA")
        arr = np.array(crop)
        key = np.array(st.KEY[SHEETS[character][0]])
        flat = np.abs(arr[:, :, :3].astype(int) - key).sum(axis=2) <= 14
        arr[flat] = (0, 0, 0, 0)
        crop = Image.fromarray(arr, "RGBA")

        canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
        if align == "feet":
            # Anchor on where the character meets the floor, so a lunging punch
            # extends its arm instead of sliding the whole body sideways.
            sub = mask[max(fy1 - 10, fy0):fy1, fx0:fx1]
            cols = np.nonzero(sub.sum(axis=0))[0]
            anchor = (float(cols.mean()) if len(cols) else crop.width * 0.5)
            px = int(round(cw * 0.5 - anchor))
            px = max(0, min(cw - crop.width, px))
        else:
            px = (cw - crop.width) // 2
        py = PAD + (fy0 - top)
        canvas.paste(crop, (px, py), crop)
        fn = f"{name}_{i:02d}.png"
        canvas.save(os.path.join(out_dir, fn))
        frames.append(dict(file=fn, src=dict(x=fx0, y=fy0, w=fx1 - fx0, h=fy1 - fy0),
                           foot_offset=ground - (PAD + (fy1 - top))))

    manifest = dict(character=character, animation=name, sheet_label=spec["label"],
                    source_band=[by0, by1], content_band=[top, bottom], loop=spec["loop"], fps=spec["fps"],
                    canvas=[cw, ch], ground_y=ground, frames=frames)
    with open(os.path.join(out_dir, "anim.json"), "w") as f:
        json.dump(manifest, f, indent=2)
    return manifest


def main():
    summary = []
    for character, anims in CHARACTERS.items():
        key, fn = SHEETS[character]
        im, _, mask = st.load(os.path.join(ROOT, "AssetsSource", "SpriteSheets", fn), st.KEY[key])
        for name, spec in anims.items():
            man = cut(character, name, spec, im, mask)
            summary.append(f"{character:7s} {name:7s} {len(man['frames']):2d} frames "
                           f"canvas {man['canvas'][0]}x{man['canvas'][1]}  "
                           f"<- '{spec['label']}' y{spec['band'][0]}-{spec['band'][1]}")
    print("\n".join(summary))


if __name__ == "__main__":
    main()

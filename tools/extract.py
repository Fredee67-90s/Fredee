"""Cut the labelled animations out of the original sheets into per-frame PNGs.

Never writes to AssetsSource/.  Frames keep their original pixels exactly; the
only change is the flat key colour becoming transparent.

Every frame of one animation is pasted onto a common canvas, horizontally
centred and bottom-anchored to the band's ground line, so the character does
not jitter between frames and all animations share one floor.
"""
import json, math, os, sys, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
import numpy as np
import sheet_tools as st
from anim_defs import CHARACTERS

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
## character -> (key name in sheet_tools.KEY, file under AssetsSource)
SHEETS = {"Naruto": ("naruto", "naruto_sheet_ORIGINAL.png"),
          "Sasuke": ("sasuke", "sasuke_sheet_ORIGINAL.png"),
          "Itadori": ("itadori", "sheetA_ORIGINAL.png"),
          "SasukeAdult": ("sasuke_adult", "sheetB_ORIGINAL.png"),
          "Boruto": ("boruto", "sheetC_ORIGINAL.png"),
          "SasukeCloak": ("sasuke_cloak", "sheetD_ORIGINAL.jpg"),
          "Superman": ("superman", "sheetE_superman_ORIGINAL.webp")}

## Sheets that are not a character's own - a shared effects sheet an
## animation can name with spec["sheet"].  Cut the same way, nothing special.
EXTRA_SHEETS = {"rasengan_fx": ("rasengan_fx",
                                os.path.join("Effects",
                                             "rasengan_fx_strip_ORIGINAL.png")),
                ## The same Superman file read a second time as a glow sheet,
                ## for the one effect on it that is drawn on a black panel
                ## instead of on the green.  Only that panel is ever cropped
                ## from it, so the rest reading oddly does not matter.
                "superman_glow": ("superman_fx",
                                  os.path.join("SpriteSheets",
                                               "sheetE_superman_ORIGINAL.webp"))}

## The JPEG was saved lossily, so its green is never exactly one value, and
## it smears into the sprite edges - that sheet is keyed wide and despilled.
TOL = {"sasuke_cloak": 130, "superman": 150}
DESPILL = {"sasuke_cloak", "superman"}
## Lossy sheets: the flat pixel-art colours arrive smeared into thousands of
## near-duplicates, so they are pooled back down to this many.
QUANT = {"superman": 48}
PAD = 2


def cut(character, name, spec, im, mask):
    # A move can run across more than one row of the sheet - the Rasengan is
    # drawn as a charge row and a strike row - so a spec may carry "segments"
    # instead of a single band.  Order is kept exactly as listed.
    segments = spec.get("segments")
    if segments is None:
        segments = [dict(band=spec["band"], frames=spec["frames"])]
    by0, by1 = segments[0]["band"]
    boxes = []
    seg_band = []
    seg_anchor = []
    seg_align = []
    seg_shift = []
    seg_rows = []
    default_align = spec.get("align", "center")
    for seg in segments:
        sy0, sy1 = seg["band"]
        side = seg.get("anchor", "all")
        # A move can need different anchoring per phase: a run cycle reads best
        # centred, while a thrust must stay planted so the arm does the moving.
        al = seg.get("align", default_align)
        sh = seg.get("shift_x", 0)
        # How deep to look for the feet.  The default catches ankles too, which
        # is fine for one body but can bridge the gap between two.
        rows = int(seg.get("foot_rows", 10))
        for x0, x1 in seg["frames"]:
            sub = mask[sy0:sy1, x0:x1]
            ys = np.nonzero(sub.sum(axis=1))[0]
            xs = np.nonzero(sub.sum(axis=0))[0]
            if len(ys) == 0:
                raise SystemExit(f"{character}/{name}: empty frame {x0}-{x1} in y{sy0}-{sy1}")
            boxes.append((x0 + int(xs[0]), x0 + int(xs[-1]) + 1,
                          sy0 + int(ys[0]), sy0 + int(ys[-1]) + 1))
            seg_band.append((sy0, sy1))
            seg_anchor.append(side)
            seg_align.append(al)
            seg_shift.append(sh)
            seg_rows.append(rows)

    # Anchor on the animation's own content, not the raw band: the band can be
    # stretched by unrelated artwork sitting on the same line.  Each segment
    # is measured against ITS OWN floor - rows sit at different heights on the
    # sheet, so sharing one absolute floor would drop later rows off-canvas.
    # Segments that quote the SAME row share one floor, so phases drawn side by
    # side on that row (charge, then the run-in) keep their relative heights and
    # a stride still lifts off the ground.
    band_floor = {}
    for b, bd in zip(boxes, seg_band):
        band_floor[bd] = max(band_floor.get(bd, 0), b[3])
    above = [band_floor[bd] - b[2] for b, bd in zip(boxes, seg_band)]
    top = min(b[2] for b in boxes)
    bottom = max(b[3] for b in boxes)
    ch = max(above) + PAD * 2
    ground = ch - PAD                      # y of the floor on the canvas

    # An effect has no feet.  A sphere that swells and shrinks has to grow
    # from its middle, so its frames are centred on the canvas instead of
    # standing on the band's floor.
    if spec.get("vcenter"):
        maxh = max(b[3] - b[2] for b in boxes)
        ch = maxh + PAD * 2
        ground = ch - PAD
        above = [ground - PAD - (maxh - (b[3] - b[2])) // 2 for b in boxes]

    # Work out each frame's anchor column first, then size the canvas so every
    # frame fits around it.  Sizing on the widest frame instead would clamp an
    # off-centre anchor back to the edge - which is what used to shove the
    # two-body Rasengan charge frames flush left.
    anchors = []
    for i, (fx0, fx1, fy0, fy1) in enumerate(boxes):
        w = fx1 - fx0
        if seg_align[i] == "feet":
            # Anchor on where the character meets the floor, so a lunging punch
            # extends its arm instead of sliding the whole body sideways.
            depth = seg_rows[i]
            sub = mask[max(fy1 - depth, fy0):fy1, fx0:fx1]
            cols = np.nonzero(sub.sum(axis=0))[0]
            side = seg_anchor[i]
            if len(cols) and side in ("left", "right"):
                # Two bodies stand in one frame - the clone shaping the sphere
                # beside Naruto.  Anchor on the one who carries on into the next
                # frames, or the sprite jumps sideways when the clone goes.
                # Each figure plants two feet, so take every foot on the chosen
                # side of the frame rather than a single outermost cluster.
                groups = [[int(cols[0])]]
                for c in cols[1:]:
                    if int(c) - groups[-1][-1] > 3:
                        groups.append([])
                    groups[-1].append(int(c))
                mid = w * 0.5
                keep = [g for g in groups
                        if ((g[0] + g[-1]) * 0.5 > mid) == (side == "right")]
                if keep:
                    cols = np.array([c for g in keep for c in g])
            a = float(cols.mean()) if len(cols) else w * 0.5
        else:
            a = w * 0.5
        anchors.append(a - float(seg_shift[i]))
    # The anchor must land on the canvas CENTRE: Fighter._apply_offset puts the
    # node origin there, so an off-centre anchor would shift the fighter.
    left = max(anchors)
    right = max((boxes[i][1] - boxes[i][0]) - anchors[i] for i in range(len(boxes)))
    half = int(math.ceil(max(left, right)))
    cw = 2 * half + PAD * 2

    down = int(spec.get("downscale", 1))
    if down > 1:
        cw += cw % down
        ch += ch % down

    out_dir = os.path.join(ROOT, "Characters", character, spec["folder"], name)
    if os.path.isdir(out_dir):
        shutil.rmtree(out_dir)
    os.makedirs(out_dir)

    frames = []
    for i, (fx0, fx1, fy0, fy1) in enumerate(boxes):
        # sheet_tools.load already put the right alpha on the sheet, whatever
        # it was drawn on - a flat key, its own alpha, or black for a glow.
        crop = im.crop((fx0, fy0, fx1, fy1))
        arr = np.array(crop)
        crop = Image.fromarray(arr, "RGBA")

        canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
        px = int(round(PAD + half - anchors[i]))
        py = ground - above[i]
        canvas.paste(crop, (px, py), crop)
        # The effects sheet is drawn at a bigger scale than the fighters, so
        # an effect can say how far down to bring it.  Area-averaged, because
        # the source is smooth glow art rather than hard pixels.
        if down > 1:
            canvas = canvas.resize((cw // down, ch // down), Image.BOX)
        fn = f"{name}_{i:02d}.png"
        canvas.save(os.path.join(out_dir, fn))
        frames.append(dict(file=fn, src=dict(x=fx0, y=fy0, w=fx1 - fx0, h=fy1 - fy0),
                           foot_offset=band_floor[seg_band[i]] - fy1))

    manifest = dict(character=character, animation=name, sheet_label=spec["label"],
                    source_band=[by0, by1],
                    source_segments=[list(seg["band"]) for seg in segments], content_band=[top, bottom], loop=spec["loop"], fps=spec["fps"],
                    canvas=[cw // down, ch // down], ground_y=ground // down,
                    downscale=down, frames=frames)
    with open(os.path.join(out_dir, "anim.json"), "w") as f:
        json.dump(manifest, f, indent=2)
    return manifest


def _label_warning(mask, spec, name):
    """A row's printed label cut in as artwork is the easiest mistake to make
    on these sheets and the hardest to spot: it only shows up mid-match, as a
    word floating in the sky.  A band whose first strip of rows is a few pixels
    tall and then has a clear gap before the sprites is almost always a label,
    so say so rather than let it through silently."""
    y0, y1 = spec["band"]
    rows = mask[y0:y1].sum(axis=1)
    runs = []
    s = None
    for i, v in enumerate(rows):
        if v and s is None:
            s = i
        elif not v and s is not None:
            runs.append((s, i)); s = None
    if s is not None:
        runs.append((s, len(rows)))
    if len(runs) >= 2 and runs[0][1] - runs[0][0] <= 9 \
            and runs[1][0] - runs[0][1] >= 2:
        print("  !! %s: band starts at y%d but the artwork starts at y%d - "
              "the %dpx strip between them looks like the row's label."
              % (name, y0, y0 + runs[1][0], runs[0][1] - runs[0][0]))


def _open(key, rel):
    return st.load(os.path.join(ROOT, "AssetsSource", rel), st.KEY[key],
                   TOL.get(key, 14), key in DESPILL, QUANT.get(key, 0))


def main():
    summary = []
    extra = {}
    for alias, (key, rel) in EXTRA_SHEETS.items():
        im, _, mask = _open(key, rel)
        extra[alias] = (im, mask)
    for character, anims in CHARACTERS.items():
        key, fn = SHEETS[character]
        im, _, mask = _open(key, os.path.join("SpriteSheets", fn))
        for name, spec in anims.items():
            src_im, src_mask = extra.get(spec.get("sheet", ""), (im, mask))
            _label_warning(src_mask, spec, "%s %s" % (character, name))
            man = cut(character, name, spec, src_im, src_mask)
            summary.append(f"{character:7s} {name:7s} {len(man['frames']):2d} frames "
                           f"canvas {man['canvas'][0]}x{man['canvas'][1]}  "
                           f"<- '{spec['label']}' y{man['source_band'][0]}-{man['source_band'][1]}")
    print("\n".join(summary))


if __name__ == "__main__":
    main()

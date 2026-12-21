#!/usr/bin/env python3
"""
Generates Kagerai's base character rig art.

ORIGINAL DESIGN NOTE
--------------------
Every shape here is authored from scratch for this project: a wrapped-cloth
shinobi silhouette in a cool slate/indigo palette with a single ember accent.
No third-party or licensed artwork is used, traced or referenced.

STATUS: these are *production-intent placeholders*. They are deliberately
clean, consistent and correctly pivoted so the game reads as finished today,
and so hand-painted or commissioned art can replace them part-for-part later
without touching a line of gameplay code (see docs/02_ANIMATION_PIPELINE.md).

Run:  python3 tools/artgen/generate_character_art.py
"""
from __future__ import annotations

import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from PIL import Image

from draw_lib import Part
from rig_spec import (BONES, FAR_SIDE_TINT, FOOT, HEAD, JOINTS, PALETTE,
                      PELVIS, SHOULDER_X, HIP_X, TORSO)

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT, "assets", "characters", "shinobi_base")
C = PALETTE

parts: dict[str, Part] = {}


def register(part: Part) -> Part:
    parts[part.name] = part
    return part


# --------------------------------------------------------------------- legs
def build_thigh() -> Part:
    length, r0, r1 = BONES["thigh"]
    p = register(Part("body/thigh"))
    p.capsule((0, 0), (0, length), r0, r1, C["pants"])
    # cel shadow down the trailing edge
    p.capsule((-6.0, 3), (-4.0, length), r0 - 3, r1 - 2, C["pants_shade"], layer="shade")
    # hip-to-knee fabric fold
    p.stroke([(4, 14), (3, 34), (5, 52)], 1.6, C["pants_shade"])
    return p


def build_shin() -> Part:
    length, r0, r1 = BONES["shin"]
    p = register(Part("body/shin"))
    p.capsule((0, 0), (0, length), r0, r1, C["pants"])
    wrap_top = length * 0.42
    p.capsule((0, wrap_top), (0, length), r0 - 1.5, r1, C["wrap"])
    p.capsule((-5.0, 2), (-4.0, length), r0 - 3, r1 - 2, C["pants_shade"], layer="shade")
    for i in range(4):
        y = wrap_top + 5 + i * 8.0
        p.stroke([(-7.5, y), (7.0, y - 2.2)], 1.5, C["wrap_shade"])
    return p


def build_foot() -> Part:
    toe, heel, hgt = FOOT["toe"], FOOT["heel"], FOOT["height"]
    p = register(Part("body/foot"))
    # bare foot inside an open sandal
    p.capsule((-2, 1), (toe - 8, 5), 8.0, 6.0, C["skin"])
    p.poly([(-heel, 2), (toe, 5), (toe - 1, hgt - 2), (-heel + 2, hgt)], C["sandal"])
    p.capsule((-4, 1), (toe - 10, 4), 6.0, 4.0, C["skin_shade"], layer="shade",
              silhouette=False)
    # ankle strap + toe thong
    p.stroke([(-4, 1), (2, -2), (8, 2)], 3.0, C["sandal_shade"])
    p.stroke([(10, 4), (toe - 6, 5)], 2.0, C["sandal_shade"])
    return p


# --------------------------------------------------------------------- arms
def build_upper_arm() -> Part:
    length, r0, r1 = BONES["upper_arm"]
    p = register(Part("body/upper_arm"))
    p.capsule((0, 0), (0, length), r0, r1, C["jacket"])
    p.capsule((-4.0, 2), (-3.0, length), r0 - 3, r1 - 2.5, C["jacket_shade"], layer="shade")
    # sleeve cap seam + hem
    p.stroke([(-r0 + 2, 5.5), (r0 - 2, 4.0)], 1.6, C["jacket_light"])
    p.stroke([(-r1 - 0.5, length - 4), (r1 + 0.5, length - 5)], 2.0, C["jacket_shade"])
    return p


def build_forearm() -> Part:
    length, r0, r1 = BONES["forearm"]
    p = register(Part("body/forearm"))
    p.capsule((0, 0), (0, length), r0, r1, C["skin"])
    p.capsule((0, 0), (0, length * 0.60), r0, r1 + 1.8, C["wrap"])
    p.capsule((-3.5, 2), (-2.5, length), r0 - 3, r1 - 2, C["skin_shade"], layer="shade")
    for i in range(4):
        y = 4.5 + i * 6.8
        p.stroke([(-8.2, y), (7.6, y - 1.8)], 1.5, C["wrap_shade"])
    return p


def build_hand() -> Part:
    length, r0, r1 = BONES["hand"]
    p = register(Part("body/hand"))
    # relaxed fist: palm mass plus a thumb ridge
    p.capsule((0, 3.0), (1.2, length - 3.0), r0, r1, C["skin"])
    p.circle((2.6, 6.0), r0 * 0.55, C["skin"])            # thumb ridge
    p.capsule((-3.0, 4.0), (-2.2, length - 4.0), r0 - 3.6, r1 - 2.8,
              C["skin_shade"], layer="shade")
    p.stroke([(-r0 + 1.6, 8.6), (r0 - 1.6, 7.6)], 1.5, C["skin_shade"])   # knuckles
    p.stroke([(0.5, 10.0), (1.4, length - 5.0)], 1.3, C["skin_shade"])
    return p


# -------------------------------------------------------------------- torso
def build_torso() -> Part:
    L = TORSO["length"]
    wr, cr = TORSO["waist_r"], TORSO["chest_r"]
    p = register(Part("body/torso", margin=6.0))
    p.poly([(-wr, 0), (-cr + 2, -L * 0.45), (-cr, -L * 0.78),
            (-SHOULDER_X - 3, -L), (SHOULDER_X + 3, -L),
            (cr, -L * 0.78), (cr - 2, -L * 0.45), (wr, 0)], C["jacket"])
    p.poly([(-wr, 0), (-cr + 2, -L * 0.45), (-cr, -L * 0.78),
            (-SHOULDER_X - 3, -L), (-6, -L), (-9, 0)],
           C["jacket_shade"], layer="shade")
    # open collar showing the mesh underlayer
    p.poly([(-11, -L + 2), (11, -L + 2), (6, -L * 0.6), (0, -L * 0.48),
            (-6, -L * 0.6)], C["jacket_shade"], silhouette=False)
    p.stroke([(-12, -L + 3), (-7, -L * 0.62), (0, -L * 0.5)], 2.4, C["jacket_light"])
    p.stroke([(12, -L + 3), (7, -L * 0.62), (0, -L * 0.5)], 2.4, C["jacket_light"])
    # ember seam running the centre front: the one saturated read on the body
    p.stroke([(1, -L * 0.46), (2, -L * 0.2), (1, -2)], 2.2, C["accent"])
    p.stroke([(-cr + 3, -L * 0.42), (-wr + 2, -L * 0.1)], 1.8, C["jacket_shade"])
    p.stroke([(cr - 3, -L * 0.42), (wr - 2, -L * 0.1)], 1.8, C["jacket_shade"])
    return p


def build_hips() -> Part:
    L, tr, br = PELVIS["length"], PELVIS["top_r"], PELVIS["bottom_r"]
    p = register(Part("body/hips"))
    p.poly([(-br, 2), (-tr, -L), (tr, -L), (br, 2)], C["pants"])
    p.poly([(-br, 2), (-tr, -L), (-5, -L), (-4, 2)], C["pants_shade"], layer="shade")
    # belt + hip pouch (gear anchor point for later equipment layers)
    p.poly([(-tr - 1, -L - 1), (tr + 1, -L - 1), (tr + 1, -L + 5), (-tr - 1, -L + 5)],
           C["accent_shade"], silhouette=False)
    p.poly([(HIP_X - 4, -L + 4), (HIP_X + 9, -L + 5), (HIP_X + 8, 2), (HIP_X - 5, 1)],
           C["sandal"])
    p.stroke([(HIP_X - 4, -L + 8), (HIP_X + 8, -L + 9)], 1.8, C["metal_shade"])
    return p


# --------------------------------------------------------------------- head
def build_head() -> Part:
    h, w = HEAD["height"], HEAD["width"]
    p = register(Part("body/head", margin=6.0))
    # neck
    p.capsule((-1, 2), (-1, -12), 7.5, 8.5, C["skin"])
    p.capsule((-5, 2), (-5, -10), 5.0, 5.5, C["skin_shade"], layer="shade")
    # skull + jaw, authored in three-quarter view facing +x
    p.poly([(-22, -38), (-20, -52), (-9, -h), (7, -h), (18, -50), (21, -36),
            (19, -22), (12, -10), (1, -6), (-9, -12), (-18, -24)], C["skin"])
    p.ellipse((-7, -31), 6.5, 9.5, C["skin"])            # ear
    p.poly([(-22, -38), (-20, -52), (-9, -h), (-4, -h), (-6, -40), (-9, -12),
            (-18, -24)], C["skin_shade"], layer="shade")
    p.stroke([(-9, -30), (-6, -27)], 1.4, C["skin_shade"])
    # eyes: near eye reads first, far eye slightly smaller and closer to the edge
    for cx, scale in ((12.0, 1.0), (-1.0, 0.88)):
        cy = -31.0
        p.ellipse((cx, cy), 5.4 * scale, 4.2 * scale, C["eye_white"], silhouette=False)
        p.ellipse((cx + 1.2 * scale, cy + 0.3), 3.0 * scale, 3.4 * scale,
                  C["iris"], silhouette=False)
        p.ellipse((cx + 1.2 * scale, cy + 1.4), 1.9 * scale, 1.9 * scale,
                  C["iris_dark"], silhouette=False)
        p.ellipse((cx - 0.9 * scale, cy - 1.5), 1.3 * scale, 1.3 * scale,
                  C["eye_white"], silhouette=False)
        p.stroke([(cx - 5.6 * scale, cy - 2.4), (cx, cy - 4.4),
                  (cx + 5.4 * scale, cy - 2.0)], 2.3, C["outline"])
        p.stroke([(cx - 5.2 * scale, cy - 7.4), (cx + 0.5, cy - 8.6),
                  (cx + 5.0 * scale, cy - 6.6)], 2.0, C["hair"])
    p.stroke([(19, -26), (20.5, -22)], 1.5, C["skin_shade"])      # nose
    p.stroke([(11, -15), (16, -15.5)], 1.5, C["skin_shade"])      # mouth
    return p


def build_hair_back() -> Part:
    h = HEAD["height"]
    p = register(Part("hair/hair_back", margin=6.0))
    p.poly([(-20, -54), (-8, -h - 3), (8, -h - 2), (19, -50), (22, -38),
            (14, -44), (6, -40), (-4, -46), (-14, -42), (-18, -30),
            (-28, -34), (-24, -20), (-33, -26), (-26, -44)], C["hair"])
    p.poly([(-20, -54), (-18, -30), (-28, -34), (-24, -20), (-33, -26),
            (-26, -44)], C["hair_shade"], layer="shade")
    p.stroke([(-14, -52), (-20, -38)], 2.0, C["hair_light"])
    return p


def build_hair_front() -> Part:
    h = HEAD["height"]
    p = register(Part("hair/hair_front", margin=6.0))
    # layered fringe, spikes falling forward over the headband line
    p.poly([(-21, -50), (-12, -h - 2), (6, -h - 1), (19, -49), (21, -40),
            (13, -46), (10, -36), (3, -44), (-3, -34), (-8, -45),
            (-16, -37), (-19, -44)], C["hair"])
    p.poly([(-21, -50), (-12, -h - 2), (-4, -h - 1), (-6, -40), (-16, -37),
            (-19, -44)], C["hair_shade"], layer="shade")
    p.stroke([(2, -h + 4), (12, -46)], 2.2, C["hair_light"])
    p.stroke([(-10, -h + 3), (-16, -45)], 1.8, C["hair_light"])
    return p


def build_headband() -> Part:
    p = register(Part("gear/headband", margin=6.0))
    band_y = -46.0
    p.poly([(-23, band_y - 6), (21, band_y - 7), (22, band_y + 4), (-23, band_y + 4)],
           C["jacket_shade"])
    # trailing cloth tails
    p.poly([(-21, band_y - 5), (-34, band_y + 4), (-41, band_y + 20),
            (-33, band_y + 16), (-24, band_y + 3)], C["jacket_shade"])
    p.poly([(-19, band_y - 1), (-30, band_y + 10), (-35, band_y + 24),
            (-27, band_y + 14), (-20, band_y + 5)], C["jacket"], silhouette=False)
    # plate with an original etched ember mark
    p.poly([(-11, band_y - 6), (13, band_y - 6.5), (13, band_y + 3.5),
            (-11, band_y + 3.5)], C["metal"])
    p.stroke([(-5, band_y + 1.5), (0, band_y - 4), (5, band_y + 1.5)], 1.8,
             C["metal_shade"])
    p.stroke([(2, band_y + 2), (6, band_y - 3)], 1.6, C["metal_shade"])
    p.stroke([(-23, band_y + 3), (21, band_y + 2)], 1.6, C["outline_soft"])
    return p


def build_scarf(index: int, taper: float) -> Part:
    p = register(Part(f"outfit/scarf_{index}"))
    length = 24.0
    r0 = 7.5 * taper
    r1 = 6.0 * taper
    p.poly([(-r0, 0), (r0, 0), (r1 + 1.5, length), (-r1 - 1.5, length)], C["scarf"])
    p.poly([(-r0, 0), (-1.0, 0), (-1.0, length), (-r1 - 1.5, length)],
           C["scarf_shade"], layer="shade")
    p.stroke([(-r1, length - 3), (r1, length - 3)], 1.6, C["scarf_shade"])
    return p


def build_all() -> None:
    build_thigh(); build_shin(); build_foot()
    build_upper_arm(); build_forearm(); build_hand()
    build_torso(); build_hips()
    build_head(); build_hair_back(); build_hair_front(); build_headband()
    for i, taper in enumerate((1.0, 0.9, 0.78), start=1):
        build_scarf(i, taper)


def main() -> int:
    build_all()
    manifest = {
        "_comment": "Generated by tools/artgen/generate_character_art.py - do not hand-edit.",
        "joints": JOINTS,
        "shoulder_x": SHOULDER_X,
        "hip_x": HIP_X,
        "bones": {k: {"length": v[0], "r0": v[1], "r1": v[2]} for k, v in BONES.items()},
        "far_side_tint": list(FAR_SIDE_TINT),
        "parts": {},
    }
    for name, part in sorted(parts.items()):
        img, pivot = part.render()
        path = os.path.join(OUT_DIR, name + ".png")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        img.save(path)
        manifest["parts"][name] = {
            "texture": f"res://assets/characters/shinobi_base/{name}.png",
            "size": [img.width, img.height],
            "pivot": [round(pivot[0], 3), round(pivot[1], 3)],
        }
        print(f"  {name:24s} {img.width:3d}x{img.height:3d}  pivot=({pivot[0]:.1f},{pivot[1]:.1f})")

    man_path = os.path.join(OUT_DIR, "rig_metrics.json")
    with open(man_path, "w") as fh:
        json.dump(manifest, fh, indent=2, sort_keys=True)
    print(f"\n{len(parts)} parts -> {OUT_DIR}")
    print(f"metrics -> {man_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

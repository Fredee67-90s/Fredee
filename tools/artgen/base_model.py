#!/usr/bin/env python3
"""
Kagerai - plain base human model, side view.

No costume, no hair, no face. This is the underlying figure everything else
is built on, so it has to read as a believable human body first.

Two corrections drive this file:

1. SIDE-VIEW DEPTHS, NOT FRONT-VIEW WIDTHS.
   The game is a side-scroller, so the camera sees the body in profile. In
   profile the visible measurement is front-to-back depth, which is far
   smaller than breadth: a chest is roughly 45cm across but only ~22cm deep.
   Earlier passes drew breadth in a profile view, which is why the torso
   read as a wide slab.

2. CONTINUOUS LIMBS, NOT STACKED BEADS.
   Each child limb now starts no wider than its parent ended, and joints are
   authored as overlapping tapers with the outline suppressed across the
   seam. A limb that widens at the elbow produces a visible ball; that is
   what made joints appear all over the body.

Proportions: 6.7 heads tall, measured from standard adult anatomy scaled to
a 317px figure (1cm ~ 1.81px at 175cm).
"""
from __future__ import annotations

import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from PIL import Image, ImageDraw

from draw_lib import Part
from rig_spec import ART_SCALE

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT, "assets", "characters", "base_model")

# ----------------------------------------------------- landmarks (above ground)
L = {
    "ankle": 13.0,
    "knee": 86.0,
    "hip": 158.0,
    "waist": 196.0,
    "shoulder": 258.0,
    "chin": 270.0,
    "head_top": 317.0,
}
BONE = {
    "shin": L["knee"] - L["ankle"],        # 73
    "thigh": L["hip"] - L["knee"],         # 72
    "pelvis": L["waist"] - L["hip"],       # 38
    "torso": L["shoulder"] - L["waist"],   # 62
    "neck": L["chin"] - L["shoulder"],     # 12
    "head": L["head_top"] - L["chin"],     # 47
    "upper_arm": 60.0,
    "forearm": 54.0,
    "hand": 18.0,
}
# Profile depths. Half-depths where the shape is drawn around a centre line.
D = {
    "head": 36.0, "neck": 15.0,
    "shoulder": 42.0, "chest": 40.0, "waist": 34.0, "hip": 38.0,
    "thigh_top": 28.0, "knee": 20.0, "calf": 21.0, "ankle": 12.0,
    "arm_top": 17.0, "elbow": 14.0, "wrist": 10.0,
    "foot_len": 42.0, "foot_h": 12.0,
}

SKIN = (214, 177, 148, 255)
SHADE = (178, 141, 114, 255)

parts: dict[str, Part] = {}


def reg(p: Part) -> Part:
    parts[p.name] = p
    return p


# ------------------------------------------------------------------- legs
def thigh() -> Part:
    ln, t, k = BONE["thigh"], D["thigh_top"] * 0.5, D["knee"] * 0.5
    p = reg(Part("body/thigh"))
    # front of thigh is near-straight, back carries the hamstring mass
    p.poly([(t * 0.95, 2), (t * 0.88, ln * 0.35), (k * 1.05, ln * 0.72),
            (k, ln), (-k, ln), (-t * 1.05, ln * 0.62),
            (-t * 1.12, ln * 0.26), (-t * 0.98, 2)], SKIN, smooth=10)
    p.poly([(-t * 0.2, 2), (-t * 0.3, ln), (-k, ln), (-t * 1.05, ln * 0.62),
            (-t * 1.12, ln * 0.26), (-t * 0.98, 2)], SHADE, layer="shade",
           smooth=8)
    p.seam((0, 0), t * 1.1)
    p.seam((0, ln), k * 1.05)
    return p


def shin() -> Part:
    ln, k, c, a = BONE["shin"], D["knee"] * 0.5, D["calf"] * 0.5, D["ankle"] * 0.5
    p = reg(Part("body/shin"))
    # calf mass sits high and behind; shin bone keeps the front line straight
    p.poly([(k * 0.96, 1), (k * 0.80, ln * 0.3), (a * 1.25, ln * 0.7),
            (a * 1.05, ln), (-a * 1.05, ln), (-a * 1.5, ln * 0.66),
            (-c * 1.28, ln * 0.3), (-c * 1.05, ln * 0.08), (-k * 0.98, 1)],
           SKIN, smooth=10)
    p.poly([(-a * 0.2, ln), (-a * 1.05, ln), (-a * 1.5, ln * 0.66),
            (-c * 1.28, ln * 0.3), (-c * 1.05, ln * 0.08), (-k * 0.5, 1),
            (-k * 0.3, ln * 0.5)], SHADE, layer="shade", smooth=8)
    p.seam((0, 0), k * 1.05)
    p.seam((0, ln), a * 1.1)
    return p


def foot() -> Part:
    fl, fh, a = D["foot_len"], D["foot_h"], D["ankle"] * 0.5
    p = reg(Part("body/foot"))
    p.poly([(-a * 1.3, -2), (a * 1.1, -1), (fl * 0.45, fh * 0.25),
            (fl * 0.86, fh * 0.55), (fl, fh), (-a * 2.4, fh),
            (-a * 2.9, fh * 0.45)], SKIN, smooth=9)
    p.poly([(-a * 2.9, fh * 0.45), (fl, fh), (-a * 2.4, fh)], SHADE,
           layer="shade", smooth=5)
    p.seam((0, 0), a * 1.2)
    return p


# ------------------------------------------------------------------- arms
def upper_arm() -> Part:
    ln, t, e = BONE["upper_arm"], D["arm_top"] * 0.5, D["elbow"] * 0.5
    p = reg(Part("body/upper_arm"))
    p.poly([(t * 0.95, 1), (t * 0.92, ln * 0.4), (e, ln), (-e, ln),
            (-t * 1.02, ln * 0.42), (-t * 0.98, 1)], SKIN, smooth=10)
    p.poly([(-t * 0.25, 1), (-e * 0.4, ln), (-e, ln), (-t * 1.02, ln * 0.42),
            (-t * 0.98, 1)], SHADE, layer="shade", smooth=7)
    p.seam((0, 0), t * 1.1)
    p.seam((0, ln), e * 1.05)
    return p


def forearm() -> Part:
    ln, e, w = BONE["forearm"], D["elbow"] * 0.5, D["wrist"] * 0.5
    p = reg(Part("body/forearm"))
    # forearm starts no wider than the elbow it hangs from, then tapers
    p.poly([(e * 0.96, 1), (e * 0.86, ln * 0.3), (w * 1.08, ln * 0.72),
            (w, ln), (-w, ln), (-w * 1.22, ln * 0.68),
            (-e * 1.0, ln * 0.26), (-e * 0.96, 1)], SKIN, smooth=10)
    p.poly([(-w * 0.2, ln), (-w, ln), (-w * 1.22, ln * 0.68),
            (-e * 1.0, ln * 0.26), (-e * 0.5, 1)], SHADE, layer="shade",
           smooth=7)
    p.seam((0, 0), e * 1.05)
    p.seam((0, ln), w * 1.1)
    return p


def hand() -> Part:
    ln, w = BONE["hand"], D["wrist"] * 0.5
    p = reg(Part("body/hand"))
    p.poly([(w * 1.0, 1), (w * 1.35, ln * 0.45), (w * 1.1, ln * 0.9),
            (0, ln), (-w * 1.2, ln * 0.88), (-w * 1.45, ln * 0.42),
            (-w * 1.0, 1)], SKIN, smooth=10)
    p.poly([(-w * 0.3, 1), (-w * 0.4, ln * 0.9), (-w * 1.2, ln * 0.88),
            (-w * 1.45, ln * 0.42), (-w * 1.0, 1)], SHADE, layer="shade",
           smooth=7)
    p.seam((0, 0), w * 1.1)
    return p


# ------------------------------------------------------------------ torso
def torso() -> Part:
    ln = BONE["torso"]
    wa, ch, sh = D["waist"] * 0.5, D["chest"] * 0.5, D["shoulder"] * 0.5
    p = reg(Part("body/torso", margin=7.0))
    # profile: chest forward of the waist, back curving in at the small
    p.poly([(wa * 0.98, 2), (ch * 1.02, -ln * 0.40), (ch * 0.96, -ln * 0.74),
            (sh * 0.72, -ln), (-sh * 0.80, -ln), (-ch * 1.04, -ln * 0.70),
            (-wa * 1.02, -ln * 0.34), (-wa * 0.96, 2)], SKIN, smooth=12)
    p.poly([(-wa * 0.25, 2), (-ch * 0.3, -ln * 0.5), (-sh * 0.3, -ln),
            (-sh * 0.80, -ln), (-ch * 1.04, -ln * 0.70),
            (-wa * 1.02, -ln * 0.34), (-wa * 0.96, 2)], SHADE, layer="shade",
           smooth=9)
    # neck rises out of the shoulders, set back from the chest
    p.poly([(D["neck"] * 0.42, -ln - 1), (D["neck"] * 0.40, -ln - BONE["neck"] - 4),
            (-D["neck"] * 0.56, -ln - BONE["neck"] - 4),
            (-D["neck"] * 0.58, -ln - 1)], SKIN, smooth=5)
    p.seam((0, -ln - BONE["neck"] - 3), D["neck"] * 0.5)
    p.seam((0, 2), wa * 1.0)
    p.seam((sh * 0.6, -ln + 4), D["arm_top"] * 0.6)
    p.seam((-sh * 0.6, -ln + 4), D["arm_top"] * 0.6)
    return p


def pelvis() -> Part:
    ln, wa, hp = BONE["pelvis"], D["waist"] * 0.5, D["hip"] * 0.5
    p = reg(Part("body/hips"))
    p.poly([(wa * 1.0, -ln), (hp * 0.92, -ln * 0.42), (hp * 0.70, 4),
            (-hp * 0.78, 6), (-hp * 1.04, -ln * 0.40), (-wa * 1.02, -ln)],
           SKIN, smooth=10)
    p.poly([(-hp * 0.2, 4), (-hp * 0.78, 6), (-hp * 1.04, -ln * 0.40),
            (-wa * 1.02, -ln), (-wa * 0.3, -ln)], SHADE, layer="shade",
           smooth=8)
    p.seam((0, -ln), wa * 1.0)
    p.seam((-hp * 0.34, 4), D["thigh_top"] * 0.62)
    p.seam((hp * 0.30, 4), D["thigh_top"] * 0.62)
    return p


def head() -> Part:
    hh, hd = BONE["head"], D["head"] * 0.5
    p = reg(Part("body/head", margin=7.0))
    # plain profile skull: cranium, brow, nose bump, lips, chin, jaw to ear
    p.poly([(hd * 0.62, -hh * 0.06), (hd * 0.86, -hh * 0.20),
            (hd * 0.94, -hh * 0.33), (hd * 1.08, -hh * 0.44),
            (hd * 0.92, -hh * 0.56), (hd * 0.96, -hh * 0.70),
            (hd * 0.72, -hh * 0.88), (hd * 0.22, -hh * 0.99),
            (-hd * 0.34, -hh * 0.96), (-hd * 0.82, -hh * 0.76),
            (-hd * 1.00, -hh * 0.48), (-hd * 0.84, -hh * 0.22),
            (-hd * 0.44, -hh * 0.06), (0.0, -hh * 0.015)], SKIN, smooth=13)
    p.poly([(-hd * 0.12, -hh * 0.02), (-hd * 0.30, -hh * 0.5),
            (-hd * 0.22, -hh * 0.96), (-hd * 0.34, -hh * 0.96),
            (-hd * 0.82, -hh * 0.76), (-hd * 1.00, -hh * 0.48),
            (-hd * 0.84, -hh * 0.22), (-hd * 0.44, -hh * 0.06)],
           SHADE, layer="shade", smooth=10)
    # ear only - no face, this is the base model
    p.stroke([(-hd * 0.26, -hh * 0.52), (-hd * 0.10, -hh * 0.46),
              (-hd * 0.20, -hh * 0.38)], 1.8, SHADE, smooth=7)
    p.seam((0, -hh * 0.03), D["neck"] * 0.5)
    return p


def build():
    thigh(); shin(); foot()
    upper_arm(); forearm(); hand()
    torso(); pelvis(); head()
    manifest = {
        "_comment": "Generated by tools/artgen/base_model.py - do not hand-edit.",
        "landmarks": L, "bones": BONE, "depths": D,
        "texture_scale": round(1.0 / ART_SCALE, 6),
        "parts": {},
    }
    for name, part in sorted(parts.items()):
        img, pivot = part.render()
        path = os.path.join(OUT_DIR, name + ".png")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        img.save(path)
        manifest["parts"][name] = {
            "texture": f"res://assets/characters/base_model/{name}.png",
            "size": [img.width, img.height],
            "pivot": [round(pivot[0], 3), round(pivot[1], 3)],
        }
    with open(os.path.join(OUT_DIR, "rig_metrics.json"), "w") as fh:
        json.dump(manifest, fh, indent=2, sort_keys=True)
    print(f"{len(parts)} parts -> {OUT_DIR}")
    return manifest


if __name__ == "__main__":
    build()

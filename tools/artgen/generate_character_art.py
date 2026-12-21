#!/usr/bin/env python3
"""
Generates Kagerai character rig art for a given design preset.

ORIGINAL DESIGN NOTE
--------------------
Every shape, colour and emblem here is authored from scratch for this project.
No third-party or licensed artwork is used, traced or referenced.

STATUS: production-intent placeholders - clean, consistent and correctly
pivoted so the game reads as finished today, and replaceable part-for-part
later without touching gameplay code.

Usage:
    python3 tools/artgen/generate_character_art.py                # all designs
    python3 tools/artgen/generate_character_art.py --design emberveil
"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from designs import ALL, BY_ID, Design, derive_metrics
from draw_lib import Part
from rig_spec import FAR_SIDE_TINT

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


class CharacterBuilder:
    """Builds every rig part for one design. Branches on outfit flags only."""

    def __init__(self, design: Design):
        self.d = design
        self.m = derive_metrics(design)
        self.c = design.colors()
        self.b = self.m["bulk"]
        self.parts: dict[str, Part] = {}

    def add(self, part: Part) -> Part:
        self.parts[part.name] = part
        return part

    # ----------------------------------------------------------------- legs
    def thigh(self):
        length, r0, r1 = self.m["bones"]["thigh"]
        c = self.c
        p = self.add(Part("body/thigh"))
        p.capsule((0, 0), (0, length), r0, r1, c["pants"])
        p.capsule((-r0 * 0.36, 3), (-r1 * 0.34, length), r0 - 3, r1 - 2,
                  c["pants_shade"], layer="shade")
        p.stroke([(4, length * 0.2), (3, length * 0.5), (5, length * 0.78)],
                 1.6, c["pants_shade"])
        return p

    def shin(self):
        length, r0, r1 = self.m["bones"]["shin"]
        c = self.c
        style = self.d.flag("legs", "wrapped")
        p = self.add(Part("body/shin"))
        p.capsule((0, 0), (0, length), r0, r1, c["pants"])
        if style == "wrapped":
            top = length * 0.42
            p.capsule((0, top), (0, length), r0 - 1.5, r1, c["wrap"])
            for i in range(4):
                y = top + 5 + i * (length * 0.11)
                p.stroke([(-r0 * 0.62, y), (r0 * 0.58, y - 2.2)], 1.5, c["wrap_shade"])
        elif style == "guarded":
            top = length * 0.34
            p.poly([(-r0 + 1, top), (r0 - 1, top - 1), (r1 + 1.5, length - 1),
                    (-r1 - 1.5, length)], c["metal"])
            p.stroke([(-r0 + 2, top + 7), (r0 - 2, top + 6)], 1.8, c["metal_shade"])
            p.stroke([(-r1 - 1, length * 0.76), (r1 + 1, length * 0.74)], 1.8,
                     c["metal_shade"])
        else:
            p.stroke([(-r0 * 0.5, length * 0.52), (r0 * 0.5, length * 0.5)], 1.6,
                     c["pants_shade"])
        p.capsule((-r0 * 0.36, 2), (-r1 * 0.3, length), r0 - 3, r1 - 2,
                  c["pants_shade"], layer="shade")
        return p

    def foot(self):
        f = self.m["foot"]
        toe, heel, hgt = f["toe"], f["heel"], f["height"]
        c = self.c
        p = self.add(Part("body/foot"))
        if self.d.flag("feet", "sandal") == "boot":
            p.poly([(-heel - 1, -7), (toe - 5, -6), (toe, 4), (toe - 2, hgt),
                    (-heel, hgt), (-heel - 2, 2)], c["sandal"])
            p.poly([(-heel - 2, hgt - 4), (toe - 1, hgt - 5), (toe - 2, hgt),
                    (-heel, hgt)], c["sandal_shade"], silhouette=False)
            p.stroke([(-heel, -4), (toe - 7, -3)], 2.2, c["sandal_shade"])
            p.capsule((-4, -5), (toe - 12, -4), 5.0 * self.b, 4.0 * self.b,
                      c["sandal_shade"], layer="shade", silhouette=False)
        else:
            p.capsule((-2, 1), (toe - 8, 5), 8.0 * self.b, 6.0 * self.b, c["skin"])
            p.poly([(-heel, 2), (toe, 5), (toe - 1, hgt - 2), (-heel + 2, hgt)],
                   c["sandal"])
            p.capsule((-4, 1), (toe - 10, 4), 6.0 * self.b, 4.0 * self.b,
                      c["skin_shade"], layer="shade", silhouette=False)
            p.stroke([(-4, 1), (2, -2), (8, 2)], 3.0, c["sandal_shade"])
            p.stroke([(10, 4), (toe - 6, 5)], 2.0, c["sandal_shade"])
        return p

    # ----------------------------------------------------------------- arms
    def upper_arm(self):
        length, r0, r1 = self.m["bones"]["upper_arm"]
        c = self.c
        sleeves = self.d.flag("sleeves", "full")
        p = self.add(Part("body/upper_arm"))
        if sleeves == "full":
            p.capsule((0, 0), (0, length), r0, r1, c["jacket"])
            p.stroke([(-r0 + 2, 5.5), (r0 - 2, 4.0)], 1.6, c["jacket_light"])
            p.stroke([(-r1 - 0.5, length - 4), (r1 + 0.5, length - 5)], 2.0,
                     c["jacket_shade"])
            shade = c["jacket_shade"]
        else:
            p.capsule((0, 0), (0, length), r0, r1, c["skin"])
            cap = length * (0.32 if sleeves == "short" else 0.12)
            p.capsule((0, -1), (0, cap), r0 + 0.8, r0 - 0.5,
                      c["jacket"] if sleeves == "short" else c["wrap"])
            p.stroke([(-r0, cap), (r0, cap - 1.5)], 1.8,
                     c["jacket_shade"] if sleeves == "short" else c["wrap_shade"])
            if sleeves == "none":
                for i in range(2):
                    y = cap + 6 + i * 7.0
                    p.stroke([(-r0 + 1, y), (r0 - 1, y - 1.6)], 1.5, c["wrap_shade"])
            shade = c["skin_shade"]
        p.capsule((-r0 * 0.36, 2), (-r1 * 0.33, length), r0 - 3, r1 - 2.5,
                  shade, layer="shade")
        return p

    def forearm(self):
        length, r0, r1 = self.m["bones"]["forearm"]
        c = self.c
        p = self.add(Part("body/forearm"))
        p.capsule((0, 0), (0, length), r0, r1, c["skin"])
        p.capsule((0, 0), (0, length * 0.60), r0, r1 + 1.8, c["wrap"])
        p.capsule((-r0 * 0.37, 2), (-r1 * 0.36, length), r0 - 3, r1 - 2,
                  c["skin_shade"], layer="shade")
        for i in range(4):
            y = 4.5 + i * (length * 0.13)
            p.stroke([(-r0 - 0.5, y), (r0 - 0.3, y - 1.8)], 1.5, c["wrap_shade"])
        return p

    def hand(self):
        length, r0, r1 = self.m["bones"]["hand"]
        c = self.c
        p = self.add(Part("body/hand"))
        p.capsule((0, 3.0), (1.2, length - 3.0), r0, r1, c["skin"])
        p.circle((2.6, 6.0), r0 * 0.55, c["skin"])
        p.capsule((-3.0, 4.0), (-2.2, length - 4.0), r0 - 3.6, r1 - 2.8,
                  c["skin_shade"], layer="shade")
        p.stroke([(-r0 + 1.6, 8.6), (r0 - 1.6, 7.6)], 1.5, c["skin_shade"])
        p.stroke([(0.5, 10.0), (1.4, length - 5.0)], 1.3, c["skin_shade"])
        return p

    # ---------------------------------------------------------------- torso
    def torso(self):
        t = self.m["torso"]
        L, wr, cr = t["length"], t["waist_r"], t["chest_r"]
        sx = self.m["shoulder_x"]
        c = self.c
        style = self.d.flag("torso", "open_jacket")
        neck = self.d.flag("neck", "none")
        p = self.add(Part("body/torso", margin=7.0))

        if style == "cloak":
            p.poly([(-wr - 5, 4), (-cr - 4, -L * 0.45), (-cr - 2, -L * 0.8),
                    (-sx - 6, -L), (sx + 6, -L), (cr + 2, -L * 0.8),
                    (cr + 4, -L * 0.45), (wr + 5, 4)], c["jacket"])
            p.poly([(-wr - 5, 4), (-cr - 4, -L * 0.45), (-cr - 2, -L * 0.8),
                    (-sx - 6, -L), (-5, -L), (-8, 4)], c["jacket_shade"], layer="shade")
            p.poly([(-10, -L + 3), (10, -L + 3), (7, -L * 0.52), (0, -L * 0.42),
                    (-7, -L * 0.52)], c["wrap"], silhouette=False)
            for x in (-wr - 1, 2, wr + 1):
                p.stroke([(x, -L * 0.55), (x * 1.08, 2)], 1.8, c["jacket_shade"])
            p.stroke([(-11, -L * 0.46), (11, -L * 0.46)], 2.4, c["accent"])
        elif style == "plated_vest":
            p.poly([(-wr, 0), (-cr + 1, -L * 0.45), (-cr - 1, -L * 0.78),
                    (-sx - 4, -L), (sx + 4, -L), (cr + 1, -L * 0.78),
                    (cr - 1, -L * 0.45), (wr, 0)], c["jacket"])
            p.poly([(-wr, 0), (-cr + 1, -L * 0.45), (-cr - 1, -L * 0.78),
                    (-sx - 4, -L), (-6, -L), (-9, 0)], c["jacket_shade"], layer="shade")
            # chest plate + belt rig
            p.poly([(-cr + 4, -L * 0.82), (cr - 4, -L * 0.82), (cr - 7, -L * 0.34),
                    (-cr + 7, -L * 0.34)], c["metal"], silhouette=False)
            p.stroke([(-cr + 6, -L * 0.6), (cr - 6, -L * 0.6)], 2.0, c["metal_shade"])
            p.stroke([(0, -L * 0.8), (0, -L * 0.36)], 2.0, c["metal_shade"])
            p.poly([(-wr - 1, -L * 0.3), (wr + 1, -L * 0.3), (wr + 1, -L * 0.18),
                    (-wr - 1, -L * 0.18)], c["accent_shade"], silhouette=False)
            p.stroke([(-14, -L + 4), (14, -L + 4)], 3.0, c["jacket_shade"])
        elif style == "long_coat":
            p.poly([(-wr - 2, 2), (-cr, -L * 0.45), (-cr - 1, -L * 0.8),
                    (-sx - 5, -L), (sx + 5, -L), (cr + 1, -L * 0.8),
                    (cr, -L * 0.45), (wr + 2, 2)], c["jacket"])
            p.poly([(-wr - 2, 2), (-cr, -L * 0.45), (-cr - 1, -L * 0.8),
                    (-sx - 5, -L), (-5, -L), (-8, 2)], c["jacket_shade"], layer="shade")
            p.poly([(-9, -L + 2), (9, -L + 2), (6, -L * 0.5), (0, -L * 0.38),
                    (-6, -L * 0.5)], c["jacket_shade"], silhouette=False)
            p.stroke([(-10, -L + 3), (-5, -L * 0.52), (0, -L * 0.4)], 2.6, c["accent"])
            p.stroke([(10, -L + 3), (5, -L * 0.52), (0, -L * 0.4)], 2.6, c["accent"])
            p.stroke([(0, -L * 0.36), (1, -2)], 2.0, c["jacket_light"])
        else:  # open_jacket
            p.poly([(-wr, 0), (-cr + 2, -L * 0.45), (-cr, -L * 0.78),
                    (-sx - 3, -L), (sx + 3, -L), (cr, -L * 0.78),
                    (cr - 2, -L * 0.45), (wr, 0)], c["jacket"])
            p.poly([(-wr, 0), (-cr + 2, -L * 0.45), (-cr, -L * 0.78),
                    (-sx - 3, -L), (-6, -L), (-9, 0)], c["jacket_shade"], layer="shade")
            p.poly([(-11, -L + 2), (11, -L + 2), (6, -L * 0.6), (0, -L * 0.48),
                    (-6, -L * 0.6)], c["jacket_shade"], silhouette=False)
            p.stroke([(-12, -L + 3), (-7, -L * 0.62), (0, -L * 0.5)], 2.4,
                     c["jacket_light"])
            p.stroke([(12, -L + 3), (7, -L * 0.62), (0, -L * 0.5)], 2.4,
                     c["jacket_light"])
            p.stroke([(1, -L * 0.46), (2, -L * 0.2), (1, -2)], 2.2, c["accent"])
            p.stroke([(-cr + 3, -L * 0.42), (-wr + 2, -L * 0.1)], 1.8, c["jacket_shade"])
            p.stroke([(cr - 3, -L * 0.42), (wr - 2, -L * 0.1)], 1.8, c["jacket_shade"])

        if neck == "high_collar":
            p.poly([(-13, -L - 13), (13, -L - 13), (11, -L + 2), (-11, -L + 2)],
                   c["jacket"])
            p.stroke([(-11, -L - 10), (11, -L - 10)], 2.2, c["accent"])
        elif neck == "hood_collar":
            p.poly([(-16, -L - 7), (16, -L - 7), (13, -L + 4), (-13, -L + 4)],
                   c["jacket_light"])
            p.stroke([(-13, -L - 3), (13, -L - 3)], 2.0, c["jacket_shade"])
        return p

    def hips(self):
        pv = self.m["pelvis"]
        L, tr, br = pv["length"], pv["top_r"], pv["bottom_r"]
        hx = self.m["hip_x"]
        c = self.c
        p = self.add(Part("body/hips"))
        p.poly([(-br, 2), (-tr, -L), (tr, -L), (br, 2)], c["pants"])
        p.poly([(-br, 2), (-tr, -L), (-5, -L), (-4, 2)], c["pants_shade"], layer="shade")
        p.poly([(-tr - 1, -L - 1), (tr + 1, -L - 1), (tr + 1, -L + 5), (-tr - 1, -L + 5)],
               c["accent_shade"], silhouette=False)
        p.poly([(hx - 4, -L + 4), (hx + 9, -L + 5), (hx + 8, 2), (hx - 5, 1)],
               c["sandal"])
        p.stroke([(hx - 4, -L + 8), (hx + 8, -L + 9)], 1.8, c["metal_shade"])
        return p

    def coat_tail(self):
        """Hanging coat panel, parented at the hips and drawn behind the legs."""
        c = self.c
        length = self.m["bones"]["thigh"][0] * 1.15
        p = self.add(Part("outfit/coat_tail"))
        p.poly([(-20, -4), (20, -4), (24, length * 0.6), (16, length),
                (-15, length), (-23, length * 0.6)], c["jacket"])
        p.poly([(-20, -4), (-3, -4), (-5, length), (-15, length),
                (-23, length * 0.6)], c["jacket_shade"], layer="shade")
        p.stroke([(0, 4), (1, length - 6)], 1.8, c["jacket_light"])
        p.stroke([(-15, length - 3), (16, length - 4)], 2.0, c["accent_shade"])
        return p

    def pauldron(self):
        c = self.c
        r = 13.0 * self.b
        p = self.add(Part("gear/pauldron"))
        p.poly([(-r, -3), (r, -3), (r + 1.5, 11), (-r - 1.5, 11)], c["metal"])
        p.stroke([(-r, 5), (r, 5)], 2.0, c["metal_shade"])
        p.poly([(-r, -3), (-2, -3), (-3, 11), (-r - 1.5, 11)], c["metal_shade"],
               layer="shade")
        return p

    # ----------------------------------------------------------------- head
    def head(self):
        h, w = self.m["head"]["height"], self.m["head"]["width"]
        hw = w * 0.5
        c = self.c
        p = self.add(Part("body/head", margin=7.0))
        p.capsule((-1, 2), (-1, -12), 7.5 * self.b, 8.5 * self.b, c["skin"])
        p.capsule((-5, 2), (-5, -10), 5.0, 5.5, c["skin_shade"], layer="shade")
        p.poly([(-hw, -h * 0.60), (-hw + 2, -h * 0.84), (-hw * 0.4, -h),
                (hw * 0.3, -h), (hw * 0.78, -h * 0.80), (hw * 0.92, -h * 0.57),
                (hw * 0.83, -h * 0.35), (hw * 0.52, -h * 0.16), (0.5, -h * 0.095),
                (-hw * 0.4, -h * 0.19), (-hw * 0.78, -h * 0.38)], c["skin"])
        p.ellipse((-hw * 0.3, -h * 0.5), 6.5, 9.5, c["skin"])
        p.poly([(-hw, -h * 0.60), (-hw + 2, -h * 0.84), (-hw * 0.4, -h),
                (-hw * 0.18, -h), (-hw * 0.26, -h * 0.63), (-hw * 0.4, -h * 0.19),
                (-hw * 0.78, -h * 0.38)], c["skin_shade"], layer="shade")
        p.stroke([(-hw * 0.4, -h * 0.48), (-hw * 0.26, -h * 0.43)], 1.4, c["skin_shade"])
        eye_y = -h * 0.49
        for cx, scale in ((hw * 0.52, 1.0), (-hw * 0.04, 0.88)):
            p.ellipse((cx, eye_y), 5.4 * scale, 4.2 * scale, c["eye_white"],
                      silhouette=False)
            p.ellipse((cx + 1.2 * scale, eye_y + 0.3), 3.0 * scale, 3.4 * scale,
                      c["iris"], silhouette=False)
            p.ellipse((cx + 1.2 * scale, eye_y + 1.4), 1.9 * scale, 1.9 * scale,
                      c["iris_dark"], silhouette=False)
            p.ellipse((cx - 0.9 * scale, eye_y - 1.5), 1.3 * scale, 1.3 * scale,
                      c["eye_white"], silhouette=False)
            p.stroke([(cx - 5.6 * scale, eye_y - 2.4), (cx, eye_y - 4.4),
                      (cx + 5.4 * scale, eye_y - 2.0)], 2.3, c["outline"])
            p.stroke([(cx - 5.2 * scale, eye_y - 7.4), (cx + 0.5, eye_y - 8.6),
                      (cx + 5.0 * scale, eye_y - 6.6)], 2.0, c["hair"])
        p.stroke([(hw * 0.83, -h * 0.41), (hw * 0.89, -h * 0.35)], 1.5, c["skin_shade"])
        p.stroke([(hw * 0.48, -h * 0.24), (hw * 0.70, -h * 0.25)], 1.5, c["skin_shade"])
        return p

    def hair_back(self):
        h = self.m["head"]["height"]
        hw = self.m["head"]["width"] * 0.5
        c = self.c
        style = self.d.flag("hair", "spiky")
        p = self.add(Part("hair/hair_back", margin=7.0))
        if style == "long_tied":
            p.poly([(-hw + 2, -h * 0.9), (-hw * 0.3, -h - 3), (hw * 0.5, -h - 2),
                    (hw * 0.95, -h * 0.82), (hw, -h * 0.6), (hw * 0.5, -h * 0.72),
                    (-hw * 0.2, -h * 0.78), (-hw * 0.7, -h * 0.5),
                    (-hw * 0.95, -h * 0.1), (-hw * 1.5, h * 0.42),
                    (-hw * 1.05, h * 0.46), (-hw * 0.72, -h * 0.05),
                    (-hw * 0.9, -h * 0.55)], c["hair"])
            p.poly([(-hw * 0.95, -h * 0.1), (-hw * 1.5, h * 0.42),
                    (-hw * 1.05, h * 0.46), (-hw * 0.72, -h * 0.05)],
                   c["hair_shade"], layer="shade")
            p.stroke([(-hw * 0.95, -h * 0.22), (-hw * 1.25, h * 0.3)], 2.0,
                     c["hair_light"])
        elif style == "flat":
            p.poly([(-hw - 1, -h * 0.84), (-hw * 0.4, -h - 2), (hw * 0.4, -h - 2),
                    (hw * 0.95, -h * 0.80), (hw * 0.98, -h * 0.58),
                    (hw * 0.4, -h * 0.68), (-hw * 0.3, -h * 0.72),
                    (-hw * 0.85, -h * 0.5), (-hw - 3, -h * 0.3)], c["hair"])
            p.poly([(-hw - 1, -h * 0.84), (-hw * 0.5, -h - 2), (-hw * 0.2, -h - 1),
                    (-hw * 0.85, -h * 0.5), (-hw - 3, -h * 0.3)],
                   c["hair_shade"], layer="shade")
        else:  # spiky
            p.poly([(-hw * 0.87, -h * 0.9), (-hw * 0.35, -h - 3), (hw * 0.35, -h - 2),
                    (hw * 0.83, -h * 0.83), (hw * 0.96, -h * 0.63),
                    (hw * 0.6, -h * 0.73), (hw * 0.26, -h * 0.66),
                    (-hw * 0.17, -h * 0.77), (-hw * 0.6, -h * 0.70),
                    (-hw * 0.78, -h * 0.5), (-hw * 1.22, -h * 0.57),
                    (-hw * 1.04, -h * 0.33), (-hw * 1.43, -h * 0.43),
                    (-hw * 1.13, -h * 0.73)], c["hair"])
            p.poly([(-hw * 0.78, -h * 0.5), (-hw * 1.22, -h * 0.57),
                    (-hw * 1.04, -h * 0.33), (-hw * 1.43, -h * 0.43),
                    (-hw * 1.13, -h * 0.73)], c["hair_shade"], layer="shade")
            p.stroke([(-hw * 0.6, -h * 0.87), (-hw * 0.87, -h * 0.63)], 2.0,
                     c["hair_light"])
        return p

    def hair_front(self):
        h = self.m["head"]["height"]
        hw = self.m["head"]["width"] * 0.5
        c = self.c
        style = self.d.flag("hair", "spiky")
        p = self.add(Part("hair/hair_front", margin=7.0))
        if style == "flat":
            p.poly([(-hw - 1, -h * 0.82), (-hw * 0.5, -h - 2), (hw * 0.4, -h - 1),
                    (hw * 0.93, -h * 0.79), (hw * 0.95, -h * 0.62),
                    (hw * 0.3, -h * 0.70), (-hw * 0.45, -h * 0.66),
                    (-hw - 2, -h * 0.70)], c["hair"])
            p.poly([(-hw - 1, -h * 0.82), (-hw * 0.5, -h - 2), (-hw * 0.2, -h - 1),
                    (-hw * 0.45, -h * 0.66), (-hw - 2, -h * 0.70)],
                   c["hair_shade"], layer="shade")
            p.stroke([(hw * 0.1, -h * 0.94), (hw * 0.6, -h * 0.74)], 2.0,
                     c["hair_light"])
        else:
            p.poly([(-hw * 0.91, -h * 0.83), (-hw * 0.52, -h - 2), (hw * 0.26, -h - 1),
                    (hw * 0.83, -h * 0.82), (hw * 0.91, -h * 0.67),
                    (hw * 0.57, -h * 0.77), (hw * 0.43, -h * 0.6),
                    (hw * 0.13, -h * 0.73), (-hw * 0.13, -h * 0.57),
                    (-hw * 0.35, -h * 0.75), (-hw * 0.7, -h * 0.62),
                    (-hw * 0.83, -h * 0.73)], c["hair"])
            p.poly([(-hw * 0.91, -h * 0.83), (-hw * 0.52, -h - 2), (-hw * 0.17, -h - 1),
                    (-hw * 0.26, -h * 0.67), (-hw * 0.7, -h * 0.62),
                    (-hw * 0.83, -h * 0.73)], c["hair_shade"], layer="shade")
            p.stroke([(hw * 0.09, -h * 0.93), (hw * 0.52, -h * 0.77)], 2.2,
                     c["hair_light"])
            p.stroke([(-hw * 0.43, -h * 0.95), (-hw * 0.7, -h * 0.75)], 1.8,
                     c["hair_light"])
        return p

    def head_gear(self):
        gear = self.d.flag("head_gear", "none")
        if gear == "none":
            return None
        h = self.m["head"]["height"]
        hw = self.m["head"]["width"] * 0.5
        c = self.c
        p = self.add(Part("gear/head_gear", margin=7.0))
        if gear == "hood":
            p.poly([(-hw * 1.5, -h * 0.28), (-hw * 1.35, -h * 0.82),
                    (-hw * 0.6, -h - 10), (hw * 0.5, -h - 8),
                    (hw * 1.12, -h * 0.75), (hw * 1.0, -h * 0.52),
                    (hw * 0.62, -h * 0.72), (-hw * 0.2, -h * 0.80),
                    (-hw * 0.85, -h * 0.62), (-hw * 1.05, -h * 0.2)], c["jacket"])
            p.poly([(-hw * 1.5, -h * 0.28), (-hw * 1.35, -h * 0.82),
                    (-hw * 0.75, -h - 9), (-hw * 0.4, -h - 8),
                    (-hw * 0.85, -h * 0.62), (-hw * 1.05, -h * 0.2)],
                   c["jacket_shade"], layer="shade")
            p.stroke([(hw * 0.95, -h * 0.68), (-hw * 0.3, -h * 0.86)], 2.2,
                     c["jacket_light"])
            p.stroke([(-hw * 1.42, -h * 0.5), (-hw * 1.1, -h * 0.26)], 2.0,
                     c["accent"])
        else:  # headband
            band_y = -h * 0.76
            p.poly([(-hw - 1, band_y - 6), (hw - 2, band_y - 7),
                    (hw - 1, band_y + 4), (-hw - 1, band_y + 4)], c["jacket_shade"])
            p.poly([(-hw + 1, band_y - 5), (-hw - 12, band_y + 4),
                    (-hw - 19, band_y + 20), (-hw - 11, band_y + 16),
                    (-hw - 2, band_y + 3)], c["jacket_shade"])
            p.poly([(-hw + 3, band_y - 1), (-hw - 8, band_y + 10),
                    (-hw - 13, band_y + 24), (-hw - 5, band_y + 14),
                    (-hw + 2, band_y + 5)], c["jacket"], silhouette=False)
            p.poly([(-11, band_y - 6), (13, band_y - 6.5), (13, band_y + 3.5),
                    (-11, band_y + 3.5)], c["metal"])
            p.stroke([(-5, band_y + 1.5), (0, band_y - 4), (5, band_y + 1.5)], 1.8,
                     c["metal_shade"])
            p.stroke([(2, band_y + 2), (6, band_y - 3)], 1.6, c["metal_shade"])
            p.stroke([(-hw - 1, band_y + 3), (hw - 2, band_y + 2)], 1.6,
                     c["outline_soft"])
        return p

    def scarf(self, index: int, taper: float):
        c = self.c
        p = self.add(Part(f"outfit/scarf_{index}"))
        length = 24.0
        r0, r1 = 7.5 * taper, 6.0 * taper
        p.poly([(-r0, 0), (r0, 0), (r1 + 1.5, length), (-r1 - 1.5, length)], c["scarf"])
        p.poly([(-r0, 0), (-1.0, 0), (-1.0, length), (-r1 - 1.5, length)],
               c["scarf_shade"], layer="shade")
        p.stroke([(-r1, length - 3), (r1, length - 3)], 1.6, c["scarf_shade"])
        return p

    # ------------------------------------------------------------------ run
    def build(self):
        self.thigh(); self.shin(); self.foot()
        self.upper_arm(); self.forearm(); self.hand()
        self.torso(); self.hips(); self.head()
        self.hair_back(); self.hair_front(); self.head_gear()
        if self.d.flag("neck", "none") == "scarf":
            for i, taper in enumerate((1.0, 0.9, 0.78), start=1):
                self.scarf(i, taper)
        if self.d.flag("torso", "") == "long_coat":
            self.coat_tail()
        if self.d.flag("torso", "") == "plated_vest":
            self.pauldron()
        return self.parts


def emit(design: Design, verbose: bool = True) -> str:
    builder = CharacterBuilder(design)
    builder.build()
    out_dir = os.path.join(ROOT, "assets", "characters", design.id)
    m = builder.m
    manifest = {
        "_comment": "Generated by tools/artgen/generate_character_art.py - do not hand-edit.",
        "design_id": design.id,
        "design_name": design.name,
        "joints": {k: round(v, 3) for k, v in m["joints"].items()},
        "shoulder_x": m["shoulder_x"],
        "hip_x": m["hip_x"],
        "bones": {k: {"length": round(v[0], 3), "r0": round(v[1], 3),
                      "r1": round(v[2], 3)} for k, v in m["bones"].items()},
        "far_side_tint": list(FAR_SIDE_TINT),
        "outfit": dict(design.outfit),
        "parts": {},
    }
    for name, part in sorted(builder.parts.items()):
        img, pivot = part.render()
        path = os.path.join(out_dir, name + ".png")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        img.save(path)
        manifest["parts"][name] = {
            "texture": f"res://assets/characters/{design.id}/{name}.png",
            "size": [img.width, img.height],
            "pivot": [round(pivot[0], 3), round(pivot[1], 3)],
        }
    with open(os.path.join(out_dir, "rig_metrics.json"), "w") as fh:
        json.dump(manifest, fh, indent=2, sort_keys=True)
    if verbose:
        print(f"{design.id:12s} {len(builder.parts):2d} parts  "
              f"height={m['joints']['head_top']:.0f}px  -> {out_dir}")
    return out_dir


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--design", default=None, help="design id, or all")
    args = ap.parse_args()
    targets = ALL if not args.design or args.design == "all" else [BY_ID[args.design]]
    for d in targets:
        emit(d)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

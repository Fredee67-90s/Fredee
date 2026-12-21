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
from rig_spec import ART_SCALE, FAR_SIDE_TINT, NEAR_SIDE_TINT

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
        p.capsule((0, 0), (0.5, length), r0, r1, c["pants"], rmid=r0 * 0.93)
        p.capsule((-r0 * 0.40, 4), (-r1 * 0.34, length - 2), r0 * 0.72, r1 * 0.66,
                  c["pants_shade"], layer="shade")
        p.stroke([(5, length * 0.18), (3.5, length * 0.46), (6, length * 0.76)],
                 1.7, c["pants_shade"], smooth=8)
        p.seam((0, 0), r0 * 0.94)
        p.seam((0.5, length), r1 * 0.94)
        p.contact((0, -1), r0 * 1.15, 0.45)
        return p

    def shin(self):
        length, r0, r1 = self.m["bones"]["shin"]
        c = self.c
        style = self.d.flag("legs", "wrapped")
        p = self.add(Part("body/shin"))
        # calf mass sits high on the bone, then tapers hard to the ankle
        p.capsule((0, 0), (0, length), r0, r1, c["pants"], rmid=r0 * 1.02)
        p.capsule((-r0 * 0.5, length * 0.14), (-r0 * 0.3, length * 0.46),
                  r0 * 0.62, r0 * 0.5, c["pants"], silhouette=True)
        if style == "wrapped":
            top = length * 0.44
            p.capsule((0, top), (0, length), r0 * 0.80, r1 + 0.6, c["wrap"],
                      rmid=r0 * 0.74)
            for i in range(4):
                y = top + 5 + i * (length * 0.11)
                p.stroke([(-r0 * 0.60, y), (r0 * 0.56, y - 2.4)], 1.5,
                         c["wrap_shade"])
        elif style == "guarded":
            top = length * 0.34
            p.poly([(-r0 + 1, top), (r0 - 1, top - 1), (r1 + 1.5, length - 1),
                    (-r1 - 1.5, length)], c["metal"], smooth=6)
            p.stroke([(-r0 + 2, top + 7), (r0 - 2, top + 6)], 1.8, c["metal_shade"])
            p.stroke([(-r1 - 1, length * 0.76), (r1 + 1, length * 0.74)], 1.8,
                     c["metal_shade"])
        else:
            p.stroke([(-r0 * 0.45, length * 0.5), (r0 * 0.45, length * 0.47)], 1.6,
                     c["pants_shade"])
        p.capsule((-r0 * 0.40, 3), (-r1 * 0.3, length - 1), r0 * 0.66, r1 * 0.66,
                  c["pants_shade"], layer="shade")
        p.seam((0, 0), r0 * 0.94)
        p.seam((0, length), r1 * 0.95)
        p.contact((0, -1), r0 * 1.1, 0.5)
        return p

    def foot(self):
        f = self.m["foot"]
        toe, heel, hgt = f["toe"], f["heel"], f["height"]
        c = self.c
        p = self.add(Part("body/foot"))
        if self.d.flag("feet", "sandal") == "boot":
            p.poly([(-heel - 2, -8), (toe - 6, -7), (toe + 1, 2), (toe - 1, hgt),
                    (-heel, hgt), (-heel - 3, 3)], c["sandal"], smooth=5)
            p.poly([(-heel - 3, hgt - 4), (toe, hgt - 5), (toe - 1, hgt),
                    (-heel, hgt)], c["sandal_shade"], silhouette=False)
            p.stroke([(-heel, -5), (toe - 8, -4)], 2.4, c["sandal_shade"])
            p.capsule((-4, -6), (toe - 13, -4), 5.4 * self.b, 4.2 * self.b,
                      c["sandal_shade"], layer="shade", silhouette=False)
        else:
            p.capsule((-3, 1), (toe - 9, 5.5), 8.6 * self.b, 5.6 * self.b, c["skin"])
            p.poly([(-heel, 1), (toe + 1, 5), (toe, hgt - 1), (-heel + 2, hgt)],
                   c["sandal"], smooth=4)
            p.capsule((-5, 1), (toe - 11, 4), 6.0 * self.b, 4.0 * self.b,
                      c["skin_shade"], layer="shade", silhouette=False)
            p.stroke([(-4, 0), (3, -3), (9, 2)], 3.2, c["sandal_shade"], smooth=6)
            p.stroke([(11, 4), (toe - 6, 5.5)], 2.2, c["sandal_shade"])
        p.seam((0, 0), 7.0 * self.b)
        p.contact((0, -1), 9.0 * self.b, 0.4)
        return p

    # ----------------------------------------------------------------- arms
    def upper_arm(self):
        length, r0, r1 = self.m["bones"]["upper_arm"]
        c = self.c
        sleeves = self.d.flag("sleeves", "full")
        p = self.add(Part("body/upper_arm"))
        if sleeves == "full":
            p.capsule((0, 0), (0, length), r0, r1, c["jacket"], rmid=r0 * 0.95)
            # deltoid cap: sits proud of the shoulder joint and overlaps the
            # torso, which is what reads as "connected" rather than "attached"
            p.circle((0, r0 * 0.30), r0 * 1.16, c["jacket"])
            p.stroke([(-r0 + 2, 7.5), (r0 - 2, 6.0)], 1.7, c["jacket_light"],
                     smooth=4)
            p.stroke([(-r1 - 0.5, length - 4), (r1 + 0.5, length - 5)], 2.0,
                     c["jacket_shade"])
            shade = c["jacket_shade"]
        else:
            # deltoid then a softer biceps mass, so a bare arm reads as muscle
            p.capsule((0, 0), (0, length), r0 * 0.94, r1, c["skin"], rmid=r0 * 0.9)
            p.circle((0, r0 * 0.30), r0 * 1.10, c["skin"])
            cap = length * (0.33 if sleeves == "short" else 0.13)
            p.capsule((0, -1.5), (0, cap), r0 + 1.0, r0 * 0.88,
                      c["jacket"] if sleeves == "short" else c["wrap"])
            p.stroke([(-r0 - 0.5, cap), (r0 + 0.5, cap - 1.8)], 1.9,
                     c["jacket_shade"] if sleeves == "short" else c["wrap_shade"])
            if sleeves == "none":
                for i in range(2):
                    y = cap + 7 + i * 7.5
                    p.stroke([(-r0 + 1, y), (r0 - 1, y - 1.8)], 1.5, c["wrap_shade"])
            p.stroke([(r0 * 0.3, length * 0.42), (r0 * 0.15, length * 0.66)], 1.5,
                     c["skin_shade"], smooth=6)
            shade = c["skin_shade"]
        p.capsule((-r0 * 0.40, 4), (-r1 * 0.33, length - 2), r0 * 0.68, r1 * 0.68,
                  shade, layer="shade")
        p.seam((0, 0), r0 * 1.16)
        p.seam((0, length), r1 * 0.95)
        p.contact((0, -2), r0 * 1.2, 0.40)
        return p

    def forearm(self):
        length, r0, r1 = self.m["bones"]["forearm"]
        c = self.c
        p = self.add(Part("body/forearm"))
        p.capsule((0, 0), (0, length), r0, r1, c["skin"], rmid=r0 * 0.86)
        p.capsule((0, 1.0), (0, length * 0.60), r0 * 0.93, r0 * 0.80, c["wrap"],
                  rmid=r0 * 0.88)
        p.capsule((-r0 * 0.40, 3), (-r1 * 0.36, length - 1), r0 * 0.66, r1 * 0.72,
                  c["skin_shade"], layer="shade")
        for i in range(4):
            y = 5.0 + i * (length * 0.125)
            p.stroke([(-r0 - 0.4, y), (r0 - 0.2, y - 2.0)], 1.5, c["wrap_shade"])
        p.seam((0, 0), r0 * 0.96)
        p.seam((0, length), r1 * 0.95)
        p.contact((0, -1), r0 * 1.05, 0.42)
        return p

    def hand(self):
        length, r0, r1 = self.m["bones"]["hand"]
        c = self.c
        p = self.add(Part("body/hand"))
        # closed fist: palm block, knuckle ridge, thumb wrapped across
        p.poly([(-r0 * 0.9, 1.5), (r0 * 0.88, 2.5), (r1 + 2.2, length * 0.62),
                (r1 * 0.7, length - 1), (-r1 - 1.6, length - 1.5),
                (-r0 * 0.95, length * 0.55)], c["skin"], smooth=10)
        p.circle((r0 * 0.1, length * 0.34), r0 * 0.88, c["skin"])
        p.capsule((r0 * 0.42, 3.5), (r0 * 0.1, length * 0.52), r0 * 0.44,
                  r0 * 0.36, c["skin"])
        p.capsule((-r0 * 0.42, 4.0), (-r1 * 0.5, length - 3), r0 * 0.46,
                  r1 * 0.5, c["skin_shade"], layer="shade")
        for i in range(3):
            y = length * (0.46 + i * 0.17)
            p.stroke([(-r1 * 0.9, y), (r1 * 1.1, y - 1.2)], 1.3, c["skin_shade"])
        p.stroke([(r0 * 0.35, length * 0.2), (r0 * 0.1, length * 0.5)], 1.4,
                 c["skin_shade"], smooth=5)
        p.seam((0, 0), r0 * 0.9)
        p.contact((0, 0), r0 * 1.0, 0.4)
        return p

    # ---------------------------------------------------------------- torso
    def torso(self):
        t = self.m["torso"]
        L, wr, cr = t["length"], t["waist_r"], t["chest_r"]
        sx = self.m["shoulder_x"]
        c = self.c
        style = self.d.flag("torso", "open_jacket")
        neck = self.d.flag("neck", "none")
        p = self.add(Part("body/torso", margin=8.0))

        def v_taper(pad=0.0, smooth=10):
            """Shoulder-to-waist V with a ribcage curve, not a slab."""
            return ([(-wr - pad, 1), (-cr - pad * 0.6, -L * 0.40),
                     (-cr - 1 - pad, -L * 0.72), (-sx - 2 - pad, -L * 0.93),
                     (-sx * 0.55, -L), (sx * 0.55, -L), (sx + 2 + pad, -L * 0.93),
                     (cr + 1 + pad, -L * 0.72), (cr + pad * 0.6, -L * 0.40),
                     (wr + pad, 1)], smooth)

        if style == "cloak":
            pts, sm = v_taper(pad=6.0)
            p.poly(pts, c["jacket"], smooth=sm)
            p.poly([(-wr - 6, 1), (-cr - 4, -L * 0.40), (-cr - 7, -L * 0.72),
                    (-sx - 8, -L * 0.93), (-5, -L), (-8, 1)],
                   c["jacket_shade"], layer="shade", smooth=8)
            p.poly([(-11, -L + 4), (11, -L + 4), (8, -L * 0.48), (0, -L * 0.38),
                    (-8, -L * 0.48)], c["wrap"], silhouette=False, smooth=6)
            for x in (-wr - 2, 2, wr + 2):
                p.stroke([(x, -L * 0.55), (x * 1.1, 2)], 1.8, c["jacket_shade"],
                         smooth=6)
            p.stroke([(-12, -L * 0.42), (12, -L * 0.42)], 2.6, c["accent"])
        elif style == "plated_vest":
            pts, sm = v_taper()
            p.poly(pts, c["jacket"], smooth=sm)
            p.poly([(-wr, 1), (-cr, -L * 0.40), (-cr - 1, -L * 0.72),
                    (-sx - 2, -L * 0.93), (-6, -L), (-9, 1)],
                   c["jacket_shade"], layer="shade", smooth=8)
            p.poly([(-cr + 5, -L * 0.80), (cr - 5, -L * 0.80), (cr - 9, -L * 0.30),
                    (-cr + 9, -L * 0.30)], c["metal"], silhouette=False, smooth=6)
            p.stroke([(-cr + 7, -L * 0.57), (cr - 7, -L * 0.57)], 2.0,
                     c["metal_shade"])
            p.stroke([(0, -L * 0.78), (0, -L * 0.33)], 2.0, c["metal_shade"])
            p.poly([(-wr - 2, -L * 0.27), (wr + 2, -L * 0.27), (wr + 2, -L * 0.15),
                    (-wr - 2, -L * 0.15)], c["accent_shade"], silhouette=False)
            p.stroke([(-16, -L + 5), (16, -L + 5)], 3.0, c["jacket_shade"])
        elif style == "long_coat":
            pts, sm = v_taper(pad=2.0)
            p.poly(pts, c["jacket"], smooth=sm)
            p.poly([(-wr - 2, 1), (-cr - 2, -L * 0.40), (-cr - 3, -L * 0.72),
                    (-sx - 4, -L * 0.93), (-5, -L), (-8, 1)],
                   c["jacket_shade"], layer="shade", smooth=8)
            p.poly([(-10, -L + 3), (10, -L + 3), (7, -L * 0.46), (0, -L * 0.34),
                    (-7, -L * 0.46)], c["jacket_shade"], silhouette=False, smooth=6)
            p.stroke([(-11, -L + 4), (-6, -L * 0.5), (0, -L * 0.36)], 2.6,
                     c["accent"], smooth=8)
            p.stroke([(11, -L + 4), (6, -L * 0.5), (0, -L * 0.36)], 2.6,
                     c["accent"], smooth=8)
            p.stroke([(0, -L * 0.32), (1, -2)], 2.0, c["jacket_light"])
        else:  # open_jacket
            pts, sm = v_taper()
            p.poly(pts, c["jacket"], smooth=sm)
            p.poly([(-wr, 1), (-cr, -L * 0.40), (-cr - 1, -L * 0.72),
                    (-sx - 2, -L * 0.93), (-6, -L), (-9, 1)],
                   c["jacket_shade"], layer="shade", smooth=8)
            p.poly([(-12, -L + 3), (12, -L + 3), (7, -L * 0.56), (0, -L * 0.44),
                    (-7, -L * 0.56)], c["jacket_shade"], silhouette=False, smooth=6)
            p.stroke([(-13, -L + 4), (-8, -L * 0.58), (0, -L * 0.46)], 2.5,
                     c["jacket_light"], smooth=8)
            p.stroke([(13, -L + 4), (8, -L * 0.58), (0, -L * 0.46)], 2.5,
                     c["jacket_light"], smooth=8)
            p.stroke([(1, -L * 0.42), (2, -L * 0.18), (1, -2)], 2.2, c["accent"],
                     smooth=6)
            # chest/ribcage breakup so the jacket is not a flat panel
            p.stroke([(-cr + 5, -L * 0.70), (-cr + 9, -L * 0.42)], 1.8,
                     c["jacket_shade"], smooth=5)
            p.stroke([(cr - 5, -L * 0.70), (cr - 9, -L * 0.42)], 1.8,
                     c["jacket_shade"], smooth=5)
            p.stroke([(-wr + 3, -L * 0.14), (wr - 3, -L * 0.16)], 2.0,
                     c["jacket_shade"])

        if neck in ("scarf", "none"):
            p.poly([(-13, -L - 9), (13, -L - 9), (11.5, -L + 4), (-11.5, -L + 4)],
                   c["jacket"], smooth=5)
            p.poly([(-13, -L - 9), (-2, -L - 9), (-2, -L + 4), (-11.5, -L + 4)],
                   c["jacket_shade"], layer="shade", smooth=4)
            p.stroke([(-12, -L - 6), (12, -L - 6.5)], 1.8, c["jacket_light"])
        if neck == "high_collar":
            p.poly([(-14, -L - 14), (14, -L - 14), (12, -L + 3), (-12, -L + 3)],
                   c["jacket"], smooth=5)
            p.stroke([(-12, -L - 10), (12, -L - 10)], 2.2, c["accent"])
        elif neck == "hood_collar":
            p.poly([(-18, -L - 8), (18, -L - 8), (14, -L + 5), (-14, -L + 5)],
                   c["jacket_light"], smooth=6)
            p.stroke([(-14, -L - 3), (14, -L - 3)], 2.0, c["jacket_shade"])
        p.seam((0, 1), wr * 0.8)
        return p

    def hips(self):
        pv = self.m["pelvis"]
        L, tr, br = pv["length"], pv["top_r"], pv["bottom_r"]
        hx = self.m["hip_x"]
        c = self.c
        p = self.add(Part("body/hips"))
        p.poly([(-br - 3, 6), (-br - 2, -L * 0.3), (-tr, -L), (tr, -L),
                (br + 2, -L * 0.3), (br + 3, 6)], c["pants"], smooth=9)
        p.poly([(-br - 1, 3), (-tr, -L), (-5, -L), (-4, 3)], c["pants_shade"],
               layer="shade", smooth=6)
        p.poly([(-tr - 1, -L - 1), (tr + 1, -L - 1), (tr + 1, -L + 6),
                (-tr - 1, -L + 6)], c["accent_shade"], silhouette=False)
        p.poly([(hx - 4, -L + 5), (hx + 10, -L + 6), (hx + 9, 3), (hx - 5, 2)],
               c["sandal"], smooth=5)
        p.stroke([(hx - 4, -L + 9), (hx + 9, -L + 10)], 1.8, c["metal_shade"])
        p.seam((0, -L), tr * 0.8)
        p.seam((-hx, 3), 10.0)
        p.seam((hx, 3), 10.0)
        return p

    def coat_tail(self):
        c = self.c
        length = self.m["bones"]["thigh"][0] * 1.2
        p = self.add(Part("outfit/coat_tail"))
        p.poly([(-21, -5), (21, -5), (26, length * 0.55), (17, length),
                (-16, length), (-25, length * 0.55)], c["jacket"], smooth=9)
        p.poly([(-21, -5), (-3, -5), (-5, length), (-16, length),
                (-25, length * 0.55)], c["jacket_shade"], layer="shade", smooth=7)
        p.stroke([(0, 5), (1, length - 6)], 1.8, c["jacket_light"], smooth=6)
        p.stroke([(-16, length - 4), (17, length - 5)], 2.6, c["accent"])
        p.stroke([(21, -4), (26, length * 0.55), (17, length - 2)], 2.0,
                 c["jacket_light"], smooth=8)
        return p

    def pauldron(self):
        c = self.c
        r = 14.0 * self.b
        p = self.add(Part("gear/pauldron"))
        p.poly([(-r, -5), (r, -5), (r + 2.0, 8), (r * 0.5, 13), (-r * 0.5, 13),
                (-r - 2.0, 8)], c["metal"], smooth=8)
        p.stroke([(-r, 3), (r, 3)], 2.0, c["metal_shade"])
        p.poly([(-r, -5), (-2, -5), (-3, 13), (-r * 0.5, 13), (-r - 2.0, 8)],
               c["metal_shade"], layer="shade", smooth=6)
        return p

    # ----------------------------------------------------------------- head
    def head(self):
        """Anime head in three-quarter view, facing +x.

        Laid out against fixed landmarks as fractions of head height, measured
        from the head_base joint:

            crown    -1.00      hairline -0.74
            eye line -0.50      nose     -0.28
            mouth    -0.18      chin     -0.06

        Earlier passes put the chin a quarter of a head ABOVE head_base, which
        left ~23px of bare neck hanging below the jaw. Face and neck merged
        into one pale column - the "muzzle". Anchoring the chin just above the
        joint, and keeping the neck narrower than the jaw, fixes it.
        """
        h, w = self.m["head"]["height"], self.m["head"]["width"]
        hw = w * 0.5
        c = self.c
        p = self.add(Part("body/head", margin=8.0))

        # neck: narrower than the jaw, set back under the skull, short enough
        # that the collar covers its base
        p.capsule((-hw * 0.16, -h * 0.075), (-hw * 0.16, -h * 0.24),
                  6.4 * self.b, 7.0 * self.b, c["skin"])
        p.capsule((-hw * 0.42, -h * 0.08), (-hw * 0.42, -h * 0.20), 3.8, 4.0,
                  c["skin_shade"], layer="shade")

        # cranium and jaw
        p.poly([(-hw * 1.02, -h * 0.58), (-hw * 0.92, -h * 0.84),
                (-hw * 0.44, -h * 1.00), (hw * 0.28, -h * 1.00),
                (hw * 0.82, -h * 0.84), (hw * 1.00, -h * 0.62),
                (hw * 1.00, -h * 0.44), (hw * 0.94, -h * 0.32),
                (hw * 0.76, -h * 0.21), (hw * 0.38, -h * 0.145),
                (-hw * 0.26, -h * 0.17), (-hw * 0.74, -h * 0.30),
                (-hw * 0.98, -h * 0.44)], c["skin"], smooth=14)
        p.ellipse((-hw * 0.60, -h * 0.50), 5.8, 8.0, c["skin"])      # ear
        p.poly([(-hw * 1.00, -h * 0.56), (-hw * 0.90, -h * 0.82),
                (-hw * 0.44, -h * 0.99), (-hw * 0.12, -h * 0.98),
                (-hw * 0.26, -h * 0.56), (-hw * 0.26, -h * 0.17),
                (-hw * 0.74, -h * 0.30), (-hw * 0.98, -h * 0.44)],
               c["skin_shade"], layer="shade", smooth=10)
        p.stroke([(-hw * 0.64, -h * 0.53), (-hw * 0.50, -h * 0.48)], 1.4,
                 c["skin_shade"])
        p.stroke([(hw * 0.70, -h * 0.235), (-hw * 0.06, -h * 0.185)], 1.6,
                 c["skin_shade"], smooth=6)                          # jaw line

        # large anime eyes: tall iris, heavy upper lash, one specular dot
        eye_y = -h * 0.545
        for cx, sc in ((hw * 0.50, 1.0), (-hw * 0.16, 0.86)):
            p.ellipse((cx, eye_y), 6.4 * sc, 5.4 * sc, c["eye_white"],
                      silhouette=False)
            p.ellipse((cx + 0.9 * sc, eye_y + 0.4), 3.8 * sc, 4.6 * sc,
                      c["iris"], silhouette=False)
            p.ellipse((cx + 0.9 * sc, eye_y + 1.5), 2.3 * sc, 2.7 * sc,
                      c["iris_dark"], silhouette=False)
            p.ellipse((cx - 1.4 * sc, eye_y - 1.9), 1.6 * sc, 1.6 * sc,
                      c["eye_white"], silhouette=False)
            p.stroke([(cx - 6.6 * sc, eye_y - 2.8), (cx - 0.5, eye_y - 5.4),
                      (cx + 6.2 * sc, eye_y - 2.2)], 2.7, c["outline"], smooth=8)
            p.stroke([(cx - 5.4 * sc, eye_y + 4.2), (cx + 4.2 * sc, eye_y + 3.6)],
                     1.3, c["skin_shade"])
            p.stroke([(cx - 6.2 * sc, eye_y - 9.0), (cx + 0.4, eye_y - 10.4),
                      (cx + 5.6 * sc, eye_y - 8.0)], 2.1, c["hair"], smooth=6)
        p.stroke([(hw * 0.98, -h * 0.37), (hw * 0.92, -h * 0.305)], 1.5,
                 c["skin_shade"])                                    # nose
        p.stroke([(hw * 0.58, -h * 0.255), (hw * 0.80, -h * 0.265)], 1.5,
                 c["skin_shade"])                                    # mouth
        p.contact((0, -h * 0.94), hw * 0.9, 0.26)
        p.contact((-hw * 0.10, -h * 0.13), hw * 0.62, 0.34)
        return p

    def hair_back(self):
        h = self.m["head"]["height"]
        hw = self.m["head"]["width"] * 0.5
        c = self.c
        style = self.d.flag("hair", "spiky")
        p = self.add(Part("hair/hair_back", margin=8.0))
        if style == "long_tied":
            p.poly([(-hw * 1.04, -h * 0.80), (-hw * 0.40, -h * 1.08),
                    (hw * 0.48, -h * 1.04), (hw * 1.00, -h * 0.76),
                    (hw * 1.02, -h * 0.52), (hw * 0.48, -h * 0.66),
                    (-hw * 0.20, -h * 0.72), (-hw * 0.74, -h * 0.44),
                    (-hw * 0.98, -h * 0.06), (-hw * 1.40, h * 0.46),
                    (-hw * 0.96, h * 0.50), (-hw * 0.74, -h * 0.02),
                    (-hw * 0.94, -h * 0.48)], c["hair"], smooth=10)
            p.poly([(-hw * 0.98, -h * 0.06), (-hw * 1.40, h * 0.46),
                    (-hw * 0.96, h * 0.50), (-hw * 0.74, -h * 0.02)],
                   c["hair_shade"], layer="shade", smooth=8)
            p.stroke([(-hw * 0.98, -h * 0.18), (-hw * 1.20, h * 0.34)], 2.2,
                     c["hair_light"], smooth=8)
        elif style == "flat":
            p.poly([(-hw * 1.08, -h * 0.74), (-hw * 0.44, -h * 1.06),
                    (hw * 0.44, -h * 1.04), (hw * 1.02, -h * 0.74),
                    (hw * 1.04, -h * 0.50), (hw * 0.38, -h * 0.62),
                    (-hw * 0.30, -h * 0.66), (-hw * 0.88, -h * 0.42),
                    (-hw * 1.12, -h * 0.22)], c["hair"], smooth=10)
            p.poly([(-hw * 1.08, -h * 0.74), (-hw * 0.48, -h * 1.06),
                    (-hw * 0.20, -h * 1.02), (-hw * 0.88, -h * 0.42),
                    (-hw * 1.12, -h * 0.22)], c["hair_shade"], layer="shade",
                   smooth=8)
        else:  # spiky: volume over the crown, swept tips behind the skull
            p.poly([(-hw * 0.94, -h * 0.84), (-hw * 0.44, -h * 1.12),
                    (hw * 0.30, -h * 1.10), (hw * 0.92, -h * 0.82),
                    (hw * 1.00, -h * 0.58), (hw * 0.56, -h * 0.70),
                    (hw * 0.22, -h * 0.62), (-hw * 0.18, -h * 0.72),
                    (-hw * 0.60, -h * 0.64), (-hw * 0.82, -h * 0.44),
                    (-hw * 1.18, -h * 0.52), (-hw * 1.02, -h * 0.26),
                    (-hw * 1.26, -h * 0.36), (-hw * 1.10, -h * 0.68)],
                   c["hair"], smooth=5)
            p.poly([(-hw * 0.82, -h * 0.44), (-hw * 1.18, -h * 0.52),
                    (-hw * 1.02, -h * 0.26), (-hw * 1.26, -h * 0.36),
                    (-hw * 1.10, -h * 0.68)], c["hair_shade"], layer="shade",
                   smooth=5)
            p.stroke([(-hw * 0.56, -h * 0.88), (-hw * 0.88, -h * 0.58)], 2.2,
                     c["hair_light"], smooth=6)
        return p

    def hair_front(self):
        h = self.m["head"]["height"]
        hw = self.m["head"]["width"] * 0.5
        c = self.c
        style = self.d.flag("hair", "spiky")
        p = self.add(Part("hair/hair_front", margin=8.0))
        if style == "flat":
            p.poly([(-hw * 1.04, -h * 0.72), (-hw * 0.48, -h * 1.04),
                    (hw * 0.42, -h * 1.02), (hw * 0.98, -h * 0.72),
                    (hw * 0.98, -h * 0.56), (hw * 0.28, -h * 0.64),
                    (-hw * 0.44, -h * 0.60), (-hw * 1.06, -h * 0.62)],
                   c["hair"], smooth=9)
            p.poly([(-hw * 1.04, -h * 0.72), (-hw * 0.48, -h * 1.04),
                    (-hw * 0.20, -h * 1.00), (-hw * 0.44, -h * 0.60),
                    (-hw * 1.06, -h * 0.62)], c["hair_shade"], layer="shade",
                   smooth=7)
            p.stroke([(hw * 0.10, -h * 0.94), (hw * 0.60, -h * 0.70)], 2.2,
                     c["hair_light"], smooth=6)
        else:
            # fringe of separated locks, clearing the eye line so a forehead
            # exists: the previous version covered the eyes entirely
            p.poly([(-hw * 1.00, -h * 0.78), (-hw * 0.52, -h * 1.08),
                    (hw * 0.28, -h * 1.06), (hw * 0.96, -h * 0.80),
                    (hw * 1.00, -h * 0.64), (hw * 0.64, -h * 0.74),
                    (hw * 0.52, -h * 0.60), (hw * 0.16, -h * 0.72),
                    (-hw * 0.08, -h * 0.58), (-hw * 0.38, -h * 0.74),
                    (-hw * 0.76, -h * 0.62), (-hw * 0.92, -h * 0.72)],
                   c["hair"], smooth=4)
            p.poly([(-hw * 1.00, -h * 0.78), (-hw * 0.52, -h * 1.08),
                    (-hw * 0.18, -h * 1.04), (-hw * 0.30, -h * 0.68),
                    (-hw * 0.76, -h * 0.62), (-hw * 0.92, -h * 0.72)],
                   c["hair_shade"], layer="shade", smooth=5)
            p.stroke([(hw * 0.06, -h * 0.98), (hw * 0.58, -h * 0.80)], 2.4,
                     c["hair_light"], smooth=6)
            p.stroke([(-hw * 0.46, -h * 1.00), (-hw * 0.78, -h * 0.74)], 1.9,
                     c["hair_light"], smooth=6)
        return p

    def head_gear(self):
        gear = self.d.flag("head_gear", "none")
        if gear == "none":
            return None
        h = self.m["head"]["height"]
        hw = self.m["head"]["width"] * 0.5
        c = self.c
        p = self.add(Part("gear/head_gear", margin=8.0))
        if gear == "hood":
            p.poly([(-hw * 1.55, -h * 0.24), (-hw * 1.42, -h * 0.84),
                    (-hw * 0.62, -h * 1.24), (hw * 0.50, -h * 1.20),
                    (hw * 1.18, -h * 0.80), (hw * 1.04, -h * 0.54),
                    (hw * 0.64, -h * 0.74), (-hw * 0.20, -h * 0.82),
                    (-hw * 0.88, -h * 0.64), (-hw * 1.08, -h * 0.18)],
                   c["jacket"], smooth=10)
            p.poly([(-hw * 1.55, -h * 0.24), (-hw * 1.42, -h * 0.84),
                    (-hw * 0.78, -h * 1.22), (-hw * 0.40, -h * 1.20),
                    (-hw * 0.88, -h * 0.64), (-hw * 1.08, -h * 0.18)],
                   c["jacket_shade"], layer="shade", smooth=8)
            p.stroke([(hw * 1.0, -h * 0.70), (-hw * 0.3, -h * 0.90)], 2.4,
                     c["jacket_light"], smooth=8)
            p.stroke([(-hw * 1.46, -h * 0.48), (-hw * 1.12, -h * 0.22)], 2.0,
                     c["accent"], smooth=6)
        else:  # headband
            band_y = -h * 0.70
            p.poly([(-hw * 1.04, band_y - 7), (hw * 0.98, band_y - 8),
                    (hw * 1.0, band_y + 4), (-hw * 1.04, band_y + 4)],
                   c["jacket_shade"], smooth=4)
            p.poly([(-hw * 0.95, band_y - 6), (-hw * 1.5, band_y + 5),
                    (-hw * 1.86, band_y + 22), (-hw * 1.4, band_y + 17),
                    (-hw * 1.02, band_y + 3)], c["jacket_shade"], smooth=7)
            p.poly([(-hw * 0.86, band_y - 1), (-hw * 1.32, band_y + 11),
                    (-hw * 1.56, band_y + 26), (-hw * 1.18, band_y + 15),
                    (-hw * 0.9, band_y + 5)], c["jacket"], silhouette=False,
                   smooth=7)
            p.poly([(-12, band_y - 7), (14, band_y - 7.5), (14, band_y + 3.5),
                    (-12, band_y + 3.5)], c["metal"], smooth=3)
            p.stroke([(-5.5, band_y + 1.5), (0, band_y - 4.5), (5.5, band_y + 1.5)],
                     1.9, c["metal_shade"], smooth=5)
            p.stroke([(2, band_y + 2), (6.5, band_y - 3.5)], 1.7, c["metal_shade"])
            p.stroke([(-hw * 1.04, band_y + 3), (hw * 0.98, band_y + 2)], 1.6,
                     c["outline_soft"])
        return p

    def scarf(self, index: int, taper: float):
        c = self.c
        p = self.add(Part(f"outfit/scarf_{index}"))
        length = 24.0
        r0, r1 = 8.0 * taper, 6.4 * taper
        p.poly([(-r0, 0), (r0, 0), (r1 + 1.8, length * 0.55), (r1 + 1.0, length),
                (-r1 - 1.6, length), (-r0 - 1.2, length * 0.55)], c["scarf"],
               smooth=7)
        p.poly([(-r0, 0), (-1.0, 0), (-1.0, length), (-r1 - 1.6, length),
                (-r0 - 1.2, length * 0.55)], c["scarf_shade"], layer="shade",
               smooth=6)
        p.stroke([(-r1, length - 3), (r1, length - 3)], 1.6, c["scarf_shade"])
        p.seam((0, 0), r0 * 0.9)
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
        "near_side_tint": list(NEAR_SIDE_TINT),
        "texture_scale": round(1.0 / ART_SCALE, 6),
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

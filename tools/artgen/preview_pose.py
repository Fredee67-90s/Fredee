#!/usr/bin/env python3
"""Composites rig parts into a static pose straight from rig_metrics.json.

This is a pipeline check, not a game feature: if a pivot is wrong or a bone
length disagrees with its art, it shows up here immediately as a seam or a
floating limb. Run after regenerating art.
"""
import json, math, os, sys

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "assets", "characters", "shinobi_base")
M = json.load(open(os.path.join(SRC, "rig_metrics.json")))
J, B = M["joints"], M["bones"]

CANVAS = (560, 460)
GROUND = 400.0
CX = 250.0


def load(name):
    info = M["parts"][name]
    img = Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")
    return img, tuple(info["pivot"])


def place(canvas, name, anchor, angle_deg=0.0, tint=None):
    """anchor is the part's pivot position in canvas pixels."""
    img, pivot = load(name)
    if tint:
        r, g, b, a = img.split()
        img = Image.merge("RGBA", (
            r.point(lambda v: int(v * tint[0])),
            g.point(lambda v: int(v * tint[1])),
            b.point(lambda v: int(v * tint[2])), a))
    if abs(angle_deg) > 0.01:
        big = Image.new("RGBA", (img.width * 3, img.height * 3), (0, 0, 0, 0))
        big.alpha_composite(img, (img.width, img.height))
        piv = (pivot[0] + img.width, pivot[1] + img.height)
        img = big.rotate(-angle_deg, resample=Image.BICUBIC, center=piv)
        pivot = piv
    canvas.alpha_composite(img, (int(round(anchor[0] - pivot[0])),
                                 int(round(anchor[1] - pivot[1]))))


def polar(origin, angle_deg, length):
    a = math.radians(angle_deg - 90.0)   # 0 deg = bone pointing down
    return (origin[0] + math.cos(a) * 0 + math.sin(math.radians(angle_deg)) * -length,
            origin[1] + math.cos(math.radians(angle_deg)) * length)


def leg(canvas, hip, hip_a, knee_a, tint):
    knee = polar(hip, hip_a, B["thigh"]["length"])
    ankle = polar(knee, hip_a + knee_a, B["shin"]["length"])
    place(canvas, "body/thigh", hip, hip_a, tint)
    place(canvas, "body/shin", knee, hip_a + knee_a, tint)
    place(canvas, "body/foot", ankle, 0.0, tint)


def arm(canvas, sh, sh_a, el_a, tint):
    elbow = polar(sh, sh_a, B["upper_arm"]["length"])
    wrist = polar(elbow, sh_a + el_a, B["forearm"]["length"])
    place(canvas, "body/upper_arm", sh, sh_a, tint)
    place(canvas, "body/forearm", elbow, sh_a + el_a, tint)
    place(canvas, "body/hand", wrist, sh_a + el_a, tint)


def main():
    canvas = Image.new("RGBA", CANVAS, (18, 20, 28, 255))
    far = tuple(M["far_side_tint"])[:3]
    hip_y = GROUND - J["hip"]
    waist_y = GROUND - J["waist"]
    sh_y = GROUND - J["shoulder"]
    head_y = GROUND - J["head_base"]
    sx = M["shoulder_x"]
    hx = M["hip_x"]

    # draw order: far limbs, hair back, body, near limbs, head, front hair, gear
    place(canvas, "hair/hair_back", (CX + 2, head_y))
    leg(canvas, (CX - hx, hip_y), 6.0, -8.0, far)
    arm(canvas, (CX - sx, sh_y), -8.0, -16.0, far)
    place(canvas, "body/hips", (CX, hip_y))
    place(canvas, "body/torso", (CX, waist_y))
    # scarf chains segment-to-segment from the neck, each inheriting the last tip
    tip = (CX - 6, sh_y - 6)
    ang = 10.0
    for i in range(1, 4):
        place(canvas, f"outfit/scarf_{i}", tip, ang)
        tip = polar(tip, ang, 24.0)
        ang += 16.0
    leg(canvas, (CX + hx, hip_y), -5.0, -6.0, None)
    place(canvas, "body/head", (CX + 1, head_y))
    place(canvas, "hair/hair_front", (CX + 1, head_y))
    place(canvas, "gear/headband", (CX + 1, head_y))
    arm(canvas, (CX + sx, sh_y), 7.0, -14.0, None)

    # ground line for feet-contact verification
    for x in range(CANVAS[0]):
        canvas.putpixel((x, int(GROUND)), (226, 112, 58, 255))

    out = os.path.join(ROOT, "build", "rig_preview.png")
    canvas.resize((CANVAS[0] * 2, CANVAS[1] * 2), Image.LANCZOS).save(out)
    print("wrote", out)


if __name__ == "__main__":
    main()

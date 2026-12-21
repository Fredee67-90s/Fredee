#!/usr/bin/env python3
"""
Kagerai - whole-figure renderer.

The character is drawn as ONE continuous silhouette, not as a stack of part
images. Every limb shape is transformed into world space by the pose, unioned
into a single mask, and then a single outline is drawn around that union.

This is the fix for visible joints: when each part carries its own outline you
see a dark ring at every shoulder, elbow, hip and knee, and the body reads as
assembled. With one union there is nothing to seam - an arm flows out of a
shoulder the way it does in a drawing.

Depth is handled with two groups only: far limbs behind, body and near limbs
in front. Each group gets one outline.

The figure faces +x and is mirrored to face the other way, which is how a
side-scroller turns.
"""
from __future__ import annotations

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from PIL import Image, ImageChops, ImageDraw, ImageFilter

SS = 3                 # supersample
OUTLINE = 2.6          # design px

# ----------------------------------------------------------- body landmarks
L = {"ankle": 13.0, "knee": 86.0, "hip": 158.0, "waist": 196.0,
     "shoulder": 258.0, "chin": 270.0, "head_top": 317.0}
B = {"shin": L["knee"] - L["ankle"], "thigh": L["hip"] - L["knee"],
     "torso": L["shoulder"] - L["waist"], "pelvis": L["waist"] - L["hip"],
     "neck": L["chin"] - L["shoulder"], "head": L["head_top"] - L["chin"],
     "upper_arm": 60.0, "forearm": 54.0, "hand": 18.0}
# profile depths (front-to-back), the measurement a side view actually shows
D = {"head": 37.0, "neck": 16.0, "shoulder": 40.0, "chest": 40.0,
     "waist": 33.0, "hip": 38.0, "thigh": 29.0, "knee": 20.0, "calf": 22.0,
     "ankle": 12.5, "arm": 17.0, "elbow": 14.0, "wrist": 10.5,
     "foot_len": 42.0, "foot_h": 12.0}

PALETTE = {
    "outline": (30, 27, 36, 255),
    "skin": (222, 184, 152, 255),
    "skin_shade": (186, 148, 119, 255),
    "far": (150, 124, 104, 255),
    "far_shade": (126, 103, 86, 255),
}


# ------------------------------------------------------------------- maths
def xf(pts, origin, deg):
    """Transform local points (pivot at origin, +y along the bone) to world."""
    a = math.radians(deg)
    ca, sa = math.cos(a), math.sin(a)
    return [(origin[0] + x * ca - y * sa, origin[1] + x * sa + y * ca)
            for x, y in pts]


def tip(origin, deg, length):
    a = math.radians(deg)
    return (origin[0] - math.sin(a) * length, origin[1] + math.cos(a) * length)


def smooth_closed(points, steps=10):
    pts, n, out = list(points), len(points), []
    for i in range(n):
        p0, p1 = pts[(i - 1) % n], pts[i]
        p2, p3 = pts[(i + 1) % n], pts[(i + 2) % n]
        for s in range(steps):
            t = s / steps
            t2, t3 = t * t, t * t * t
            out.append((
                0.5 * (2 * p1[0] + (-p0[0] + p2[0]) * t +
                       (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 +
                       (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3),
                0.5 * (2 * p1[1] + (-p0[1] + p2[1]) * t +
                       (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 +
                       (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)))
    return out


# ------------------------------------------------------------ limb profiles
def prof_thigh():
    ln, t, k = B["thigh"], D["thigh"] * 0.5, D["knee"] * 0.5
    return [(t * 0.95, -4), (t * 0.90, ln * 0.35), (k * 1.06, ln * 0.74),
            (k, ln + 2), (-k, ln + 2), (-t * 1.06, ln * 0.6),
            (-t * 1.12, ln * 0.24), (-t * 0.98, -4)]


def prof_shin():
    ln, k, c, a = B["shin"], D["knee"] * 0.5, D["calf"] * 0.5, D["ankle"] * 0.5
    return [(k * 0.94, -3), (k * 0.78, ln * 0.3), (a * 1.3, ln * 0.72),
            (a * 1.05, ln + 1), (-a * 1.05, ln + 1), (-a * 1.6, ln * 0.68),
            (-c * 1.26, ln * 0.3), (-c * 1.02, ln * 0.06), (-k * 0.96, -3)]


def prof_foot():
    fl, fh, a = D["foot_len"], D["foot_h"], D["ankle"] * 0.5
    return [(-a * 1.4, -6), (a * 1.2, -5), (fl * 0.45, fh * 0.2),
            (fl * 0.88, fh * 0.55), (fl, fh), (-a * 2.5, fh),
            (-a * 3.0, fh * 0.4)]


def prof_upper_arm():
    ln, t, e = B["upper_arm"], D["arm"] * 0.5, D["elbow"] * 0.5
    return [(t * 0.95, -5), (t * 0.92, ln * 0.4), (e, ln + 2), (-e, ln + 2),
            (-t * 1.02, ln * 0.42), (-t * 0.98, -5)]


def prof_forearm():
    ln, e, w = B["forearm"], D["elbow"] * 0.5, D["wrist"] * 0.5
    return [(e * 0.95, -3), (e * 0.86, ln * 0.3), (w * 1.1, ln * 0.74),
            (w, ln + 1), (-w, ln + 1), (-w * 1.25, ln * 0.7),
            (-e * 1.0, ln * 0.26), (-e * 0.95, -3)]


def prof_hand():
    ln, w = B["hand"], D["wrist"] * 0.5
    return [(w * 1.0, -2), (w * 1.4, ln * 0.45), (w * 1.1, ln * 0.9),
            (0, ln), (-w * 1.25, ln * 0.88), (-w * 1.5, ln * 0.42),
            (-w * 1.0, -2)]


def prof_torso():
    ln = B["torso"]
    wa, ch, sh = D["waist"] * 0.5, D["chest"] * 0.5, D["shoulder"] * 0.5
    return [(wa * 1.0, 6), (ch * 1.04, -ln * 0.40), (ch * 0.98, -ln * 0.74),
            (sh * 0.76, -ln - 2), (-sh * 0.84, -ln - 2),
            (-ch * 1.06, -ln * 0.70), (-wa * 1.04, -ln * 0.34), (-wa * 0.98, 6)]


def prof_pelvis():
    ln, wa, hp = B["pelvis"], D["waist"] * 0.5, D["hip"] * 0.5
    return [(wa * 1.0, -ln - 2), (hp * 0.94, -ln * 0.42), (hp * 0.72, 8),
            (-hp * 0.80, 10), (-hp * 1.06, -ln * 0.40), (-wa * 1.04, -ln - 2)]


def prof_neck():
    n, ln = D["neck"] * 0.5, B["neck"]
    return [(n * 0.86, 6), (n * 0.80, -ln - 4), (-n * 1.12, -ln - 4),
            (-n * 1.16, 6)]


def prof_head():
    hh, hd = B["head"], D["head"] * 0.5
    return [(hd * 0.60, -hh * 0.05), (hd * 0.88, -hh * 0.19),
            (hd * 0.96, -hh * 0.32), (hd * 1.10, -hh * 0.43),
            (hd * 0.94, -hh * 0.55), (hd * 0.98, -hh * 0.69),
            (hd * 0.74, -hh * 0.88), (hd * 0.20, -hh * 1.00),
            (-hd * 0.36, -hh * 0.97), (-hd * 0.84, -hh * 0.76),
            (-hd * 1.02, -hh * 0.47), (-hd * 0.86, -hh * 0.21),
            (-hd * 0.46, -hh * 0.05), (0.0, -hh * 0.01)]


# ------------------------------------------------------------------- posing
def build_groups(pose):
    """Returns (far_shapes, near_shapes) as lists of world-space polygons."""
    g = pose
    hip = (0.0, -L["hip"])
    waist = (0.0, -L["waist"])
    shoulder = (0.0, -L["shoulder"])

    def leg(hip_a, knee_a, ankle_a):
        knee = tip(hip, hip_a, B["thigh"])
        ankle = tip(knee, hip_a + knee_a, B["shin"])
        return [xf(prof_thigh(), hip, hip_a),
                xf(prof_shin(), knee, hip_a + knee_a),
                xf(prof_foot(), ankle, hip_a + knee_a + ankle_a)]

    def arm(sh_a, el_a, wr_a, origin):
        elbow = tip(origin, sh_a, B["upper_arm"])
        wrist = tip(elbow, sh_a + el_a, B["forearm"])
        return [xf(prof_upper_arm(), origin, sh_a),
                xf(prof_forearm(), elbow, sh_a + el_a),
                xf(prof_hand(), wrist, sh_a + el_a + wr_a)]

    far = leg(*g["leg_far"]) + arm(*g["arm_far"], (-2.0, -L["shoulder"]))
    near = [xf(prof_pelvis(), hip, g["pelvis"]),
            xf(prof_torso(), waist, g["torso"]),
            xf(prof_neck(), shoulder, g["torso"]),
            xf(prof_head(), (0.0, -L["chin"]), g["head"])]
    near += leg(*g["leg_near"]) + arm(*g["arm_near"], (3.0, -L["shoulder"]))
    return far, near


# ---------------------------------------------------------------- rasterise
def _poly(draw, pts, origin, scale, fill, inflate=0.0):
    sm = smooth_closed(pts, steps=9)
    px = [((x + origin[0]) * scale, (y + origin[1]) * scale) for x, y in sm]
    if inflate > 0.0:
        draw.line(px + [px[0]], fill=fill,
                  width=int(round(inflate * 2 * scale)), joint="curve")
    draw.polygon(px, fill=fill)


def _dilate(mask, px):
    """Approximate dilation by `px` using a thresholded blur (fast)."""
    if px < 0.5:
        return mask
    b = mask.filter(ImageFilter.GaussianBlur(px * 0.62))
    return b.point(lambda v: 255 if v > 58 else 0)


def _erode(mask, px):
    if px < 0.5:
        return mask
    b = mask.filter(ImageFilter.GaussianBlur(px * 0.62))
    return b.point(lambda v: 255 if v > 197 else 0)


def _close(mask, px):
    return _erode(_dilate(mask, px), px)


def render_group(shapes, size, origin, scale, body, shade, close_px=3.0):
    """One group -> one merged silhouette with a single outline.

    Shapes are unioned into a mask, the union is morphologically closed so
    joint junctions round over instead of creasing, and only then is the
    outline drawn. Nothing inside the group is outlined, which is what makes
    the body read as one piece.
    """
    mask = Image.new("L", size, 0)
    md = ImageDraw.Draw(mask)
    for poly in shapes:
        _poly(md, poly, origin, scale, 255)

    # Morphological close via blur-and-threshold: rounds the creases where two
    # limbs meet. Box/rank filters at supersampled resolution need enormous
    # kernels and are far too slow, so thresholded blurs stand in for them.
    mask = _close(mask, close_px * scale)

    # outline from the union, never from the individual parts
    grown = _dilate(mask, OUTLINE * scale)
    img = Image.new("RGBA", size, (0, 0, 0, 0))
    out_layer = Image.new("RGBA", size, PALETTE["outline"])
    out_layer.putalpha(grown)
    img.alpha_composite(out_layer)
    fill = Image.new("RGBA", size, body)
    fill.putalpha(mask)
    img.alpha_composite(fill)

    # form shading derived from the silhouette: key light from front-above,
    # so the shadow is the band the silhouette loses when shifted that way
    d = max(1, int(7.0 * scale))
    shifted = Image.new("L", size, 0)
    shifted.paste(mask, (d, -d))
    band = ImageChops.subtract(mask, shifted)
    band = band.filter(ImageFilter.GaussianBlur(scale * 1.6))
    band = ImageChops.multiply(band, mask)
    sh = Image.new("RGBA", size, shade)
    sh.putalpha(band.point(lambda v: int(v * 0.92)))
    img.alpha_composite(sh)

    # thin rim on the lit edge
    d2 = max(1, int(1.6 * scale))
    shifted2 = Image.new("L", size, 0)
    shifted2.paste(mask, (-d2, d2))
    rim = ImageChops.multiply(ImageChops.subtract(mask, shifted2), mask)
    rim = rim.filter(ImageFilter.GaussianBlur(scale * 0.6))
    rl = Image.new("RGBA", size, (255, 243, 228, 0))
    rl.putalpha(rim.point(lambda v: int(v * 0.26)))
    img.alpha_composite(rl)
    return img, mask


def render_figure(pose, width=360, height=400, scale_out=2.0):
    far, near = build_groups(pose)
    scale = SS * scale_out
    origin = (width * 0.5 / scale_out, height - 24.0)
    size = (int(width * scale_out * SS), int(height * scale_out * SS))

    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    far_img, _ = render_group(far, size, origin, scale,
                              PALETTE["far"], PALETTE["far_shade"])
    canvas.alpha_composite(far_img)
    near_img, near_mask = render_group(near, size, origin, scale,
                                       PALETTE["skin"], PALETTE["skin_shade"])
    canvas.alpha_composite(near_img)

    # single eye, drawn after the silhouette so the face stays smooth
    g = pose
    head_o = (0.0, -L["chin"])
    hh, hd = B["head"], D["head"] * 0.5
    eye = xf([(hd * 0.52, -hh * 0.52)], head_o, g["head"])[0]
    d = ImageDraw.Draw(canvas)
    ex = (eye[0] + origin[0]) * scale
    ey = (eye[1] + origin[1]) * scale
    r = 2.6 * scale
    d.ellipse([ex - r, ey - r * 1.25, ex + r, ey + r * 1.25],
              fill=(44, 38, 46, 255))
    br = xf([(hd * 0.30, -hh * 0.66), (hd * 0.74, -hh * 0.62)], head_o, g["head"])
    d.line([((x + origin[0]) * scale, (y + origin[1]) * scale) for x, y in br],
           fill=(52, 44, 52, 255), width=int(2.0 * scale), joint="curve")

    return canvas.resize((int(width * scale_out), int(height * scale_out)),
                         Image.LANCZOS)


# ------------------------------------------------------------------- poses
STAND = {
    "pelvis": 0.0, "torso": -2.0, "head": 1.0,
    "leg_far": (7.0, -5.0, -2.0), "leg_near": (-6.0, -4.0, 2.0),
    "arm_far": (9.0, -12.0, 0.0), "arm_near": (-7.0, -16.0, 2.0),
}
READY = {
    "pelvis": 1.0, "torso": -7.0, "head": 4.0,
    "leg_far": (16.0, -22.0, 4.0), "leg_near": (-14.0, -16.0, 6.0),
    "arm_far": (26.0, -48.0, 0.0), "arm_near": (-18.0, -62.0, 4.0),
}
RUN = {
    "pelvis": 2.0, "torso": -13.0, "head": 8.0,
    "leg_far": (34.0, -14.0, -6.0), "leg_near": (-30.0, -42.0, 10.0),
    "arm_far": (-34.0, -54.0, 0.0), "arm_near": (38.0, -46.0, 0.0),
}


def main():
    out = Image.new("RGBA", (360 * 2 * 3, 400 * 2), (26, 28, 36, 255))
    d = ImageDraw.Draw(out)
    for i, (name, pose) in enumerate((("stand", STAND), ("ready", READY),
                                      ("run", RUN))):
        out.alpha_composite(render_figure(pose), (360 * 2 * i, 0))
        d.line([(360 * 2 * i + 40, 400 * 2 - 48), (360 * 2 * (i + 1) - 40,
                400 * 2 - 48)], fill=(60, 66, 82, 255), width=2)
    path = os.path.join(ROOT, "build", "base_figure.png")
    out.save(path)
    print("wrote", path)


ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

if __name__ == "__main__":
    main()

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

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

SS = 3                 # supersample
OUTLINE = 2.6          # design px

# ----------------------------------------------------------- body landmarks
# 7.5-head canon for an adult male, measured in head units from the crown:
#   head 1.0 | shoulder 1.30 | chest 2.00 | waist 2.90 | hip 3.75
#   knee 5.50 | ankle 7.25 | ground 7.50
# Stored as heights above ground so the feet sit on y = 0.
HEAD_UNIT = 44.0
HEIGHT = HEAD_UNIT * 7.5                      # 330
def _h(units):
    return round(HEIGHT - HEAD_UNIT * units, 1)

L = {"ankle": _h(7.25), "knee": _h(5.50), "hip": _h(3.75), "waist": _h(2.90),
     "chest": _h(2.00), "shoulder": _h(1.30), "chin": _h(1.00),
     "head_top": HEIGHT}
B = {"shin": L["knee"] - L["ankle"], "thigh": L["hip"] - L["knee"],
     "torso": L["shoulder"] - L["waist"], "pelvis": L["waist"] - L["hip"],
     "neck": L["chin"] - L["shoulder"], "head": L["head_top"] - L["chin"],
     "upper_arm": 66.0, "forearm": 54.0, "hand": 22.0}
# profile depths (front-to-back), the measurement a side view actually shows
# Profile depths, from adult male anatomy scaled to this figure
# (175cm -> 330px, so 1cm ~ 1.886px). A side view shows depth, not breadth.
D = {"head": 38.0, "neck": 17.0, "shoulder": 42.0, "chest": 41.5,
     "waist": 36.0, "hip": 40.0, "thigh": 30.0, "knee": 20.0, "calf": 23.0,
     "ankle": 13.0, "arm": 19.0, "elbow": 15.0, "wrist": 10.5,
     "foot_len": 49.0, "foot_h": 13.0}

PALETTE = {
    "outline": (30, 27, 36, 255),
    "skin": (222, 184, 152, 255),
    "skin_shade": (186, 148, 119, 255),
    "far": (150, 124, 104, 255),
    "far_shade": (126, 103, 86, 255),
    "line": (164, 124, 100, 210),
    "hair": (46, 48, 60, 255),
    "hair_shade": (31, 33, 43, 255),
}


def smooth_open(px, steps=6):
    """Catmull-Rom through an open polyline, for flowing contour lines."""
    pts, n, out = list(px), len(px), []
    for i in range(n - 1):
        p0 = pts[max(i - 1, 0)]
        p1, p2 = pts[i], pts[i + 1]
        p3 = pts[min(i + 2, n - 1)]
        for sx in range(steps):
            t = sx / steps
            t2, t3 = t * t, t * t * t
            out.append((
                0.5 * (2 * p1[0] + (-p0[0] + p2[0]) * t +
                       (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 +
                       (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3),
                0.5 * (2 * p1[1] + (-p0[1] + p2[1]) * t +
                       (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 +
                       (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)))
    out.append(pts[-1])
    return out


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
    # quadriceps mass in front, hamstring behind, both fading into the knee
    return [(t * 0.92, -6), (t * 1.00, ln * 0.30), (t * 0.84, ln * 0.62),
            (k * 1.04, ln * 0.86), (k, ln + 2), (-k, ln + 2),
            (-t * 0.98, ln * 0.64), (-t * 1.14, ln * 0.26), (-t * 1.02, -6)]


def prof_shin():
    ln, k, c, a = B["shin"], D["knee"] * 0.5, D["calf"] * 0.5, D["ankle"] * 0.5
    # straight tibia line down the front, gastrocnemius high at the back
    return [(k * 0.96, -4), (k * 0.80, ln * 0.26), (a * 1.34, ln * 0.70),
            (a * 1.04, ln + 1), (-a * 1.04, ln + 1), (-a * 1.75, ln * 0.70),
            (-c * 1.22, ln * 0.34), (-c * 1.08, ln * 0.10), (-k * 0.98, -4)]


def prof_foot():
    fl, fh, a = D["foot_len"], D["foot_h"], D["ankle"] * 0.5
    # instep rises off the toes, arch lifts the midfoot, heel sits proud
    return [(-a * 1.5, -8), (a * 1.3, -6), (fl * 0.40, fh * 0.05),
            (fl * 0.82, fh * 0.50), (fl * 1.0, fh), (fl * 0.5, fh * 1.06),
            (-a * 1.2, fh * 0.92), (-a * 2.6, fh), (-a * 3.1, fh * 0.35)]


def prof_upper_arm():
    ln, t, e = B["upper_arm"], D["arm"] * 0.5, D["elbow"] * 0.5
    # deltoid cap at the top, biceps swell in front, triceps behind
    return [(t * 0.98, -7), (t * 1.04, ln * 0.14), (t * 0.90, ln * 0.46),
            (e * 1.02, ln + 2), (-e * 1.02, ln + 2), (-t * 0.96, ln * 0.5),
            (-t * 1.06, ln * 0.16), (-t * 1.0, -7)]


def prof_forearm():
    ln, e, w = B["forearm"], D["elbow"] * 0.5, D["wrist"] * 0.5
    return [(e * 0.95, -3), (e * 0.86, ln * 0.3), (w * 1.1, ln * 0.74),
            (w, ln + 1), (-w, ln + 1), (-w * 1.25, ln * 0.7),
            (-e * 1.0, ln * 0.26), (-e * 0.95, -3)]


def prof_hand():
    ln, w = B["hand"], D["wrist"] * 0.5
    # relaxed hand seen edge-on: palm mass, thumb side forward
    return [(w * 1.05, -2), (w * 1.55, ln * 0.34), (w * 1.40, ln * 0.70),
            (w * 0.85, ln * 0.96), (-w * 0.35, ln),
            (-w * 1.30, ln * 0.82), (-w * 1.55, ln * 0.40),
            (-w * 1.05, -2)]


def prof_torso():
    ln = B["torso"]
    wa, ch, sh = D["waist"] * 0.5, D["chest"] * 0.5, D["shoulder"] * 0.5
    # front: abdomen -> ribcage -> pectoral swell -> clavicle
    # back:  trapezius -> scapula -> the lumbar curve that gives a cut waist
    return [(wa * 1.02, 8), (ch * 0.92, -ln * 0.34), (ch * 1.04, -ln * 0.58),
            (ch * 1.06, -ln * 0.74), (ch * 0.84, -ln * 0.92),
            (sh * 0.70, -ln - 3), (-sh * 0.88, -ln - 3),
            (-ch * 1.02, -ln * 0.76), (-ch * 0.98, -ln * 0.46),
            (-wa * 1.10, -ln * 0.14), (-wa * 1.0, 8)]


def prof_pelvis():
    ln, wa, hp = B["pelvis"], D["waist"] * 0.5, D["hip"] * 0.5
    return [(wa * 1.02, -ln - 2), (hp * 0.90, -ln * 0.44), (hp * 0.74, 10),
            (-hp * 0.82, 12), (-hp * 1.14, -ln * 0.36),
            (-wa * 1.08, -ln - 2)]


def prof_hair():
    """Layered anime hair in profile: fringe over the brow, swept crown,
    tapering to the nape. Drawn as its own group so it keeps its own colour
    and outline instead of merging into the skin silhouette."""
    hh, hd = B["head"], D["head"] * 0.5
    return [(hd * 0.90, -hh * 0.58), (hd * 1.06, -hh * 0.72),
            (hd * 0.72, -hh * 0.80), (hd * 0.98, -hh * 0.96),
            (hd * 0.38, -hh * 0.99), (hd * 0.52, -hh * 1.19),
            (hd * 0.00, -hh * 1.05), (-hd * 0.28, -hh * 1.21),
            (-hd * 0.66, -hh * 1.03), (-hd * 1.08, -hh * 0.97),
            (-hd * 0.96, -hh * 0.79), (-hd * 1.32, -hh * 0.67),
            (-hd * 1.10, -hh * 0.47), (-hd * 0.74, -hh * 0.36),
            (-hd * 0.52, -hh * 0.62), (hd * 0.10, -hh * 0.80),
            (hd * 0.58, -hh * 0.72)]


def prof_neck():
    n, ln = D["neck"] * 0.5, B["neck"]
    return [(n * 0.86, 6), (n * 0.80, -ln - 4), (-n * 1.12, -ln - 4),
            (-n * 1.16, 6)]


def prof_head():
    hh, hd = B["head"], D["head"] * 0.5
    # chin -> lips -> nose -> brow -> forehead -> crown -> occiput -> jaw
    return [(hd * 0.62, -hh * 0.07), (hd * 0.74, -hh * 0.15),
            (hd * 0.66, -hh * 0.21), (hd * 0.80, -hh * 0.27),
            (hd * 0.76, -hh * 0.33), (hd * 1.10, -hh * 0.41),
            (hd * 0.80, -hh * 0.48), (hd * 0.90, -hh * 0.57),
            (hd * 0.82, -hh * 0.72), (hd * 0.46, -hh * 0.91),
            (-hd * 0.04, -hh * 1.00), (-hd * 0.56, -hh * 0.92),
            (-hd * 0.94, -hh * 0.70), (-hd * 1.04, -hh * 0.44),
            (-hd * 0.86, -hh * 0.20), (-hd * 0.34, -hh * 0.03),
            (hd * 0.16, -hh * 0.015)]


# --------------------------------------------------------- anatomy details
# Interior contour lines, in the same local space as each bone's profile.
# These are what turn a silhouette into a body: without them a correctly
# shaped figure still reads as a mannequin.
def det_torso():
    ln = B["torso"]
    wa, ch = D["waist"] * 0.5, D["chest"] * 0.5
    return [
        [(ch * 0.97, -ln * 0.62), (ch * 0.70, -ln * 0.52),
         (ch * 0.34, -ln * 0.54)],                      # pectoral underline
        [(ch * 0.84, -ln * 0.44), (ch * 0.62, -ln * 0.30),
         (ch * 0.50, -ln * 0.14)],                      # serratus into oblique
        [(ch * 0.52, -ln * 0.36), (ch * 0.30, -ln * 0.37)],   # abdominal
        [(ch * 0.48, -ln * 0.21), (ch * 0.28, -ln * 0.22)],
        [(-ch * 0.88, -ln * 0.70), (-ch * 0.64, -ln * 0.50)],  # scapula
    ]


def det_pelvis():
    ln, hp = B["pelvis"], D["hip"] * 0.5
    return [[(hp * 0.80, -ln * 0.22), (hp * 0.34, ln * 0.10)],   # hip crease
            [(-hp * 0.92, -ln * 0.06), (-hp * 0.44, ln * 0.26)]]  # glute


def det_upper_arm():
    ln, t = B["upper_arm"], D["arm"] * 0.5
    return [[(t * 0.84, ln * 0.06), (t * 0.26, ln * 0.28)],      # deltoid
            [(-t * 0.46, ln * 0.30), (-t * 0.22, ln * 0.66)]]    # triceps


def det_forearm():
    ln, e, w = B["forearm"], D["elbow"] * 0.5, D["wrist"] * 0.5
    return [[(e * 0.52, ln * 0.14), (w * 0.40, ln * 0.56)]]


def det_hand():
    ln, w = B["hand"], D["wrist"] * 0.5
    return [[(w * 1.30, ln * 0.52), (w * 0.2, ln * 0.60)],
            [(w * 1.15, ln * 0.74), (w * 0.0, ln * 0.80)]]


def det_thigh():
    ln, t = B["thigh"], D["thigh"] * 0.5
    return [[(t * 0.44, ln * 0.30), (t * 0.22, ln * 0.74)],      # rectus
            [(t * 0.72, ln * 0.90), (-t * 0.30, ln * 0.92)]]     # knee


def det_shin():
    ln, k, c, a = B["shin"], D["knee"] * 0.5, D["calf"] * 0.5, D["ankle"] * 0.5
    return [[(-c * 0.86, ln * 0.40), (-a * 1.0, ln * 0.72)]]     # calf


def det_foot():
    fl, fh, a = D["foot_len"], D["foot_h"], D["ankle"] * 0.5
    return [[(fl * 0.78, fh * 0.52), (fl * 0.86, fh * 0.96)],    # toe
            [(a * 1.0, fh * 0.30), (fl * 0.34, fh * 0.52)]]      # instep


def det_head():
    hh, hd = B["head"], D["head"] * 0.5
    return [[(-hd * 0.40, -hh * 0.62), (-hd * 0.16, -hh * 0.54),
             (-hd * 0.34, -hh * 0.42)],                          # ear
            [(hd * 0.52, -hh * 0.12), (hd * 0.08, -hh * 0.10)],  # jaw/chin
            [(hd * 0.86, -hh * 0.56), (hd * 0.50, -hh * 0.58)]]  # brow


# ------------------------------------------------------------------- posing
def build_groups(pose):
    """Returns (far_shapes, near_shapes) as lists of world-space polygons."""
    g = pose
    hip = (0.0, -L["hip"])
    waist = (0.0, -L["waist"])
    shoulder = (0.0, -L["shoulder"])

    det = []

    def leg(hip_a, knee_a, ankle_a, detail):
        knee = tip(hip, hip_a, B["thigh"])
        ankle = tip(knee, hip_a + knee_a, B["shin"])
        if detail:
            for src, o, a in ((det_thigh(), hip, hip_a),
                              (det_shin(), knee, hip_a + knee_a),
                              (det_foot(), ankle, hip_a + knee_a + ankle_a)):
                det.extend(xf(line, o, a) for line in src)
        return [xf(prof_thigh(), hip, hip_a),
                xf(prof_shin(), knee, hip_a + knee_a),
                xf(prof_foot(), ankle, hip_a + knee_a + ankle_a)]

    def arm(sh_a, el_a, wr_a, origin, detail):
        elbow = tip(origin, sh_a, B["upper_arm"])
        wrist = tip(elbow, sh_a + el_a, B["forearm"])
        if detail:
            for src, o, a in ((det_upper_arm(), origin, sh_a),
                              (det_forearm(), elbow, sh_a + el_a),
                              (det_hand(), wrist, sh_a + el_a + wr_a)):
                det.extend(xf(line, o, a) for line in src)
        return [xf(prof_upper_arm(), origin, sh_a),
                xf(prof_forearm(), elbow, sh_a + el_a),
                xf(prof_hand(), wrist, sh_a + el_a + wr_a)]

    far = (leg(*g["leg_far"], False) +
           arm(*g["arm_far"], (-2.0, -L["shoulder"]), False))
    near = [xf(prof_pelvis(), hip, g["pelvis"]),
            xf(prof_torso(), waist, g["torso"]),
            xf(prof_neck(), shoulder, g["torso"]),
            xf(prof_head(), (0.0, -L["chin"]), g["head"])]
    for src, o, a in ((det_pelvis(), hip, g["pelvis"]),
                      (det_torso(), waist, g["torso"]),
                      (det_head(), (0.0, -L["chin"]), g["head"])):
        det.extend(xf(line, o, a) for line in src)
    near += (leg(*g["leg_near"], True) +
             arm(*g["arm_near"], (3.0, -L["shoulder"]), True))
    hair = [xf(prof_hair(), (0.0, -L["chin"]), g["head"])]
    return far, near, hair, det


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


def render_figure(pose, width=360, height=400, scale_out=2.0, ground=None,
                  origin_x=None):
    far, near, hair, details = build_groups(pose)
    scale = SS * scale_out
    root = pose.get("root", (0.0, 0.0))
    ox = width * 0.5 if origin_x is None else origin_x
    oy = (height - 24.0) if ground is None else ground
    origin = (ox + root[0], oy + root[1])
    size = (int(width * scale_out * SS), int(height * scale_out * SS))

    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    far_img, _ = render_group(far, size, origin, scale,
                              PALETTE["far"], PALETTE["far_shade"])
    canvas.alpha_composite(far_img)
    near_img, near_mask = render_group(near, size, origin, scale,
                                       PALETTE["skin"], PALETTE["skin_shade"])
    canvas.alpha_composite(near_img)
    hair_img, _ = render_group(hair, size, origin, scale, PALETTE["hair"],
                               PALETTE["hair_shade"], close_px=1.2)

    # interior anatomy, clipped to the body so no line escapes the silhouette
    det_layer = Image.new("RGBA", size, (0, 0, 0, 0))
    dd = ImageDraw.Draw(det_layer)
    for line in details:
        px = [((x + origin[0]) * scale, (y + origin[1]) * scale) for x, y in line]
        if len(px) > 2:
            px = smooth_open(px)
        dd.line(px, fill=PALETTE["line"], width=max(1, int(1.5 * scale)),
                joint="curve")
    det_layer = det_layer.filter(ImageFilter.GaussianBlur(scale * 0.22))
    inner = _erode(near_mask, 1.4 * scale)
    det_layer.putalpha(ImageChops.multiply(det_layer.getchannel("A"), inner))
    canvas.alpha_composite(det_layer)

    # single eye, drawn after the silhouette so the face stays smooth
    g = pose
    head_o = (0.0, -L["chin"])
    hh, hd = B["head"], D["head"] * 0.5
    eye = xf([(hd * 0.66, -hh * 0.50)], head_o, g["head"])[0]
    d = ImageDraw.Draw(canvas)
    ex = (eye[0] + origin[0]) * scale
    ey = (eye[1] + origin[1]) * scale
    r = 2.2 * scale
    d.ellipse([ex - r, ey - r * 1.25, ex + r, ey + r * 1.25],
              fill=(44, 38, 46, 255))
    br = xf([(hd * 0.40, -hh * 0.60), (hd * 0.84, -hh * 0.555)], head_o, g["head"])
    d.line([((x + origin[0]) * scale, (y + origin[1]) * scale) for x, y in br],
           fill=(52, 44, 52, 255), width=int(2.0 * scale), joint="curve")

    canvas.alpha_composite(hair_img)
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


def proportion_sheet():
    W, H, SCALE = 300, 380, 2.0
    fig = render_figure(STAND, width=W, height=H, scale_out=SCALE)
    sheet = Image.new("RGBA", (int(W * SCALE) + 190, int(H * SCALE)),
                      (250, 250, 252, 255))
    sheet.alpha_composite(fig, (170, 0))
    d = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.load_default(size=15)
        small = ImageFont.load_default(size=12)
    except TypeError:
        font = small = ImageFont.load_default()
    ground = (H - 24.0) * SCALE
    marks = [("Head", L["head_top"]), ("Chin", L["chin"]),
             ("Shoulder", L["shoulder"]), ("Chest", L["chest"]),
             ("Waist", L["waist"]), ("Hip", L["hip"]),
             ("Knee", L["knee"]), ("Ankle", L["ankle"]), ("Ground", 0.0)]
    for name, h in marks:
        y = ground - h * SCALE
        d.line([(150, y), (sheet.width - 20, y)], fill=(203, 208, 219, 255),
               width=1)
        d.text((16, y - 8), name, font=font, fill=(60, 66, 80, 255))
        d.text((110, y - 7), f"{h / HEAD_UNIT:.2f}h", font=small,
               fill=(140, 148, 164, 255))
    d.line([(138, ground - HEIGHT * SCALE), (138, ground)],
           fill=(90, 98, 116, 255), width=2)
    for i in range(8):
        y = ground - min(i * HEAD_UNIT, HEIGHT) * SCALE
        d.line([(132, y), (144, y)], fill=(90, 98, 116, 255), width=2)
    d.text((16, 12), "BASE BODY ANATOMY - 7.5 HEADS", font=font,
           fill=(28, 32, 42, 255))
    d.text((16, 32), f"{HEIGHT:.0f}px tall - head {HEAD_UNIT:.0f}px",
           font=small, fill=(120, 128, 144, 255))
    path = os.path.join(ROOT, "build", "proportion_sheet.png")
    sheet.save(path)
    print("wrote", path)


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
    proportion_sheet()


ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

if __name__ == "__main__":
    main()

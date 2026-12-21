"""
Kagerai - front and back views of the base character.

The side view measures the body front-to-back (depth). Front and back views
measure it across (breadth), and the two are very different numbers on the
same body: a chest is ~22cm deep but ~32cm wide, shoulders ~45cm across.
Mixing them up is what makes a figure look like a slab or a plank, so the
breadths here are listed separately and scaled from the same anatomy.

Heights come from figure.L, so all three views share one skeleton and cannot
drift apart - a change to the canon moves every view at once.
"""
from __future__ import annotations

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from PIL import Image, ImageChops, ImageDraw, ImageFilter

import figure
from figure import B, HEAD_UNIT, HEIGHT, L, PALETTE, render_group, smooth_open

# Breadths for a lean athletic adult male, 175cm scaled to 330px (1cm ~ 1.886)
W = {
    "head": 29.0, "jaw": 24.0, "neck": 23.0,
    "shoulder": 85.0, "chest": 60.0, "waist": 54.0, "hip": 66.0,
    "thigh": 30.0, "knee": 19.0, "calf": 21.0, "ankle": 13.0,
    "arm": 19.0, "elbow": 16.0, "wrist": 10.0, "hand": 12.0,
    "foot": 19.0,
}
SHOULDER_X = W["shoulder"] * 0.5 - W["arm"] * 0.5     # arm socket centre
HIP_X = W["hip"] * 0.25                               # leg centre


def _mirror(pts):
    return [(-x, y) for x, y in pts]


def torso_front():
    top = -L["shoulder"]
    return [(W["shoulder"] * 0.46, top + 6),
            (W["chest"] * 0.52, -L["chest"]),
            (W["waist"] * 0.52, -L["waist"] - 4),
            (W["waist"] * 0.50, -L["waist"] + 8),
            (-W["waist"] * 0.50, -L["waist"] + 8),
            (-W["waist"] * 0.52, -L["waist"] - 4),
            (-W["chest"] * 0.52, -L["chest"]),
            (-W["shoulder"] * 0.46, top + 6),
            (-W["shoulder"] * 0.30, top - 4),
            (W["shoulder"] * 0.30, top - 4)]


def pelvis_front():
    return [(W["waist"] * 0.50, -L["waist"] + 6),
            (W["hip"] * 0.50, -L["hip"] - 24),
            (W["hip"] * 0.44, -L["hip"] + 4),
            (W["thigh"] * 0.30, -L["hip"] + 10),
            (-W["thigh"] * 0.30, -L["hip"] + 10),
            (-W["hip"] * 0.44, -L["hip"] + 4),
            (-W["hip"] * 0.50, -L["hip"] - 24),
            (-W["waist"] * 0.50, -L["waist"] + 6)]


def neck_front():
    return [(W["neck"] * 0.42, -L["shoulder"] - 2),
            (W["neck"] * 0.38, -L["chin"] + 2),
            (-W["neck"] * 0.38, -L["chin"] + 2),
            (-W["neck"] * 0.42, -L["shoulder"] - 2)]


def head_front():
    hw, hh = W["head"] * 0.5, B["head"]
    base = -L["chin"]
    return [(0.0, base - hh * 0.02), (W["jaw"] * 0.36, base - hh * 0.12),
            (W["jaw"] * 0.52, base - hh * 0.30),
            (hw * 1.00, base - hh * 0.52),
            (hw * 0.96, base - hh * 0.76),
            (hw * 0.60, base - hh * 0.96), (0.0, base - hh * 1.01),
            (-hw * 0.60, base - hh * 0.96),
            (-hw * 0.96, base - hh * 0.76),
            (-hw * 1.00, base - hh * 0.52),
            (-W["jaw"] * 0.52, base - hh * 0.30),
            (-W["jaw"] * 0.36, base - hh * 0.12)]


def leg_front(side):
    """side = +1 near camera's right, -1 left. Legs hang near-vertical."""
    cx = HIP_X * side
    top = -L["hip"] - 18
    pts = [(cx + W["thigh"] * 0.5, top),
           (cx + W["knee"] * 0.52, -L["knee"]),
           (cx + W["calf"] * 0.52, -L["knee"] + 26),
           (cx + W["ankle"] * 0.5, -L["ankle"]),
           (cx - W["ankle"] * 0.5, -L["ankle"]),
           (cx - W["calf"] * 0.54, -L["knee"] + 24),
           (cx - W["knee"] * 0.52, -L["knee"]),
           (cx - W["thigh"] * 0.5, top)]
    foot = [(cx + W["foot"] * 0.48, -L["ankle"] - 4),
            (cx + W["foot"] * 0.52, -2.0), (cx + W["foot"] * 0.40, 2.0),
            (cx - W["foot"] * 0.40, 2.0), (cx - W["foot"] * 0.52, -2.0),
            (cx - W["foot"] * 0.48, -L["ankle"] - 4)]
    return [pts, foot]


def arm_front(side, flare=7.0):
    """Arms hang slightly away from the body, as they do at rest."""
    cx = SHOULDER_X * side
    sh = -L["shoulder"] + 4
    el = sh + B["upper_arm"]
    wr = el + B["forearm"]
    dx = math.tan(math.radians(flare)) * side
    ex, wx = cx + dx * B["upper_arm"], cx + dx * (B["upper_arm"] + B["forearm"])
    upper = [(cx + W["arm"] * 0.52, sh - 8), (ex + W["elbow"] * 0.5, el),
             (ex - W["elbow"] * 0.5, el), (cx - W["arm"] * 0.52, sh - 8)]
    fore = [(ex + W["elbow"] * 0.48, el - 2), (wx + W["wrist"] * 0.5, wr),
            (wx - W["wrist"] * 0.5, wr), (ex - W["elbow"] * 0.48, el - 2)]
    hx = wx + dx * B["hand"]
    hand = [(wx + W["wrist"] * 0.5, wr - 2),
            (hx + W["hand"] * 0.5, wr + B["hand"] * 0.55),
            (hx + W["hand"] * 0.34, wr + B["hand"]),
            (hx - W["hand"] * 0.34, wr + B["hand"]),
            (hx - W["hand"] * 0.5, wr + B["hand"] * 0.55),
            (wx - W["wrist"] * 0.5, wr - 2)]
    return [upper, fore, hand]


def hair_front(back=False):
    hw, hh = W["head"] * 0.5, B["head"]
    base = -L["chin"]
    if back:
        return [[(hw * 1.14, base - hh * 0.46), (hw * 1.06, base - hh * 0.80),
                 (hw * 0.70, base - hh * 1.06), (0.0, base - hh * 1.16),
                 (-hw * 0.70, base - hh * 1.06),
                 (-hw * 1.06, base - hh * 0.80),
                 (-hw * 1.14, base - hh * 0.46),
                 (-hw * 0.90, base - hh * 0.34), (0.0, base - hh * 0.40),
                 (hw * 0.90, base - hh * 0.34)]]
    # fringe: separated locks over the brow, swept crown
    return [[(hw * 1.10, base - hh * 0.50), (hw * 1.18, base - hh * 0.72),
             (hw * 0.84, base - hh * 0.80), (hw * 0.96, base - hh * 1.02),
             (hw * 0.44, base - hh * 1.00), (hw * 0.50, base - hh * 1.20),
             (hw * 0.04, base - hh * 1.04), (-hw * 0.30, base - hh * 1.20),
             (-hw * 0.52, base - hh * 0.98), (-hw * 0.96, base - hh * 1.02),
             (-hw * 0.86, base - hh * 0.80), (-hw * 1.18, base - hh * 0.72),
             (-hw * 1.10, base - hh * 0.50), (-hw * 0.80, base - hh * 0.62),
             (-hw * 0.30, base - hh * 0.74), (hw * 0.30, base - hh * 0.72),
             (hw * 0.80, base - hh * 0.62)]]


def details_front(back=False):
    lines = []
    ch, wa = W["chest"] * 0.5, W["waist"] * 0.5
    if back:
        lines += [[(0.0, -L["shoulder"] + 10), (0.0, -L["waist"] + 2)]]   # spine
        lines += [[(ch * 0.74, -L["chest"] - 14), (ch * 0.40, -L["chest"] + 6)],
                  [(-ch * 0.74, -L["chest"] - 14), (-ch * 0.40, -L["chest"] + 6)]]
        lines += [[(wa * 0.70, -L["waist"] - 16), (wa * 0.34, -L["waist"] + 4)],
                  [(-wa * 0.70, -L["waist"] - 16), (-wa * 0.34, -L["waist"] + 4)]]
        return lines
    # pectorals, sternum, abdominal blocks, oblique line
    lines.append([(ch * 0.86, -L["chest"] - 2), (ch * 0.40, -L["chest"] - 10),
                  (0.0, -L["chest"] - 6)])
    lines.append([(-ch * 0.86, -L["chest"] - 2), (-ch * 0.40, -L["chest"] - 10),
                  (0.0, -L["chest"] - 6)])
    lines.append([(0.0, -L["chest"] - 4), (0.0, -L["waist"] - 8)])
    for i, y in enumerate((-30.0, -16.0, -3.0)):
        yy = -L["chest"] + 20 + i * 14 + y * 0.0
        lines.append([(ch * 0.44, yy), (-ch * 0.44, yy)])
    lines.append([(ch * 0.80, -L["chest"] + 16), (wa * 0.60, -L["waist"] + 2)])
    lines.append([(-ch * 0.80, -L["chest"] + 16), (-wa * 0.60, -L["waist"] + 2)])
    return lines


def build_view(back=False):
    body = [torso_front(), pelvis_front(), neck_front(), head_front()]
    for side in (1, -1):
        body += leg_front(side)
        body += arm_front(side)
    return body, hair_front(back), details_front(back)


def render_view(back=False, width=300, height=380, scale_out=2.0):
    body, hair, details = build_view(back)
    scale = figure.SS * scale_out
    origin = (width * 0.5, height - 24.0)
    size = (int(width * scale_out * figure.SS), int(height * scale_out * figure.SS))
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    body_img, mask = render_group(body, size, origin, scale,
                                  PALETTE["skin"], PALETTE["skin_shade"])
    canvas.alpha_composite(body_img)

    det = Image.new("RGBA", size, (0, 0, 0, 0))
    dd = ImageDraw.Draw(det)
    for line in details:
        px = [((x + origin[0]) * scale, (y + origin[1]) * scale) for x, y in line]
        if len(px) > 2:
            px = smooth_open(px)
        dd.line(px, fill=PALETTE["line"], width=max(1, int(1.5 * scale)),
                joint="curve")
    det = det.filter(ImageFilter.GaussianBlur(scale * 0.22))
    inner = figure._erode(mask, 1.4 * scale)
    det.putalpha(ImageChops.multiply(det.getchannel("A"), inner))
    canvas.alpha_composite(det)

    hair_img, _ = render_group(hair, size, origin, scale, PALETTE["hair"],
                               PALETTE["hair_shade"], close_px=1.2)
    canvas.alpha_composite(hair_img)

    if not back:
        d = ImageDraw.Draw(canvas)
        hw, hh = W["head"] * 0.5, B["head"]
        base = -L["chin"]
        for sx in (1, -1):
            ex = (sx * hw * 0.46 + origin[0]) * scale
            ey = (base - hh * 0.52 + origin[1]) * scale
            r = 2.3 * scale
            d.ellipse([ex - r, ey - r * 1.2, ex + r, ey + r * 1.2],
                      fill=(44, 38, 46, 255))
    return canvas.resize((int(width * scale_out), int(height * scale_out)),
                         Image.LANCZOS)

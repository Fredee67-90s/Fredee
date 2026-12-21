#!/usr/bin/env python3
"""Renders every design preset in the same neutral stance for comparison."""
from __future__ import annotations

import json, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw, ImageFont

from designs import ALL
from rig_spec import ART_SCALE

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
S = ART_SCALE                      # figures composite in texture pixels
CELL = (int(330 * S), int(470 * S))
GROUND = 408.0 * S
BG = (22, 24, 33, 255)


class Figure:
    def __init__(self, design_id: str):
        self.dir = os.path.join(ROOT, "assets", "characters", design_id)
        self.m = json.load(open(os.path.join(self.dir, "rig_metrics.json")))
        self.cache = {}

    def has(self, name): return name in self.m["parts"]

    def load(self, name):
        if name not in self.cache:
            info = self.m["parts"][name]
            self.cache[name] = (Image.open(os.path.join(self.dir, name + ".png"))
                                .convert("RGBA"), tuple(info["pivot"]))
        return self.cache[name]

    def place(self, canvas, name, anchor, angle=0.0, tint=None):
        if not self.has(name):
            return
        img, pivot = self.load(name)
        if tint:
            r, g, b, a = img.split()
            img = Image.merge("RGBA", (r.point(lambda v: min(255, int(v * tint[0]))),
                                       g.point(lambda v: min(255, int(v * tint[1]))),
                                       b.point(lambda v: min(255, int(v * tint[2]))), a))
        if abs(angle) > 0.01:
            big = Image.new("RGBA", (img.width * 3, img.height * 3), (0, 0, 0, 0))
            big.alpha_composite(img, (img.width, img.height))
            pivot = (pivot[0] + img.width, pivot[1] + img.height)
            img = big.rotate(-angle, resample=Image.BICUBIC, center=pivot)
        canvas.alpha_composite(img, (int(round(anchor[0] - pivot[0])),
                                     int(round(anchor[1] - pivot[1]))))


def polar(origin, angle_deg, length):
    a = math.radians(angle_deg)
    return (origin[0] - math.sin(a) * length, origin[1] + math.cos(a) * length)


def draw_figure(canvas, fig: Figure, cx: float, ground: float):
    m = fig.m
    J = {k: v * S for k, v in m["joints"].items()}
    B = {k: {"length": v["length"] * S} for k, v in m["bones"].items()}
    far = tuple(m["far_side_tint"])[:3]
    near = tuple(m.get("near_side_tint", [1, 1, 1]))[:3]
    hip_y, waist_y = ground - J["hip"], ground - J["waist"]
    sh_y, head_y = ground - J["shoulder"], ground - J["head_base"]
    sx, hx = m["shoulder_x"] * S, m["hip_x"] * S

    def leg(hip, a_hip, a_knee, tint):
        knee = polar(hip, a_hip, B["thigh"]["length"])
        ankle = polar(knee, a_hip + a_knee, B["shin"]["length"])
        fig.place(canvas, "body/thigh", hip, a_hip, tint)
        fig.place(canvas, "body/shin", knee, a_hip + a_knee, tint)
        fig.place(canvas, "body/foot", ankle, 0.0, tint)

    def arm(sh, a_sh, a_el, tint):
        elbow = polar(sh, a_sh, B["upper_arm"]["length"])
        wrist = polar(elbow, a_sh + a_el, B["forearm"]["length"])
        fig.place(canvas, "body/upper_arm", sh, a_sh, tint)
        fig.place(canvas, "body/forearm", elbow, a_sh + a_el, tint)
        fig.place(canvas, "body/hand", wrist, a_sh + a_el, tint)

    # Neutral side-view fighting stance. In a side view legs do not spread
    # sideways - they stagger front/back - so the near foot steps forward and
    # the far foot sits back, far enough apart that the feet never merge into
    # one blob. Arms hang clear of the hips so the hands never overlap a thigh.
    fig.place(canvas, "hair/hair_back", (cx + 2 * S, head_y))
    arm((cx - sx * 0.75, sh_y), 13.0, -13.0, far)          # far arm, swung back
    fig.place(canvas, "gear/pauldron", (cx - sx * 0.75, sh_y), 13.0, far)
    leg((cx - hx, hip_y), 11.0, -7.0, far)                  # far leg, back
    leg((cx + hx, hip_y), -9.0, -5.0, near)                 # near leg, forward
    fig.place(canvas, "outfit/coat_tail", (cx, hip_y - 6 * S))
    fig.place(canvas, "body/hips", (cx, hip_y))             # pelvis over thighs
    fig.place(canvas, "body/torso", (cx, waist_y))
    tip, ang = (cx - 6 * S, sh_y - 8 * S), 12.0
    for i in range(1, 4):
        fig.place(canvas, f"outfit/scarf_{i}", tip, ang)
        tip = polar(tip, ang, 24.0 * S)
        ang += 15.0
    fig.place(canvas, "body/head", (cx + 1 * S, head_y))
    fig.place(canvas, "hair/hair_front", (cx + 1 * S, head_y))
    fig.place(canvas, "gear/head_gear", (cx + 1 * S, head_y))
    arm((cx + sx * 0.78, sh_y), -11.0, -19.0, near)         # near arm, forward
    fig.place(canvas, "gear/pauldron", (cx + sx * 0.78, sh_y), -11.0, near)


def font(size):
    try:
        return ImageFont.load_default(size=size)
    except TypeError:
        return ImageFont.load_default()


def main():
    n = len(ALL)
    sheet = Image.new("RGBA", (CELL[0] * n, CELL[1]), BG)
    d = ImageDraw.Draw(sheet)
    f_title, f_body = font(int(21 * S)), font(int(14 * S))
    for i, design in enumerate(ALL):
        x0 = i * CELL[0]
        if i % 2 == 1:
            d.rectangle([x0, 0, x0 + CELL[0] - 1, CELL[1]], fill=(27, 30, 40, 255))
        d.line([(x0 + 18 * S, GROUND), (x0 + CELL[0] - 18 * S, GROUND)],
               fill=(60, 66, 82, 255), width=2)
        draw_figure(sheet, Figure(design.id), x0 + CELL[0] / 2, GROUND)
        d.text((x0 + 20 * S, 20 * S), f"{chr(65+i)}.  {design.name}",
               font=f_title, fill=(238, 240, 246, 255))
        words, line, lines = design.blurb.split(), "", []
        for w in words:
            if len(line) + len(w) > 36:
                lines.append(line); line = w
            else:
                line = (line + " " + w).strip()
        lines.append(line)
        for j, ln in enumerate(lines):
            d.text((x0 + 20 * S, 48 * S + j * 17 * S), ln, font=f_body, fill=(150, 158, 176, 255))
        h = Figure(design.id).m["joints"]["head_top"]
        d.text((x0 + 20 * S, CELL[1] - 30 * S), f"{h:.0f}px tall", font=f_body,
               fill=(120, 128, 146, 255))
    out = os.path.join(ROOT, "build", "design_options.png")
    sheet.save(out)
    print("wrote", out)


if __name__ == "__main__":
    main()

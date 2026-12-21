#!/usr/bin/env python3
"""Character model sheet: side, front and back at one shared skeleton."""
from __future__ import annotations

import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from PIL import Image, ImageDraw, ImageFont

import figure, views
from figure import HEAD_UNIT, HEIGHT, L

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
W, H, S = 300, 380, 2.0
GROUND = (H - 24.0) * S


def font(sz):
    try:
        return ImageFont.load_default(size=sz)
    except TypeError:
        return ImageFont.load_default()


def main():
    cells = [("SIDE", figure.render_figure(figure.STAND, width=W, height=H,
                                           scale_out=S)),
             ("FRONT", views.render_view(False, W, H, S)),
             ("BACK", views.render_view(True, W, H, S))]
    pad = 150
    sheet = Image.new("RGBA", (int(W * S) * 3 + pad, int(H * S) + 56),
                      (250, 250, 252, 255))
    d = ImageDraw.Draw(sheet)
    f_lab, f_sm, f_hd = font(16), font(12), font(18)

    marks = [("Head", L["head_top"]), ("Chin", L["chin"]),
             ("Shoulder", L["shoulder"]), ("Chest", L["chest"]),
             ("Waist", L["waist"]), ("Hip", L["hip"]),
             ("Knee", L["knee"]), ("Ankle", L["ankle"]), ("Ground", 0.0)]
    for name, h in marks:
        y = GROUND - h * S + 40
        d.line([(pad - 14, y), (sheet.width - 14, y)],
               fill=(206, 211, 221, 255), width=1)
        d.text((14, y - 8), name, font=f_lab, fill=(62, 68, 82, 255))
        d.text((96, y - 7), f"{h / HEAD_UNIT:.2f}h", font=f_sm,
               fill=(146, 153, 168, 255))

    for i, (label, img) in enumerate(cells):
        x = pad + int(W * S) * i
        sheet.alpha_composite(img, (x, 40))
        d.text((x + 16, sheet.height - 30), label, font=f_lab,
               fill=(52, 58, 72, 255))

    d.text((14, 10), "BASE CHARACTER MODEL  -  7.5 HEADS", font=f_hd,
           fill=(26, 30, 40, 255))
    d.text((430, 15), f"{HEIGHT:.0f}px tall - head {HEAD_UNIT:.0f}px - "
           f"shoulder {views.W['shoulder']:.0f}px ({views.W['shoulder']/HEAD_UNIT:.2f}h) - "
           f"shoulder:waist {views.W['shoulder']/views.W['waist']:.2f}",
           font=f_sm, fill=(130, 138, 154, 255))
    d.text((14, sheet.height - 30), "PLACEHOLDER", font=f_sm,
           fill=(196, 104, 72, 255))

    out = os.path.join(ROOT, "build", "model_sheet.png")
    sheet.save(out)
    print("wrote", out, sheet.size)


if __name__ == "__main__":
    main()

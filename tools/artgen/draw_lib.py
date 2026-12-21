"""Small deterministic 2D drawing kit for Kagerai's character parts.

Shapes are declared in rig-local coordinates (pivot at origin) and rasterised
by a generic pass that gives every part the same treatment:

    1. silhouette is inflated and filled with the outline colour
    2. body shapes are filled in declaration order
    3. cel shadow regions are multiplied in, clipped to the silhouette
    4. detail marks (seams, wraps, features) are drawn on top
    5. the whole part is supersampled down for clean, filter-friendly edges

Keeping it declarative means one part can be re-rasterised at a different
outline weight or palette without rewriting its geometry.
"""
from __future__ import annotations

from PIL import Image, ImageChops, ImageDraw, ImageFilter

from rig_spec import OUTLINE_WIDTH, PALETTE, SUPERSAMPLE


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def lerp2(p0, p1, t):
    return (lerp(p0[0], p1[0], t), lerp(p0[1], p1[1], t))


class Part:
    """Collects shape declarations for one rigged body part."""

    LAYER_SILHOUETTE = "body"
    LAYER_SHADE = "shade"
    LAYER_DETAIL = "detail"

    def __init__(self, name: str, margin: float = 5.0):
        self.name = name
        self.margin = margin
        self.body: list[dict] = []
        self.shade: list[dict] = []
        self.detail: list[dict] = []

    # ------------------------------------------------------------- authoring
    def capsule(self, p0, p1, r0, r1, color, layer="body", silhouette=True):
        self._add({"kind": "capsule", "p0": p0, "p1": p1, "r0": r0, "r1": r1,
                   "color": color, "silhouette": silhouette}, layer)

    def circle(self, c, r, color, layer="body", silhouette=True):
        self.capsule(c, c, r, r, color, layer, silhouette)

    def poly(self, pts, color, layer="body", silhouette=True):
        self._add({"kind": "poly", "pts": list(pts), "color": color,
                   "silhouette": silhouette}, layer)

    def ellipse(self, c, rx, ry, color, layer="body", silhouette=True):
        self._add({"kind": "ellipse", "c": c, "rx": rx, "ry": ry,
                   "color": color, "silhouette": silhouette}, layer)

    def stroke(self, pts, width, color, layer="detail"):
        self._add({"kind": "stroke", "pts": list(pts), "width": width,
                   "color": color, "silhouette": False}, layer)

    def _add(self, shape, layer):
        getattr(self, layer).append(shape)

    # ------------------------------------------------------------ rasterise
    def _bounds(self):
        xs, ys = [], []
        for shape in self.body + self.shade + self.detail:
            if shape["kind"] == "capsule":
                for p, r in ((shape["p0"], shape["r0"]), (shape["p1"], shape["r1"])):
                    xs += [p[0] - r, p[0] + r]
                    ys += [p[1] - r, p[1] + r]
            elif shape["kind"] == "ellipse":
                xs += [shape["c"][0] - shape["rx"], shape["c"][0] + shape["rx"]]
                ys += [shape["c"][1] - shape["ry"], shape["c"][1] + shape["ry"]]
            else:
                w = shape.get("width", 0) * 0.5
                for p in shape["pts"]:
                    xs += [p[0] - w, p[0] + w]
                    ys += [p[1] - w, p[1] + w]
        if not xs:
            raise ValueError(f"part '{self.name}' declares no shapes")
        m = self.margin + OUTLINE_WIDTH
        return min(xs) - m, min(ys) - m, max(xs) + m, max(ys) + m

    def render(self):
        min_x, min_y, max_x, max_y = self._bounds()
        w = int(round(max_x - min_x))
        h = int(round(max_y - min_y))
        pivot = (-min_x, -min_y)
        ss = SUPERSAMPLE

        def to_px(p):
            return ((p[0] + pivot[0]) * ss, (p[1] + pivot[1]) * ss)

        size = (w * ss, h * ss)
        img = Image.new("RGBA", size, (0, 0, 0, 0))
        sil = Image.new("L", size, 0)

        # 1. outline: inflated silhouette
        outline_layer = Image.new("RGBA", size, (0, 0, 0, 0))
        for shape in self.body:
            if shape["silhouette"]:
                _draw(outline_layer, shape, to_px, ss,
                      inflate=OUTLINE_WIDTH, color=PALETTE["outline"])
                _draw(sil, shape, to_px, ss, color=255)
        img.alpha_composite(outline_layer)

        # 2. body fills
        for shape in self.body:
            _draw(img, shape, to_px, ss)

        # 3. cel shadow, clipped to silhouette
        if self.shade:
            shade_mask = Image.new("L", size, 0)
            for shape in self.shade:
                _draw(shade_mask, shape, to_px, ss, color=255)
            shade_mask = ImageChops.multiply(shade_mask, img.getchannel("A"))
            shade_mask = shade_mask.filter(ImageFilter.GaussianBlur(ss * 0.35))
            shade_mask = shade_mask.point(lambda v: 255 if v > 150 else 0)
            for shape in self.shade:
                tint = Image.new("RGBA", size, shape["color"])
                img = Image.composite(tint, img, shade_mask)
                break  # one shade colour per part keeps the read clean

        # 4. detail marks
        for shape in self.detail:
            _draw(img, shape, to_px, ss)

        img = img.resize((w, h), Image.LANCZOS)
        return img, pivot


def _draw(target, shape, to_px, ss, inflate: float = 0.0, color=None):
    d = ImageDraw.Draw(target)
    col = color if color is not None else shape["color"]
    kind = shape["kind"]
    if kind == "capsule":
        p0, p1 = to_px(shape["p0"]), to_px(shape["p1"])
        r0 = (shape["r0"] + inflate) * ss
        r1 = (shape["r1"] + inflate) * ss
        steps = max(8, int(max(abs(p1[0] - p0[0]), abs(p1[1] - p0[1])) / (ss * 0.6)) + 8)
        for i in range(steps + 1):
            t = i / steps
            c = lerp2(p0, p1, t)
            r = lerp(r0, r1, t)
            d.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill=col)
    elif kind == "ellipse":
        c = to_px(shape["c"])
        rx = (shape["rx"] + inflate) * ss
        ry = (shape["ry"] + inflate) * ss
        d.ellipse([c[0] - rx, c[1] - ry, c[0] + rx, c[1] + ry], fill=col)
    elif kind == "poly":
        pts = [to_px(p) for p in shape["pts"]]
        if inflate > 0.0:
            d.line(pts + [pts[0]], fill=col, width=int(round(inflate * 2 * ss)),
                   joint="curve")
        d.polygon(pts, fill=col)
    elif kind == "stroke":
        pts = [to_px(p) for p in shape["pts"]]
        width = int(round((shape["width"] + inflate * 2) * ss))
        d.line(pts, fill=col, width=max(1, width), joint="curve")
        r = width / 2.0
        for p in (pts[0], pts[-1]):
            d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=col)

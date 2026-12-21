"""Deterministic 2D drawing kit for Kagerai's character parts.

Shapes are declared in rig-local coordinates (pivot at origin) and rasterised
by a pass that gives every part the same anime-cel treatment:

    1. organic outlines are spline-smoothed, so silhouettes read as curves
       rather than as chains of straight segments
    2. the silhouette is inflated into an outline - but NOT across declared
       seams, so limb segments flow into each other instead of each wearing
       its own dark ring (this is what made the first pass look segmented)
    3. body fills, then a soft-edged two-tone cel shadow clipped to the part
    4. a form gradient and a rim light along the upper-right edge, which is
       what separates "flat vector shape" from "shaded drawing"
    5. contact shading at joints so neighbouring parts read as one limb
    6. supersampled down at 2x design resolution for crisp edges on HD panels

Declarative shapes mean a part can be re-rasterised at a different outline
weight, palette or resolution without rewriting its geometry.
"""
from __future__ import annotations

from PIL import Image, ImageChops, ImageDraw, ImageFilter

from rig_spec import ART_SCALE, OUTLINE_WIDTH, PALETTE, SUPERSAMPLE


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def lerp2(p0, p1, t):
    return (lerp(p0[0], p1[0], t), lerp(p0[1], p1[1], t))


def catmull_rom(points, closed: bool = True, steps: int = 12):
    """Smooths a point chain into a flowing curve.

    Anime linework is curved; polygon chains are not. Every organic shape
    (skull, hair, cloth, muscle) runs through here so its silhouette has no
    visible straight-line facets.
    """
    pts = list(points)
    n = len(pts)
    if n < 3:
        return pts
    out = []
    rng = range(n) if closed else range(n - 1)
    for i in rng:
        p0 = pts[(i - 1) % n] if closed else pts[max(i - 1, 0)]
        p1 = pts[i % n]
        p2 = pts[(i + 1) % n]
        p3 = pts[(i + 2) % n] if closed else pts[min(i + 2, n - 1)]
        for s in range(steps):
            t = s / steps
            t2, t3 = t * t, t * t * t
            x = 0.5 * ((2 * p1[0]) + (-p0[0] + p2[0]) * t +
                       (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 +
                       (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3)
            y = 0.5 * ((2 * p1[1]) + (-p0[1] + p2[1]) * t +
                       (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 +
                       (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)
            out.append((x, y))
    if not closed:
        out.append(pts[-1])
    return out


class Part:
    """Collects shape declarations for one rigged body part."""

    def __init__(self, name: str, margin: float = 5.0):
        self.name = name
        self.margin = margin
        self.body: list[dict] = []
        self.shade: list[dict] = []
        self.detail: list[dict] = []
        self.seams: list[tuple] = []     # (centre, radius) - outline suppressed
        self.contacts: list[tuple] = []  # (centre, radius, strength) - joint AO
        self.rim: bool = True

    # ------------------------------------------------------------- authoring
    def capsule(self, p0, p1, r0, r1, color, layer="body", silhouette=True,
                rmid=None):
        """Tapered limb. rmid gives a mid-bone bulge, so limbs read as muscle
        rather than as plumbing."""
        self._add({"kind": "capsule", "p0": p0, "p1": p1, "r0": r0, "r1": r1,
                   "rmid": rmid, "color": color, "silhouette": silhouette}, layer)

    def circle(self, c, r, color, layer="body", silhouette=True):
        self.capsule(c, c, r, r, color, layer, silhouette)

    def poly(self, pts, color, layer="body", silhouette=True, smooth=0):
        self._add({"kind": "poly", "pts": list(pts), "color": color,
                   "silhouette": silhouette, "smooth": smooth}, layer)

    def ellipse(self, c, rx, ry, color, layer="body", silhouette=True):
        self._add({"kind": "ellipse", "c": c, "rx": rx, "ry": ry,
                   "color": color, "silhouette": silhouette}, layer)

    def stroke(self, pts, width, color, layer="detail", smooth=0):
        self._add({"kind": "stroke", "pts": list(pts), "width": width,
                   "color": color, "silhouette": False, "smooth": smooth}, layer)

    def seam(self, c, r):
        """Mark a joint: no outline is drawn here, so this part fuses with its
        neighbour instead of being ringed in black."""
        self.seams.append((c, r))

    def contact(self, c, r, strength=0.55):
        """Soft occlusion where a neighbouring part overlaps this one."""
        self.contacts.append((c, r, strength))

    def _add(self, shape, layer):
        getattr(self, layer).append(shape)

    # ------------------------------------------------------------- rasterise
    def _bounds(self):
        xs, ys = [], []
        for shape in self.body + self.shade + self.detail:
            if shape["kind"] == "capsule":
                rr = [shape["r0"], shape["r1"], shape.get("rmid") or 0.0]
                r = max(rr)
                for p in (shape["p0"], shape["p1"]):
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
        w = int(round((max_x - min_x) * ART_SCALE))
        h = int(round((max_y - min_y) * ART_SCALE))
        pivot = (-min_x * ART_SCALE, -min_y * ART_SCALE)
        ss = SUPERSAMPLE
        k = ART_SCALE * ss

        def to_px(p):
            return (p[0] * k + pivot[0] * ss, p[1] * k + pivot[1] * ss)

        size = (w * ss, h * ss)
        img = Image.new("RGBA", size, (0, 0, 0, 0))
        sil = Image.new("L", size, 0)
        for shape in self.body:
            if shape["silhouette"]:
                _draw(sil, shape, to_px, k, color=255)

        # ---- 1. outline, suppressed across seams
        outline = Image.new("RGBA", size, (0, 0, 0, 0))
        for shape in self.body:
            if shape["silhouette"]:
                _draw(outline, shape, to_px, k, inflate=OUTLINE_WIDTH,
                      color=PALETTE["outline"])
        if self.seams:
            cut = Image.new("L", size, 255)
            cd = ImageDraw.Draw(cut)
            for c, r in self.seams:
                cp = to_px(c)
                rr = r * k
                cd.ellipse([cp[0] - rr, cp[1] - rr, cp[0] + rr, cp[1] + rr], fill=0)
            cut = cut.filter(ImageFilter.GaussianBlur(ss * 0.8))
            outline.putalpha(ImageChops.multiply(outline.getchannel("A"), cut))
        img.alpha_composite(outline)

        # ---- 2. body fills
        for shape in self.body:
            _draw(img, shape, to_px, k)
        alpha = img.getchannel("A")

        # ---- 3. cel shadow with a soft edge instead of a hard threshold
        if self.shade:
            mask = Image.new("L", size, 0)
            for shape in self.shade:
                _draw(mask, shape, to_px, k, color=255)
            mask = ImageChops.multiply(mask, alpha)
            mask = mask.filter(ImageFilter.GaussianBlur(ss * 1.1))
            mask = mask.point(lambda v: 0 if v < 96 else min(255, int((v - 96) * 3.6)))
            tint = Image.new("RGBA", size, self.shade[0]["color"])
            img = Image.composite(tint, img, mask)

        # ---- 4. form gradient: subtle light-to-dark down the part
        grad = Image.linear_gradient("L").resize(size)
        img.alpha_composite(_tinted(size, (0, 0, 0), grad, alpha, 0.16))

        # ---- 5. rim light along the upper-right edge
        if self.rim:
            d = max(1, int(round(ss * ART_SCALE * 0.9)))
            shifted = Image.new("L", size, 0)
            shifted.paste(sil, (-d, d))
            rim = ImageChops.subtract(sil, shifted)
            rim = ImageChops.multiply(rim, sil)
            rim = rim.filter(ImageFilter.GaussianBlur(ss * 0.7))
            img.alpha_composite(_tinted(size, (255, 240, 220), rim, alpha, 0.30))

        # ---- 6. contact shading where neighbours overlap
        for c, r, strength in self.contacts:
            ao = Image.new("L", size, 0)
            ad = ImageDraw.Draw(ao)
            cp, rr = to_px(c), r * k
            ad.ellipse([cp[0] - rr, cp[1] - rr, cp[0] + rr, cp[1] + rr], fill=255)
            ao = ao.filter(ImageFilter.GaussianBlur(rr * 0.55))
            img.alpha_composite(_tinted(size, (12, 10, 18), ao, alpha, strength))

        # ---- 7. detail marks sit above shading
        for shape in self.detail:
            _draw(img, shape, to_px, k)

        return img.resize((w, h), Image.LANCZOS), pivot


def _tinted(size, rgb, mask, clip, strength: float):
    """Coloured overlay limited to `mask`, clipped to the part's alpha."""
    m = ImageChops.multiply(mask, clip)
    if strength != 1.0:
        m = m.point(lambda v: int(v * strength))
    layer = Image.new("RGBA", size, rgb + (0,))
    layer.putalpha(m)
    return layer


def _draw(target, shape, to_px, k, inflate: float = 0.0, color=None):
    d = ImageDraw.Draw(target)
    col = color if color is not None else shape["color"]
    kind = shape["kind"]
    if kind == "capsule":
        p0, p1 = to_px(shape["p0"]), to_px(shape["p1"])
        r0 = (shape["r0"] + inflate) * k
        r1 = (shape["r1"] + inflate) * k
        rmid = shape.get("rmid")
        rm = (rmid + inflate) * k if rmid is not None else None
        span = max(abs(p1[0] - p0[0]), abs(p1[1] - p0[1]))
        steps = max(10, int(span / (k * 0.25)) + 10)
        for i in range(steps + 1):
            t = i / steps
            c = lerp2(p0, p1, t)
            if rm is None:
                r = lerp(r0, r1, t)
            else:
                u = 1.0 - t
                r = u * u * r0 + 2 * u * t * rm + t * t * r1
            d.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill=col)
    elif kind == "ellipse":
        c = to_px(shape["c"])
        rx = (shape["rx"] + inflate) * k
        ry = (shape["ry"] + inflate) * k
        d.ellipse([c[0] - rx, c[1] - ry, c[0] + rx, c[1] + ry], fill=col)
    elif kind == "poly":
        pts = shape["pts"]
        if shape.get("smooth"):
            pts = catmull_rom(pts, closed=True, steps=shape["smooth"])
        pts = [to_px(p) for p in pts]
        if inflate > 0.0:
            d.line(pts + [pts[0]], fill=col, width=int(round(inflate * 2 * k)),
                   joint="curve")
        d.polygon(pts, fill=col)
    elif kind == "stroke":
        pts = shape["pts"]
        if shape.get("smooth"):
            pts = catmull_rom(pts, closed=False, steps=shape["smooth"])
        pts = [to_px(p) for p in pts]
        width = int(round((shape["width"] + inflate * 2) * k))
        d.line(pts, fill=col, width=max(1, width), joint="curve")
        r = width / 2.0
        for p in (pts[0], pts[-1]):
            d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=col)

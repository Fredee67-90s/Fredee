"""Generate the parallax layers for the first stage as pixel art.

Everything is drawn procedurally with a fixed, limited palette and ordered
dithering so the result stays in keeping with the characters' pixel style.
Deterministic: same seed -> same art.
"""
import math, os, random
from PIL import Image, ImageDraw
import numpy as np

OUT = "/home/user/Fredee/Stages/KonohaForest"
W = 960
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def dither_gradient(w, h, top, bottom, steps=14):
    """Vertical gradient quantised into bands with ordered dithering."""
    img = np.zeros((h, w, 4), np.uint8)
    top = np.array(top, float)
    bottom = np.array(bottom, float)
    for y in range(h):
        t = y / max(h - 1, 1)
        c = top + (bottom - top) * t
        q = np.floor(c / 255.0 * steps)
        frac = (c / 255.0 * steps) - q
        for x in range(w):
            thr = BAYER[y % 4, x % 4]
            qq = q + (frac > thr)
            img[y, x, :3] = np.clip(qq / steps * 255.0, 0, 255).astype(np.uint8)
            img[y, x, 3] = 255
    return Image.fromarray(img, "RGBA")


def ridge(draw, w, base_y, amp, rough, colour, rng, step=6):
    pts = [(0, base_y)]
    y = base_y
    x = 0
    while x < w + step:
        y += rng.uniform(-amp, amp)
        y = max(base_y - amp * rough, min(base_y + amp * rough, y))
        x += step
        pts.append((x, y))
    pts += [(w + step, 10_000), (0, 10_000)]
    draw.polygon(pts, fill=colour)
    return pts


def sky():
    img = dither_gradient(W, 360, (40, 50, 104), (236, 158, 104), steps=18)
    d = ImageDraw.Draw(img)
    # sun, placed above the treeline so it stays visible in play.
    # Drawn on its own layer: ImageDraw replaces pixels, it does not blend.
    cx, cy, r = 686, 162, 24
    glow = Image.new("RGBA", (W, 360), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    for i in range(6, 0, -1):
        gd.ellipse([cx - r - i * 8, cy - r - i * 8, cx + r + i * 8, cy + r + i * 8],
                   fill=(255, 206, 142, int(22 * i / 6)))
    gd.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(255, 238, 196, 255))
    gd.ellipse([cx - r + 4, cy - r + 3, cx + r - 6, cy + r - 8], fill=(255, 248, 224, 255))
    img.alpha_composite(glow)
    rng = random.Random(7)
    for _ in range(20):
        x = rng.randrange(0, W)
        y = rng.randrange(30, 190)
        lw = rng.randrange(40, 130)
        lh = rng.randrange(5, 12)
        base = rng.choice([(226, 160, 146), (204, 142, 158), (242, 190, 152)])
        a = rng.randrange(150, 205)
        # stacked puffs read as cloud rather than lozenge
        for k, (ox, oy, sw, sh) in enumerate([(0, 0, lw, lh),
                                              (lw // 5, -lh, lw // 2, lh),
                                              (lw // 2, -lh - 2, lw // 3, lh)]):
            c = (min(255, base[0] + k * 10), min(255, base[1] + k * 12), min(255, base[2] + k * 10), a)
            d.ellipse([x + ox, y + oy, x + ox + sw, y + oy + sh + 2], fill=c)
    return img


def mountains():
    """Bottom of this image sits on the stage floor; peaks rise above the trees."""
    img = Image.new("RGBA", (W, 190), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rng = random.Random(11)
    ridge(d, W, 58, 22, 2.0, (108, 114, 158, 255), rng, step=26)
    ridge(d, W, 96, 18, 1.8, (84, 90, 134, 255), rng, step=20)
    # snow / rim light on the far ridge
    px = img.load()
    for x in range(W):
        for y in range(190):
            if px[x, y][3] and (y == 0 or px[x, y - 1][3] == 0):
                for k in range(rng.randint(1, 3)):
                    if y + k < 190:
                        px[x, y + k] = (168, 172, 206, 255)
                break
    return img


def treeline(colour, base, amp, seed, h=170, trunks=False):
    img = Image.new("RGBA", (W, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rng = random.Random(seed)
    d.rectangle([0, base + 10, W, h], fill=colour)
    x = -10
    while x < W + 20:
        kind = rng.random()
        th = rng.randint(int(amp * 0.45), amp)
        tw = rng.randint(12, 34)
        top = base - th
        if kind < 0.45:                                   # conifer
            d.polygon([(x, base + 16), (x + tw // 2, top), (x + tw, base + 16)], fill=colour)
            d.polygon([(x + 2, base + 4), (x + tw // 2, top + th // 3), (x + tw - 2, base + 4)], fill=colour)
        else:                                             # broadleaf
            d.ellipse([x, top, x + tw + 6, top + th], fill=colour)
            d.ellipse([x + 6, top + th // 4, x + tw + 2, top + th], fill=colour)
            if trunks:
                d.rectangle([x + tw // 2, top + th - 4, x + tw // 2 + 3, base + 16], fill=colour)
        x += rng.randint(12, 24)
    return img


def ground():
    h = 150
    img = Image.new("RGBA", (W, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rng = random.Random(23)
    dirt_a, dirt_b = (86, 62, 48, 255), (58, 42, 34, 255)
    grass_a, grass_b = (86, 142, 70, 255), (58, 104, 54, 255)
    d.rectangle([0, 10, W, h], fill=dirt_a)
    for y in range(10, h):
        t = (y - 10) / (h - 10)
        for x in range(W):
            if BAYER[y % 4, x % 4] < t * 0.9:
                img.putpixel((x, y), dirt_b)
    d.rectangle([0, 4, W, 18], fill=grass_a)
    for x in range(W):
        top = 4 - rng.choice([0, 0, 1, 1, 2, 3])
        d.line([(x, top), (x, 14)], fill=grass_a)
        if rng.random() < 0.34:
            d.line([(x, top - 1), (x, top + 3)], fill=grass_b)
    d.rectangle([0, 18, W, 22], fill=(70, 52, 40, 255))
    # exposed roots and rock seams so the dirt is not a flat slab
    for _ in range(26):
        x = rng.randrange(0, W); y = rng.randrange(28, h - 20)
        w2 = rng.randint(16, 54)
        d.arc([x, y, x + w2, y + rng.randint(8, 20)], 200, 340, fill=(104, 78, 58, 255), width=2)
    for _ in range(14):
        x = rng.randrange(0, W); y = rng.randrange(34, h - 24)
        d.ellipse([x, y, x + rng.randint(10, 24), y + rng.randint(6, 13)], fill=(70, 54, 44, 255))
    for _ in range(90):                                    # stones
        x = rng.randrange(0, W); y = rng.randrange(24, h - 6)
        s = rng.randint(1, 3)
        d.ellipse([x, y, x + s * 2, y + s], fill=(104, 80, 62, 255) if rng.random() < .5 else (44, 32, 26, 255))
    return img


def foreground():
    img = Image.new("RGBA", (W, 60), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rng = random.Random(31)
    x = 0
    while x < W:
        clump = rng.randint(4, 9)
        bh = rng.randint(9, 18)
        for i in range(clump):
            bx = x + rng.randint(-5, 12)
            h2 = bh + rng.randint(-3, 5)
            shade = rng.choice([(20, 36, 28, 255), (26, 46, 34, 255), (16, 30, 24, 255)])
            d.line([(bx, 60), (bx + rng.randint(-4, 4), 60 - h2)], fill=shade, width=2)
            d.line([(bx, 60 - h2), (bx + rng.randint(-3, 3), 60 - h2 - 3)], fill=shade, width=1)
        x += rng.randint(26, 58)
    return img


def main():
    os.makedirs(OUT, exist_ok=True)
    layers = {
        "00_sky.png": sky(),
        "01_mountains.png": mountains(),
        "02_forest_far.png": treeline((74, 92, 122, 255), 96, 74, 101, h=110),
        "03_forest_mid.png": treeline((36, 56, 60, 255), 118, 100, 202, h=132, trunks=True),
        "04_ground.png": ground(),
        "05_foreground.png": foreground(),
    }
    for name, img in layers.items():
        img.save(os.path.join(OUT, name))
        print(name, img.size)


if __name__ == "__main__":
    main()

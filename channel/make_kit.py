"""Channel art for the map-story channel, drawn in the same system as the videos:
same palette, same fonts, same paper. Re-run with a different NAME to rebrand.

    python3 make_kit.py "Here Be Numbers" "true stories, drawn on one map"
"""
import os, sys, math
HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(os.path.dirname(HERE), "tsushima")
sys.path.insert(0, SRC)
os.chdir(SRC)                      # lib resolves fonts/ relative to itself
import numpy as np, cv2
from PIL import Image, ImageDraw
import lib
from lib import (BOARD, INK, YEL, BEIGE, font, text_w, draw_text, place, cutout,
                 paint_block, sheet, ransom, make_paper, to_rgba, blend)
import atlas

NAME = sys.argv[1] if len(sys.argv) > 1 else "Here Be Numbers"
TAG = sys.argv[2] if len(sys.argv) > 2 else "true stories, drawn on one map"
OUT = os.path.join(HERE, "art"); os.makedirs(OUT, exist_ok=True)


def canvas(w, h, paper=True):
    lib.W, lib.H = w, h
    cv = np.empty((h, w, 3), np.float32); cv[:] = BOARD
    if paper:
        cv *= make_paper()[..., None]
    return cv


def save(cv, name):
    p = os.path.join(OUT, name)
    cv2.imwrite(p, cv2.cvtColor(np.clip(cv, 0, 255).astype(np.uint8), cv2.COLOR_RGB2BGR))
    print(f"  {name}  {cv.shape[1]}x{cv.shape[0]}")


def ink_layer(w, h, draw_fn, color=INK, blur=0.0):
    im = Image.new("L", (w, h), 0); draw_fn(ImageDraw.Draw(im))
    a = np.asarray(im, np.float32) / 255
    if blur: a = cv2.GaussianBlur(a, (0, 0), blur)
    return to_rgba(np.broadcast_to(np.asarray(color, np.float32), a.shape + (3,)), a)


def compass(d, cx, cy, R, width=None):
    """Eight-point rose: filled main points, outlined minor ones."""
    w = width or max(3, int(R * 0.035))
    d.ellipse([cx - R, cy - R, cx + R, cy + R], outline=255, width=w)
    d.ellipse([cx - R * .78, cy - R * .78, cx + R * .78, cy + R * .78], outline=255, width=max(2, w // 2))
    for k in range(8):
        a = k * math.pi / 4 - math.pi / 2
        rr = R * (1.26 if k % 2 == 0 else 0.74)
        tip = (cx + math.cos(a) * rr, cy + math.sin(a) * rr)
        l = (cx + math.cos(a + 0.36) * R * .20, cy + math.sin(a + 0.36) * R * .20)
        r = (cx + math.cos(a - 0.36) * R * .20, cy + math.sin(a - 0.36) * R * .20)
        if k % 2 == 0:
            d.polygon([tip, l, (cx, cy)], fill=255)
            d.line([tip, r, (cx, cy)], fill=255, width=w)
        else:
            d.line([tip, l, (cx, cy)], fill=255, width=max(2, w - 1))
            d.line([tip, r, (cx, cy)], fill=255, width=max(2, w - 1))


def spaced(cv, text, cx, y, fname, size, sp, color=INK):
    draw_text(cv, text, cx - text_w(text, fname, size, sp) / 2, y, fname, size, color=color, spacing=sp)



def ransom_w(text, size, seed):
    tot = 0
    for i, c in enumerate(text):
        tot += (lib.ransom_char(c, size, i, seed)[0].shape[1] - 40) if c != " " else size * 0.35
    return tot + 4 * (len(text) - 1)


def fit_spaced(text, fname, sp, maxw, start):
    """Largest point size whose letter-spaced width fits maxw."""
    s = start
    while s > 10 and text_w(text, fname, s, sp) > maxw: s -= 2
    return s


def fit_ransom(text, seed, maxw, start):
    s = start
    while s > 10 and ransom_w(text, s, seed) > maxw: s -= 2
    return s


# ---------------------------------------------------------------- profile picture
def pfp(S=1024):
    cv = canvas(S, S)
    blk = paint_block(int(S * 0.70), int(S * 0.70), 11, shape="disc")
    place(cv, blk, S / 2, S / 2)
    place(cv, ink_layer(S, S, lambda d: compass(d, S / 2, S / 2, S * 0.285)), S / 2, S / 2)
    place(cv, ink_layer(S, S, lambda d: d.ellipse(
        [S * .045, S * .045, S * .955, S * .955], outline=255, width=int(S * 0.018))), S / 2, S / 2)
    save(cv, "pfp.png")
    sm = cv2.resize(np.clip(cv, 0, 255).astype(np.uint8), (88, 88), interpolation=cv2.INTER_AREA)
    cv2.imwrite(os.path.join(OUT, "pfp-88px-check.png"), cv2.cvtColor(sm, cv2.COLOR_RGB2BGR))


# ---------------------------------------------------------------- banner
def banner(W=2560, H=1440, safe_w=1546, safe_h=423, name="banner.png", scale=1.0):
    cv = canvas(W, H)
    mips, _ = atlas.load()
    m = mips[2]
    g = cv2.resize(m[int(m.shape[0] * .18):int(m.shape[0] * .62), :], (W, H),
                   interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    g = 1 - (1 - g) * 0.33                                  # map held well back
    cv[:] = cv * g[..., None] + INK[None, None] * (1 - g[..., None]) * 0.0 + \
            (cv * g[..., None]) * 0.0 + cv * (1 - g[..., None]) * 0.0 + \
            (BOARD[None, None] * g[..., None] + INK[None, None] * (1 - g[..., None])) * 0.0
    cvm = BOARD[None, None] * g[..., None] + INK[None, None] * (1 - g[..., None])
    cv[:] = cvm * make_paper()[..., None]
    x0, y0 = (W - safe_w) // 2, (H - safe_h) // 2
    cx = W // 2
    ns = int(150 * scale); ts = int(40 * scale)
    bw = int(text_w(NAME.upper(), "serif", ns, int(18 * scale)) + 150 * scale)
    bh = int(ns * 2.45)
    place(cv, sheet(bw, bh, BEIGE, 4), cx, y0 + safe_h * 0.44)
    spaced(cv, NAME.upper(), cx, y0 + safe_h * 0.44 - ns * 0.86, "serif", ns, int(18 * scale))
    hl_w = text_w(NAME.upper(), "serif", ns, int(18 * scale))
    lib.ink(cv, [np.array([(cx - hl_w / 2, y0 + safe_h * 0.44 + ns * 0.30),
                           (cx + hl_w / 2, y0 + safe_h * 0.44 + ns * 0.26)])],
            1.0, 0, weight=int(34 * scale), key="bn", color=YEL, kind="highlight")
    spaced(cv, TAG.upper(), cx, y0 + safe_h * 0.44 + ns * 0.52, "elite", ts, int(8 * scale))
    save(cv, name)


# ---------------------------------------------------------------- thumbnail
def thumb(W=1280, H=720):
    cv = canvas(W, H, paper=False)
    mips, yel = atlas.load()
    m = mips[1]
    cx, cy = atlas.M(95, 25)
    z = 0.55
    Mx = np.float32([[z, 0, W / 2 - cx * z / 2], [0, z, H / 2 - cy * z / 2]])
    g = cv2.warpAffine(m, Mx, (W, H), flags=cv2.INTER_LINEAR, borderValue=255).astype(np.float32) / 255
    cv[:] = (BOARD[None, None] * g[..., None] + INK[None, None] * (1 - g[..., None])) * make_paper()[..., None]
    head = "THEY SAILED 18,000 MILES"
    hs = fit_spaced(head, "serif", 4, W - 240, 104)
    hw = text_w(head, "serif", hs, 4)
    place(cv, sheet(int(hw + 110), int(hs * 2.0), BEIGE, 9), W / 2, 150)
    spaced(cv, head, W / 2, 150 - hs * 0.70, "serif", hs, 4)
    lib.ink(cv, [np.array([(W / 2 - hw / 2, 150 + hs * 0.34), (W / 2, 150 + hs * 0.30),
                           (W / 2 + hw / 2, 150 + hs * 0.36)])], 1.0, 0,
            weight=int(hs * 0.30), key="th", color=YEL, kind="highlight")
    low = "THREE ARRIVED."
    rs = fit_ransom(low, 4, W - 200, 118)
    ransom(cv, low, W / 2, H - 170, rs, 10 ** 6, 0, seed=4, every=3)
    save(cv, "thumbnail.png")


def bg(W=1920, H=1080):
    """Plain board background: map held well back, compass mark bottom-right."""
    cv = canvas(W, H, paper=False)
    mips, _ = atlas.load()
    m = mips[2]
    g = cv2.resize(m[int(m.shape[0] * .20):int(m.shape[0] * .68), :], (W, H),
                   interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    g = 1 - (1 - g) * 0.22
    cv[:] = (BOARD[None, None] * g[..., None] + INK[None, None] * (1 - g[..., None])) * make_paper()[..., None]
    place(cv, ink_layer(W, H, lambda d: compass(d, W - 170, H - 170, 92)), W / 2, H / 2)
    save(cv, "bg-1920x1080.png")


if __name__ == "__main__":
    print(f'building art for "{NAME}"')
    pfp()
    banner()
    banner(1500, 500, 1500, 360, "banner-x-1500x500.png", scale=0.62)
    thumb()
    bg()

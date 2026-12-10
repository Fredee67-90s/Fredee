"""Sprite-sheet analysis helpers for Project Multiverse.

The two supplied sheets are flat colour-key images (no alpha).  Everything here
works from the key colour and never alters the originals.
"""
from PIL import Image
import numpy as np

KEY = {
    "naruto": (0, 127, 14),
    "sasuke": (0, 64, 128),
}


def load(path, key, tol=14):
    im = Image.open(path).convert("RGB")
    a = np.array(im).astype(np.int32)
    mask = np.abs(a - np.array(key)).sum(axis=2) > tol
    return im, a, mask


def label_components(sub):
    """8-connected components of a boolean sub-image -> list of (x0,x1,y0,y1,area)."""
    H, W = sub.shape
    lab = np.zeros((H, W), np.int32)
    out = []
    cur = 0
    ys, xs = np.nonzero(sub)
    for sy, sx in zip(ys, xs):
        if lab[sy, sx]:
            continue
        cur += 1
        stack = [(sy, sx)]
        lab[sy, sx] = cur
        x0 = x1 = sx
        y0 = y1 = sy
        area = 0
        while stack:
            cy, cx = stack.pop()
            area += 1
            if cx < x0: x0 = cx
            if cx > x1: x1 = cx
            if cy < y0: y0 = cy
            if cy > y1: y1 = cy
            for dy in (-1, 0, 1):
                ny = cy + dy
                if ny < 0 or ny >= H:
                    continue
                for dx in (-1, 0, 1):
                    nx = cx + dx
                    if 0 <= nx < W and sub[ny, nx] and not lab[ny, nx]:
                        lab[ny, nx] = cur
                        stack.append((ny, nx))
        out.append((int(x0), int(x1) + 1, int(y0), int(y1) + 1, int(area)))
    return out


def frames_by_overlap(sub, min_area=8):
    """Group components that overlap horizontally into frames."""
    comps = [c for c in label_components(sub) if c[4] >= min_area]
    comps.sort(key=lambda c: c[0])
    groups = []
    for c in comps:
        hit = None
        for g in groups:
            if not (c[1] <= g[0] or c[0] >= g[1]):
                hit = g
                break
        if hit is None:
            groups.append([c[0], c[1], c[2], c[3]])
        else:
            hit[0] = min(hit[0], c[0]); hit[1] = max(hit[1], c[1])
            hit[2] = min(hit[2], c[2]); hit[3] = max(hit[3], c[3])
            changed = True
            while changed:
                changed = False
                groups.sort(key=lambda g: g[0])
                for i in range(len(groups) - 1):
                    a, b = groups[i], groups[i + 1]
                    if not (a[1] <= b[0] or a[0] >= b[1]):
                        a[0] = min(a[0], b[0]); a[1] = max(a[1], b[1])
                        a[2] = min(a[2], b[2]); a[3] = max(a[3], b[3])
                        groups.pop(i + 1); changed = True
                        break
    groups.sort(key=lambda g: g[0])
    return [tuple(g) for g in groups]


def frames_by_gap(sub, gap=5):
    cols = sub.sum(axis=0)
    out = []
    inb = False; s = 0; g = 0
    for i, v in enumerate(cols):
        if v:
            if not inb: inb = True; s = i
            g = 0
        else:
            if inb:
                g += 1
                if g >= gap:
                    out.append((s, i - g + 1)); inb = False
    if inb:
        out.append((s, len(cols)))
    res = []
    for x0, x1 in out:
        s2 = sub[:, x0:x1]
        ys = np.nonzero(s2.sum(axis=1))[0]
        res.append((x0, x1, int(ys[0]), int(ys[-1]) + 1))
    return res


def row_bands(mask, gap=5):
    rows = mask.sum(axis=1)
    out = []
    inb = False; s = 0; g = 0
    for y, v in enumerate(rows):
        if v:
            if not inb: inb = True; s = y
            g = 0
        else:
            if inb:
                g += 1
                if g >= gap:
                    out.append((s, y - g + 1)); inb = False
    if inb:
        out.append((s, len(rows)))
    return out

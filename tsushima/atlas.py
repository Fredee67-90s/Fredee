"""An engraved paper map of the Old World, from the Atlantic to Japan, for the voyage of the
Russian Second Pacific Squadron, 1904-05.

Plate-carree-style: longitude squeezed by a constant cos(32 deg), which is true scale around
32 N/S - where most of the route runs (the Atlantic crossing, the Cape, Japan). Coastlines are
Natural Earth 1:50m (public domain) and are approximations at this scale.

No national land borders are drawn. The 1904 political map of Africa and Asia is nothing like
the modern one, and Natural Earth only ships modern boundaries, so drawing them would put lines
on the map that did not exist. Places are named instead, with their period names.
"""
import os
HERE = os.path.dirname(os.path.abspath(__file__))
import math, json
import numpy as np, cv2
from PIL import Image, ImageDraw
from lib import INK, BOARD, YEL, font

LON0, LON1, LAT0, LAT1 = -100.0, 162.0, -58.0, 78.0
COS = math.cos(math.radians(32))
K = 36.0                                               # px per degree latitude
MW = int(round((LON1 - LON0) * COS * K)); MH = int(round((LAT1 - LAT0) * K))


def wrap(lon):
    return lon                                         # no 180th-meridian wrap on this window


def M(lon, lat):
    return ((wrap(lon) - LON0) * COS * K, (LAT1 - lat) * K)


# Russian Empire c.1904, approximated from modern polygons. Congress Poland and Finland were
# imperial territory; the western edge of modern Poland was not. Flagged as approximate on screen.
EMPIRE = {"Russia", "Finland", "Estonia", "Latvia", "Lithuania", "Belarus", "Ukraine", "Moldova",
          "Georgia", "Armenia", "Azerbaijan", "Kazakhstan", "Uzbekistan", "Turkmenistan",
          "Kyrgyzstan", "Tajikistan", "Poland"}
NIPPON = {"Japan"}

CITIES = {"libau": (21.01, 56.52), "dogger": (2.77, 54.72), "hull": (-0.33, 53.74),
          "tangier": (-5.81, 35.78), "dakar": (-17.45, 14.69), "capetown": (18.42, -33.93),
          "nosybe": (48.27, -13.33), "singapore": (103.82, 1.29), "camranh": (109.20, 11.90),
          "portarthur": (121.26, 38.81), "tsushima": (130.15, 34.45), "vladivostok": (131.89, 43.12),
          "suez": (32.55, 29.97)}


def _rings(holes=False):
    land = json.load(open(os.path.join(HERE, "geo/ne_50m_land.geojson")))
    out = []
    for ft in land["features"]:
        g = ft["geometry"]; polys = [g["coordinates"]] if g["type"] == "Polygon" else g["coordinates"]
        for poly in polys:
            for ring in (poly[1:] if holes else poly[:1]):
                ring = np.array(ring, np.float64)
                if ring[:, 1].max() < LAT0 - 5 or ring[:, 1].min() > LAT1 + 5: continue
                x = (ring[:, 0] - LON0) * COS * K; y = (LAT1 - ring[:, 1]) * K
                if x.max() < -50 or x.min() > MW + 50: continue
                out.append(np.stack([x, y], 1))
    return out


def _region(names):
    """Rings of the named modern countries, in map px."""
    c = json.load(open(os.path.join(HERE, "geo/ne_50m_admin_0_countries.geojson")))
    out = []
    for ft in c["features"]:
        if ft["properties"]["ADMIN"] not in names: continue
        g = ft["geometry"]; polys = [g["coordinates"]] if g["type"] == "Polygon" else g["coordinates"]
        for poly in polys:
            ring = np.array(poly[0], np.float64)
            if ring[:, 0].min() < -170 and ring[:, 0].max() > 170: continue   # wraps the seam
            x = (ring[:, 0] - LON0) * COS * K; y = (LAT1 - ring[:, 1]) * K
            if x.max() < -50 or x.min() > MW + 50: continue
            out.append(np.stack([x, y], 1))
    return out


def _mask(rings, w, h, land):
    im = Image.new("L", (w, h), 0); d = ImageDraw.Draw(im)
    for r in rings:
        if len(r) >= 3: d.polygon([tuple(p) for p in r], fill=255)
    return (np.asarray(im) > 127) & land


def _paint(col, cache, tag):
    """Yellow paint layer for one region, half resolution, multiplied over the map."""
    cm = cv2.resize(col.astype(np.uint8) * 255, (col.shape[1] // 2, col.shape[0] // 2),
                    interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    r = np.random.default_rng(5)
    st = cv2.blur(r.normal(0, 1, cm.shape).astype(np.float32), (61, 3)); st /= st.std()
    rough = cv2.GaussianBlur(r.normal(0, 1, cm.shape).astype(np.float32), (0, 0), 4)
    am = np.clip(cv2.GaussianBlur(cm, (0, 0), 1.5) * 1.2 + rough * 0.25 - 0.1, 0, 1)
    am *= 1 - 0.35 * (cv2.GaussianBlur(r.normal(0, 1, cm.shape).astype(np.float32), (0, 0), 1.0) > 0.7)
    shade = np.clip(1 + 0.05 * st, 0.85, 1.1)
    np.save(f"{cache}/{tag}_a.npy", am.astype(np.float16))
    np.save(f"{cache}/{tag}_s.npy", shade.astype(np.float16))


def build(cache=None):
    cache = cache or os.path.join(HERE, "atlas_cache")
    os.makedirs(cache, exist_ok=True)
    f0 = f"{cache}/map0.png"
    if os.path.exists(f0):
        return load(cache)
    w, h = MW, MH
    rings = _rings()
    land = Image.new("L", (w, h), 0); d = ImageDraw.Draw(land)
    for r in rings: d.polygon([tuple(p) for p in r], fill=255)
    hl = _rings(True)
    for r in hl: d.polygon([tuple(p) for p in r], fill=0)
    land = np.asarray(land) > 127
    emp = _mask(_region(EMPIRE), w, h, land)
    jap = _mask(_region(NIPPON), w, h, land)
    col = emp | jap                                     # both featured regions cross-hatch
    inkm = np.zeros((h, w), np.float32)
    dist = cv2.distanceTransform((~land).astype(np.uint8), cv2.DIST_L2, 5)
    for d0, wd in [(8, 2.2), (19, 1.8), (32, 1.5), (48, 1.3)]:
        inkm = np.maximum(inkm, np.clip(1 - np.abs(dist - d0) / wd, 0, 1) * 0.85)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    wav = np.abs(((yy + 4 * np.sin(xx / 46)) % 22) - 11) < 1.1
    inkm = np.maximum(inkm, wav * (dist > 64) * 0.42); del wav, dist
    h1 = np.abs(((xx + yy) % 13) - 6.5) < 1.2
    inkm = np.maximum(inkm, col * h1 * 0.7); del h1
    h2 = np.abs(((xx - yy) % 13) - 6.5) < 1.1
    inkm = np.maximum(inkm, col * h2 * 0.45); del h2
    inkm = np.maximum(inkm, (land & ~col) * (np.abs(((xx + yy * 0.3) % 22) - 11) < 1.0) * 0.38)
    del xx, yy
    im = Image.fromarray((inkm * 255).astype(np.uint8)); del inkm
    d = ImageDraw.Draw(im)

    def dash(q, wd, on_len=22, period=40):
        res = np.asarray(q, np.float64); seg = np.hypot(*np.diff(res, axis=0).T)
        L = np.concatenate([[0], np.cumsum(seg)])
        s = np.arange(0, L[-1], 2.0)
        px, py = np.interp(s, L, res[:, 0]), np.interp(s, L, res[:, 1]); on = (s % period) < on_len
        for i in range(1, len(s)):
            if on[i]: d.line([(px[i - 1], py[i - 1]), (px[i], py[i])], fill=255, width=wd)
    for lon in range(-40, int(LON1) + 1, 10): dash([M(lon, LAT0), M(lon, LAT1)], 2)
    for lat in range(-50, int(LAT1) + 1, 10): dash([(0, M(0, lat)[1]), (w, M(0, lat)[1])], 2)
    for r in rings + hl:
        if len(r) < 4: continue
        q = np.vstack([r, r[:1]]); wd = 6 if np.ptp(r[:, 0]) > 60 else 4
        d.line([tuple(p) for p in q], fill=255, width=wd, joint="curve")
    for c in CITIES.values():
        x, y = M(*c); d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=255)
    cx, cy = M(78, -38); R = 150                        # compass rose, open Indian Ocean
    d.ellipse([cx - R, cy - R, cx + R, cy + R], outline=255, width=4)
    d.ellipse([cx - R * .8, cy - R * .8, cx + R * .8, cy + R * .8], outline=255, width=2)
    for k in range(8):
        a = k * math.pi / 4 - math.pi / 2; rr = R * (1.3 if k % 2 == 0 else 0.8)
        tip = (cx + math.cos(a) * rr, cy + math.sin(a) * rr)
        l = (cx + math.cos(a + 0.35) * R * .2, cy + math.sin(a + 0.35) * R * .2)
        r_ = (cx + math.cos(a - 0.35) * R * .2, cy + math.sin(a - 0.35) * R * .2)
        d.polygon([tip, l, (cx, cy)], fill=255); d.line([tip, r_, (cx, cy)], fill=255, width=3)

    def label(text, lon, lat, fname, size, sp):
        f = font(fname, size); x, y = M(lon, lat)
        tw = sum(f.getlength(c) for c in text) + sp * (len(text) - 1); x -= tw / 2
        for c in text:
            d.text((x, y), c, font=f, fill=235); x += f.getlength(c) + sp
    label("ATLANTIC  OCEAN", -42, 2, "italic", 120, 22)
    label("SOUTH\u2002 AMERICA", -62, -12, "serif", 90, 20)
    label("INDIAN  OCEAN", 72, -12, "italic", 110, 20)
    label("NORTH  SEA", 3.2, 57.6, "italic", 30, 6)
    label("BALTIC  SEA", 19.5, 59.6, "italic", 28, 6)
    label("MEDITERRANEAN  SEA", 17, 34.2, "italic", 34, 7)
    label("SEA  OF  JAPAN", 134.5, 40.5, "italic", 30, 6)
    label("RUSSIAN  EMPIRE", 62, 64, "serif", 86, 20)
    label("GREAT  BRITAIN", -3.4, 52.4, "serif", 26, 6)
    label("AFRICA", 20, 4, "serif", 130, 30)
    label("MADAGASCAR", 47.2, -20.8, "serif", 30, 7)
    label("CHINA", 103, 32, "serif", 72, 18)
    label("JAPAN", 138.5, 36.5, "serif", 36, 9)
    label("FRENCH  INDOCHINA", 105.5, 15.5, "serif", 28, 6)
    label("CAPE  OF  GOOD  HOPE", 19.5, -36.6, "serif", 22, 5)
    a = np.asarray(im, np.float32) / 255
    gray = (255 - a * 230).astype(np.uint8)
    cv2.imwrite(f0, gray)
    _paint(jap, cache, "yel_jap")   # only Japan paints; the empire is far too big
                                    # to carry the one accent colour as a filled area
    return load(cache)


def load(cache=None):
    cache = cache or os.path.join(HERE, "atlas_cache")
    g0 = cv2.imread(f"{cache}/map0.png", cv2.IMREAD_GRAYSCALE)
    mips = [g0]
    for _ in range(3):
        mips.append(cv2.resize(mips[-1], (mips[-1].shape[1] // 2, mips[-1].shape[0] // 2),
                               interpolation=cv2.INTER_AREA))
    yel = {}
    for tag in ("yel_jap",):
        yel[tag] = (np.load(f"{cache}/{tag}_a.npy").astype(np.float32),
                    np.load(f"{cache}/{tag}_s.npy").astype(np.float32))
    return mips, yel


if __name__ == "__main__":
    import time; t = time.time()
    mips, yel = build()
    print("map", MW, "x", MH, "=", round(MW * MH / 1e6, 1), "MP in", round(time.time() - t, 1), "s")
    cv2.imwrite(os.path.join(HERE, "out_atlas_preview.png"), mips[3])

"""The Long Way to Tsushima - hook-first cut. Opens on the Dogger Bank incident.

Renders 16:9 or 9:16 from one definition: set MAPSTORY_FMT=vert for 9:16.
A 9:16 frame can only cover about 90 degrees of longitude before it runs off the
map, so the wide shots pan along the route instead of showing it all at once.
"""
import os
HERE = os.path.dirname(os.path.abspath(__file__))
import math
import numpy as np, cv2
import lib
FMT = os.environ.get("MAPSTORY_FMT", "wide")
VERT = FMT == "vert"
lib.W, lib.H = (1080, 1920) if VERT else (1920, 1080)
from lib import *
import figures as fg
import atlas
import scene as base

W, H = lib.W, lib.H
# In 9:16 the map lives in a window, with the title card above it and the big type below.
# A vertical frame cannot carry an east-west story full-bleed: the map runs out of width
# long before it runs out of height, and the spare height reads as dead space.
MAPW, MAPH = (1080, 1230) if VERT else (1920, 1080)
MAPX, MAPY = (0, 290) if VERT else (0, 0)
cue, STARTS, DUR = base.cue, base.STARTS, base.DUR
SFX = []


def sfx(name, at, vol=1.0): SFX.append((name, int(at), vol))


A = atlas
MIPS = YEL_L = None
PAPER = SPECKS = None
P = base.P
TS = 0.86 if VERT else 1.0            # type scale

# ---------------------------------------------------------------- places
LIB = (21.01, 56.52); DOG = (2.77, 54.72); HULL = (-0.33, 53.74)
TAN = (-5.81, 35.78); DAK = (-17.45, 14.69); CGH = (18.42, -33.93)
NOSY = (48.27, -13.33); SING = (103.82, 1.29); CAM = (109.20, 11.90)
PA = (121.26, 38.81); TSU = (130.15, 34.45); VLAD = (131.89, 43.12); SUEZ = (32.55, 29.97)

ROUTE = [LIB, (12.0, 57.6), DOG, (-5.0, 48.5), (-10.0, 43.0), TAN, (-15.0, 28.0), DAK,
         (-9.0, -2.0), (11.0, -17.0), CGH, (33.0, -31.0), NOSY, (62.0, -10.0), (80.0, 2.0),
         SING, CAM, (114.0, 20.0), TSU]
ATL_LEG = [TAN, (-15.0, 28.0), DAK, (-9.0, -2.0), (11.0, -17.0), CGH]
# great circle Libau -> Port Arthur, 3,812 nmi
ARC = [(21.01, 56.52), (34.67, 59.92), (50.58, 61.65), (67.27, 61.39), (82.70, 59.20),
       (95.69, 55.44), (106.12, 50.56), (114.46, 44.93), (121.26, 38.81)]
# great circle Dogger Bank -> Tsushima, 4,807 nmi: how far away Japan actually was
DOGGER_ARC = [(2.77, 54.72), (13.54, 60.28), (28.14, 64.64), (46.86, 67.10), (67.50, 67.04),
              (86.07, 64.48), (100.48, 60.06), (111.11, 54.46), (119.04, 48.16),
              (125.18, 41.44), (130.15, 34.45)]


def C(lon, lat, z):
    x, y = A.M(lon, lat); return (x, y, z)


def check_cam(name, lon, lat, z):
    dlon = MAPW / (2 * z * A.COS * A.K); dlat = MAPH / (2 * z * A.K)
    bad = []
    if lon - dlon < A.LON0: bad.append(f"west {lon-dlon:.1f}<{A.LON0}")
    if lon + dlon > A.LON1: bad.append(f"east {lon+dlon:.1f}>{A.LON1}")
    if lat - dlat < A.LAT0: bad.append(f"south {lat-dlat:.1f}<{A.LAT0}")
    if lat + dlat > A.LAT1: bad.append(f"north {lat+dlat:.1f}>{A.LAT1}")
    if bad: raise SystemExit(f"[{FMT}] camera {name} ({lon},{lat},z={z}) off map: " + "; ".join(bad))
    return C(lon, lat, z)


if not VERT:
    NSEA  = check_cam("NSEA",  2.0, 55.0, 1.30)
    NSEA2 = check_cam("NSEA2", 1.4, 54.6, 1.38)
    FAR0  = check_cam("FAR0", 53, 25, 0.30)
    FAR1  = check_cam("FAR1", 56, 26, 0.315)
    BRIT  = check_cam("BRIT", -5, 53.5, 0.88)
    BALT  = check_cam("BALT", 18, 53, 0.62)
    PULL  = check_cam("PULL", 71, 42, 0.45)
    ATL0  = check_cam("ATL0", -20, 4, 0.41)
    ATL1  = check_cam("ATL1", -14, -2, 0.455)
    NOSYC = check_cam("NOSYC", 56, -10, 0.85)
    MADA  = check_cam("MADA", 84.5, 12.7, 0.42)
    TSUC  = check_cam("TSUC", 130.1, 34.6, 1.35)
    TSUC2 = check_cam("TSUC2", 130.4, 34.8, 1.44)
    WIDE  = check_cam("WIDE", 53, 10, 0.30)
    VLADC = check_cam("VLADC", 124, 43, 0.85)
    VLADC2 = check_cam("VLADC2", 124.4, 43.2, 0.92)
else:
    NSEA  = check_cam("NSEA",  2.0, 55.0, 1.45)
    NSEA2 = check_cam("NSEA2", 1.4, 54.6, 1.55)
    FAR0  = check_cam("FAR0", 20, 60, 1.10)     # follows the arc itself, not the empty interior
    FAR1  = check_cam("FAR1", 122, 44, 1.00)
    BRIT  = check_cam("BRIT", -4, 53.0, 1.25)
    BALT  = check_cam("BALT", 22, 54, 1.00)
    PULL  = check_cam("PULL", 71, 24, 0.32)
    ATL0  = check_cam("ATL0", -5, 3, 0.427)
    ATL1  = check_cam("ATL1", 0, -1, 0.45)
    NOSYC = check_cam("NOSYC", 50, -14, 1.10)
    MADA  = check_cam("MADA", 85, 12, 0.426)
    TSUC  = check_cam("TSUC", 130.4, 35.0, 1.60)
    TSUC2 = check_cam("TSUC2", 130.6, 34.8, 1.70)
    WIDE  = check_cam("WIDE", 10, 20, 0.45)     # travels west to east as the route draws
    VLADC = check_cam("VLADC", 128, 42, 1.15)
    VLADC2 = check_cam("VLADC2", 128.4, 42.2, 1.23)

if VERT:
    WIDE2 = check_cam("WIDE2", 95, 10, 0.45)
    FAR_MID = check_cam("FAR_MID", 70, 62, 1.10)

KEYS = [(0, NSEA), (STARTS[1] - 20, NSEA2), (STARTS[1], NSEA2), (STARTS[2], NSEA2),
        (STARTS[3] - 14, NSEA2)]
if VERT:
    KEYS += [(STARTS[3] + 10, FAR0), (cue(3, "thousand", 0), FAR_MID),
             (cue(3, "away", 8), FAR1), (STARTS[4], FAR1), (STARTS[4] + 22, BRIT)]
else:
    KEYS += [(STARTS[3] + 16, FAR0), (STARTS[4] - 6, FAR1), (STARTS[4], FAR1),
             (STARTS[4] + 22, BRIT)]
KEYS += [(STARTS[5], BRIT), (STARTS[5] + 24, BALT), (cue(5, "bound", -6), BALT),
         (cue(5, "arthur", 6), PULL), (STARTS[6], PULL), (STARTS[6] + 26, ATL0),
         (cue(6, "coal", 0), ATL0), (cue(6, "africa", 10), ATL1),
         (STARTS[7], ATL1), (STARTS[7] + 24, NOSYC),
         (cue(7, "when", -8), NOSYC), (cue(7, "fell", -8), MADA),
         (STARTS[8], MADA), (STARTS[8] + 24, TSUC), (STARTS[9] - 10, TSUC2)]
if VERT:
    KEYS += [(STARTS[9] + 20, WIDE), (cue(9, "miles", 0), WIDE), (cue(9, "ships", 0), WIDE2),
             (STARTS[10], WIDE2), (STARTS[10] + 24, VLADC), (DUR, VLADC2)]
else:
    KEYS += [(STARTS[9] + 22, WIDE), (STARTS[10], WIDE), (STARTS[10] + 24, VLADC), (DUR, VLADC2)]


def cam(f):
    for (f0, a), (f1, b) in zip(KEYS, KEYS[1:]):
        if f0 <= f <= f1:
            t = ease((f - f0) / max(1, f1 - f0))
            z = math.exp(math.log(a[2]) + (math.log(b[2]) - math.log(a[2])) * t)
            return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, z)
    return KEYS[-1][1]


def S(lon, lat, c, dx=0, dy=0):
    x, y = A.M(lon, lat)
    return ((x - c[0]) * c[2] + MAPW / 2 + MAPX + dx,
            (y - c[1]) * c[2] + MAPH / 2 + MAPY + dy)


PAINT = []


def draw_map(cv, c, f):
    cx, cy, z = c
    W, H = MAPW, MAPH
    L = int(min(3, max(0, math.floor(math.log2(1 / z) + 0.15))))
    sL = 0.5 ** L; Az = z / sL
    Mx = np.float32([[Az, 0, W / 2 - cx * z], [0, Az, H / 2 - cy * z]])
    g = cv2.warpAffine(MIPS[L], Mx, (W, H), flags=cv2.INTER_LINEAR, borderValue=255).astype(np.float32) / 255
    cv[:] = BOARD[None, None] * g[..., None] + INK[None, None] * (1 - g[..., None])
    for tag, t0, lat_lo, lat_hi, span in PAINT:
        if f < t0: continue
        YA, YS = YEL_L[tag]
        My = np.float32([[z * 2, 0, W / 2 - cx * z], [0, z * 2, H / 2 - cy * z]])
        a = cv2.warpAffine(YA, My, (W, H), flags=cv2.INTER_LINEAR, borderValue=0)
        if a.max() <= 0: continue
        sh = cv2.warpAffine(YS, My, (W, H), flags=cv2.INTER_LINEAR, borderValue=1)
        p = min(1, (f - t0) / span)
        if p < 1:
            y_lo = A.M(0, lat_lo)[1]; y_hi = A.M(0, lat_hi)[1]; thr = y_lo + (y_hi - y_lo) * p
            ys = (np.arange(H, dtype=np.float32) - H / 2) / z + cy
            a = a * np.clip((ys[:, None] - thr) / 40 + 0.5, 0, 1)
        a = (a * 0.9)[..., None]
        cv[:] = cv * (1 - a) + cv * (YEL[None, None] / 255 * sh[..., None]) * a


def draw_board(cv, c, f):
    """Map window pasted onto the board, with a cut edge top and bottom in 9:16."""
    if not VERT:
        draw_map(cv, c, f); return
    win = np.empty((MAPH, MAPW, 3), np.float32)
    draw_map(win, c, f)
    cv[:] = BOARD
    cv[MAPY:MAPY + MAPH, MAPX:MAPX + MAPW] = win
    for y in (MAPY - 1, MAPY + MAPH):
        cv[max(0, y - 3):y + 3, :] = INK * 0.55 + BOARD * 0.45


def E(kind, at, **k):
    k.update(kind=kind, at=int(at)); return k


def anchor_xy(el, c):
    if "ll" in el: return S(*el["ll"], c, el.get("dx", 0), el.get("dy", 0))
    return el["x"], el["y"]


def bez_point(pts, t):
    sp = spline(pts, 30); L = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(sp, axis=0).T))])
    s = t * L[-1]; i = int(np.clip(np.searchsorted(L, s), 1, len(sp) - 1))
    k = (s - L[i - 1]) / max(1e-6, L[i] - L[i - 1]); p = sp[i - 1] + (sp[i] - sp[i - 1]) * k
    d = sp[i] - sp[i - 1]; return p, math.degrees(math.atan2(-d[1], d[0]))


def draw_el(el, cv, f, c):
    at = el["at"]
    if f < at or f >= el.get("until", 10 ** 9): return
    t = f - at; key = el["id"]
    bx, by, br = boil(key, f, el.get("boil", 1.3))
    k = el["kind"]
    if k in ("piece", "sheet", "fig", "clip"):
        x, y = anchor_xy(el, c)
        if x < -600 or x > W + 600 or y < -600 or y > H + 600: return
        if k == "piece": img = P[el["name"]]["img"]
        elif k == "sheet": img = base.plain_sheet(el["w"], el["h"], el.get("seed", 3), el.get("color", "beige"))
        elif k == "clip": img = base.clipping(el["head"], el["dek"], el["body"], el.get("w", 400), el.get("seed", 4))
        else: img = base.fig_tag(el["text"], el.get("size", 24))
        sc = (slap(t) if el.get("slap", True) else 1.0) * el.get("scale", 1.0)
        place(cv, img, x + bx, y + by, el.get("ang", 0) + br, sc)
    elif k == "mover":
        pts = [S(lo, la, c) for lo, la in el["path"]]
        p = ease((f - at) / (el["end"] - at)); pos, ang = bez_point(pts, min(1, p))
        place(cv, P[el["name"]]["img"], pos[0] + bx, pos[1] + by,
              el.get("ang", 0) + math.sin(t / 3) * 4, slap(t))
    elif k == "title":
        x, y = anchor_xy(el, c); n = int(t * el.get("cps", 1.0)) + 1
        draw_text(cv, el["text"], x, y, el.get("font", "serif"), el["size"], n=n,
                  spacing=el.get("sp", 0), anchor=el.get("anchor", "lt"))
    elif k == "note":
        x, y = anchor_xy(el, c); lines = el["text"].split("\n"); n = int(t * 1.3) + 1
        for i, l in enumerate(lines):
            draw_text(cv, l, x + bx * .5, y + i * el["size"] * 1.05 + by * .5, "marker",
                      el["size"], n=n, ang=el.get("ang", 0))
            n -= len(l)
            if n <= 0: break
    elif k == "ink":
        dur = el.get("dur", 12); frac = min(1.0, (t + 1) / dur)
        if "path" in el:
            pts = [S(lo, la, c) for lo, la in el["path"]]
            st = [spline(pts, 30)]
            if el.get("arrow"): st = arrow_strokes(st[0], el.get("head", 26))
        elif "circle" in el:
            x, y = S(*el["circle"], c, el.get("dx", 0), el.get("dy", 0)); rx, ry = el["r"]
            st = [ellipse_pts(x, y, rx, ry, seed=el.get("seed", 1))]
        elif "cross" in el:
            x, y = S(*el["cross"], c, el.get("dx", 0), el.get("dy", 0)); r = el.get("r", 22)
            st = [np.array([(x - r, y - r), (x + r, y + r)]), np.array([(x + r, y - r), (x - r, y + r)])]
        elif "burst" in el:
            x, y = anchor_xy(el, c); st = []
            rr = np.random.default_rng(el.get("seed", 1))
            for a_ in el.get("angles", (-160, -120, -80, -40, 0, 40)):
                a = math.radians(a_ + rr.uniform(-8, 8)); L0 = el.get("r0", 26); L1 = el.get("r1", 64)
                st.append(np.array([(x + math.cos(a) * L0, y + math.sin(a) * L0),
                                    (x + math.cos(a) * L1, y + math.sin(a) * L1)]))
        else:
            st = [spline(el["pts"], 20)]
        ink(cv, st, frac, f, weight=el.get("w", 5), key=key, color=el.get("color", INK),
            kind=el.get("style", "marker"), dashed=el.get("dashed", False))
    elif k == "ransom":
        x, y = anchor_xy(el, c)
        ransom(cv, el["text"], x, y, el["size"], f, at, seed=el.get("seed", 3), every=el.get("every", 3))


# ---------------------------------------------------------------- layout
CARD_W = 960 if VERT else 560
CARD_X = W / 2 if VERT else 330
TXT_X = 70 if VERT else 78
LINE = int(78 * TS)


def card(b, lines, until, h=None, note=None, fig=None):
    s = STARTS[b]
    h = h or (int(90 * TS) + len(lines) * LINE + (int(100 * TS) if note else 0))
    els = [E("sheet", s, x=CARD_X, y=40 + h / 2, w=CARD_W, h=h, seed=80 + b, ang=-1.2, until=until),
           E("fig", s + 2, x=(CARD_X - CARD_W / 2 + 60), y=72, text=fig or f"FIG. {b+1:02d}", until=until)]
    for i, (text, at) in enumerate(lines):
        els.append(E("title", at, x=TXT_X, y=int(100 * TS) + i * LINE, text=text,
                     size=int(68 * TS), until=until))
    if note:
        els.append(E("note", note[1], x=TXT_X + 12, y=int(100 * TS) + len(lines) * LINE + 4,
                     text=note[0], size=int(74 * TS), ang=-3, until=until))
    return els


def L(wide, vert):
    """Pick a screen-space value per format."""
    return vert if VERT else wide


def build():
    global MIPS, YEL_L
    PAINT.clear()
    base.build_pieces()
    for name, pic, sc, kw in [
            ("ship", fg.battleship(), 0.30, {}), ("ship_s", fg.battleship(False), 0.26, {}),
            ("ship_xs", fg.battleship(False), 0.13, {}),
            ("trawler", fg.trawler(), 0.60, {}), ("trawler_s", fg.trawler(), 0.42, {}),
            ("coal", fg.coal_sack(), 0.42, {}), ("togo", fg.officer(), 0.40, {}),
            ("sailor_sad", fg.officer("sad"), 0.44, {}), ("anchor", fg.anchor(), 0.40, {}),
            ("crown", fg.crown(), 0.44, {}), ("flag_dn", fg.flag(True), 0.38, {})]:
        P[name] = base.piece_from(pic, sc, **kw)
    MIPS, YEL_L = atlas.build()
    els = []

    # ---- 1  COLD OPEN: a Russian fleet opens fire on fishing boats
    e1 = STARTS[1]
    els += card(0, [("The North Sea,", 4), ("21 October 1904.", cue(0, "fire", -10))], e1)
    els += [
        E("piece", cue(0, "fleet", -4), name="ship", ll=DOG, dx=L(-300, -230), dy=L(-200, -330), ang=-2, until=STARTS[3]),
        E("piece", cue(0, "russian", 4), name="ship_s", ll=DOG, dx=L(-110, -40), dy=L(-290, -430), ang=4, until=STARTS[3]),
        E("piece", cue(0, "fishing", -2), name="trawler", ll=DOG, dx=L(170, 150), dy=L(60, 210), ang=-3, until=STARTS[3]),
        E("piece", cue(0, "boats", 2), name="trawler_s", ll=DOG, dx=L(420, 250), dy=L(190, 400), ang=5, until=STARTS[3]),
        E("ink", cue(0, "fire", -2), ll=DOG, dx=L(-300, -230), dy=L(-200, -330), burst=1,
          r0=80, r1=170, w=7, dur=8, angles=(-30, 10, 40, 70), seed=2, until=STARTS[3]),
        E("fig", cue(0, "sea", 4), ll=DOG, dx=L(150, 80), dy=L(-110, -180), text="DOGGER BANK", size=int(26 * TS), until=STARTS[3]),
        E("fig", cue(0, "fishing", 8), ll=HULL, dx=L(-40, 10), dy=L(-60, -90), text="HULL TRAWLERS", size=int(24 * TS), until=STARTS[3]),
    ]

    # ---- 2  certain they were Japanese torpedo boats
    e2 = STARTS[2]
    els += card(1, [("They were", STARTS[1] + 6), ("certain.", cue(1, "certain", -4))], e2)
    els += [
        E("ink", cue(1, "certain", 2), pts=L([(1150, 320), (1480, 440), (1150, 560)],
                                             [(610, 700), (930, 840), (610, 980)]),
          w=L(46, 40), color=YEL, style="highlight", dur=10, until=e2),
        E("fig", cue(1, "japanese", -2), ll=DOG, dx=L(330, 180), dy=L(-40, -70),
          text="JAPANESE NAVY ?", size=int(30 * TS), until=e2),
        E("note", cue(1, "boats", 0), ll=DOG, dx=L(40, -120), dy=L(250, 420),
          text="they were not.", size=int(66 * TS), ang=-4, until=e2),
    ]

    # ---- 3  the Oryol fired 500 shells and hit nothing
    e3 = STARTS[3]
    els += card(2, [("The Oryol:", STARTS[2] + 6)], e3, h=int(200 * TS))
    els += [
        E("sheet", cue(2, "five", -8), x=L(1330, 540), y=L(300, 1706), w=L(840, 950), h=L(230, 236), seed=55, ang=1.4, until=e3),
        E("ransom", cue(2, "five", -2), x=L(1330, 540), y=L(296, 1694), text="500 SHELLS", size=int(76 * (0.95 if VERT else 1)), seed=4, every=3, until=e3),
        E("fig", cue(2, "shells", 6), x=L(1330, 540), y=L(426, 1802), text="FIRED, REPORTEDLY", size=int(26 * TS), until=e3),
        E("ink", cue(2, "nothing", -4), ll=DOG, dx=L(170, 150), dy=L(60, 210), burst=1, r0=100, r1=250,
          w=5, dur=10, angles=(-150, -100, -60, -20, 20, 60, 110), seed=9, until=e3),
    ]

    # ---- 4  Japan was nearly five thousand nautical miles away
    e4 = STARTS[4]
    PAINT.append(("yel_jap", cue(3, "japan", -2), 29.0, 46.0, 18))
    els += card(3, [("Japan was", STARTS[3] + 6), ("that way.", cue(3, "away", -8))], e4)
    els += [
        E("ink", cue(3, "was", 0), path=DOGGER_ARC, dashed=True, w=5,
          dur=cue(3, "away", 6) - cue(3, "was", 0), until=e4),
        E("fig", cue(3, "thousand", 0), ll=L((55, 46.0), (70, 56.0)),
          text="4,807 NAUTICAL MILES", size=int(30 * TS), until=e4),
        E("fig", cue(3, "miles", 6), ll=TSU, dx=L(-40, -30), dy=L(120, 150), text="JAPAN", size=int(28 * TS), until=e4),
    ]

    # ---- 5  Britain nearly went to war
    e5 = STARTS[5]
    els += card(4, [("Britain:", STARTS[4] + 6), ("not amused.", cue(4, "war", -6))], e5)
    els += [
        E("clip", cue(4, "britain", 0), x=L(1420, 560), y=L(430, 1230), w=430, seed=71, ang=2.5,
          scale=L(1.3, 1.05),
          head="The Russian Outrage", dek="Hull trawlers fired on in the North Sea",
          body="The Baltic Fleet opened fire on the Hull fishing fleet at the Dogger Bank on the night of "
               "21 October. The trawler Crane was sunk and her skipper and boatswain killed. Six more "
               "fishermen were hurt. The Home Fleet was ordered to raise steam.", until=e5),
        E("piece", cue(4, "nearly", 0), name="crown", ll=(-3.0, 55.6), dx=L(-170, -120), dy=L(40, -150), ang=-7, until=e5),
        E("fig", cue(4, "went", 0), ll=(-4.5, 50.6), dx=L(-120, -60), dy=L(60, 230), text="28 BATTLESHIPS RAISE STEAM", size=int(24 * TS), until=e5),
        E("fig", cue(4, "war", 6), ll=(-4.5, 49.2), dx=L(-120, -60), dy=L(110, 300), text="RUSSIA PAID £66,000", size=int(24 * TS), until=e5),
    ]

    # ---- 6  the fleet had left the Baltic six days before, bound for Port Arthur
    e6 = STARTS[6]
    els += card(5, [("Six days earlier:", STARTS[5] + 6), ("Libau.", cue(5, "baltic", -4))], e6)
    els += [
        E("ransom", cue(5, "left", -4), ll=L((32, 47.5), (27, 48.5)), text="1904", size=int(120 * TS), seed=5, every=4, until=cue(5, "bound", -2)),
        E("ink", cue(5, "baltic", 0), circle=LIB, r=(46, 34), seed=3, w=5, dur=10, until=e6),
        E("fig", cue(5, "baltic", 8), ll=LIB, dx=L(16, 10), dy=L(56, 70), text="LIBAU, 15 OCT 1904", size=int(24 * TS), until=e6),
        E("piece", cue(5, "fleet", -2), name="ship", ll=LIB, dx=L(250, 150), dy=L(-150, -240), ang=-2, until=e6),
        E("piece", cue(5, "six", 0), name="ship_s", ll=LIB, dx=L(430, 300), dy=L(-32, -60), ang=3, until=e6),
        E("note", cue(5, "days", 4), ll=L((44, 38.0), (27, 42.0)), text="48 ships.", size=int(66 * TS), ang=-5, until=cue(5, "bound", -2)),
        E("ink", cue(5, "bound", 0), path=ARC, dashed=True, w=5, dur=cue(5, "arthur", 16) - cue(5, "bound", 0), until=e6),
        E("ink", cue(5, "arthur", 4), circle=PA, r=(40, 30), seed=7, w=5, dur=10, until=e6),
        E("fig", cue(5, "arthur", 10), ll=PA, dx=L(-30, -20), dy=L(-62, -80), text="PORT ARTHUR", size=int(26 * TS), until=e6),
    ]

    # ---- 7  no neutral port would coal them
    e7 = STARTS[7]
    els += card(6, [("No neutral port", STARTS[6] + 6), ("would coal them.", cue(6, "coal", -4))], e7)
    els += [
        E("ink", cue(6, "neutral", 0), cross=SUEZ, r=26, w=7, dur=6, until=cue(6, "sixty", 10)),
        E("fig", cue(6, "port", 4), ll=SUEZ, dx=L(150, 60), dy=L(-40, -90), text="SUEZ: SPLIT 3 NOV 1904", size=int(24 * TS), until=cue(6, "sixty", 10)),
        E("piece", cue(6, "would", -2), name="ship_s", ll=TAN, dx=L(90, 40), dy=L(90, 60), ang=-4, until=e7),
        E("ink", cue(6, "coal", -4), path=ATL_LEG, w=6, dur=cue(6, "africa", 12) - cue(6, "coal", -4), arrow=True, until=e7),
        E("mover", cue(6, "colliers", -6), end=cue(6, "africa", 14), name="coal", path=ATL_LEG, until=e7),
        E("fig", cue(6, "german", 0), ll=L((-20, 14), (-16, 10)), text="60 GERMAN COLLIERS", size=int(28 * TS), until=e7),
        E("fig", cue(6, "around", 0), ll=L((-22, -4), (-18, -8)), text="500,000 TONS OF COAL", size=int(26 * TS), until=e7),
        E("note", cue(6, "africa", 8), ll=L((30, -42), (26, -40)), text="no port would\ntake them.", size=int(58 * TS), ang=-3, until=e7),
    ]

    # ---- 8  off Madagascar when Port Arthur fell
    e8 = STARTS[8]
    els += card(7, [("Nosy Be,", STARTS[7] + 6), ("Madagascar.", cue(7, "madagascar", -2))], e8)
    els += [
        E("piece", cue(7, "were", 0), name="anchor", ll=NOSY, dx=L(210, 130), dy=L(-40, 140), ang=-4, until=cue(7, "fell", -8)),
        E("fig", cue(7, "off", 2), ll=NOSY, dx=L(150, 120), dy=L(130, 150), text="ANCHORED, DEC 1904", size=int(24 * TS), until=cue(7, "fell", -8)),
        E("ink", cue(7, "fell", -4), cross=PA, r=46, w=9, dur=7, until=e8),
        E("piece", cue(7, "fell", 0), name="flag_dn", ll=PA, dx=L(-160, -130), dy=L(170, 190), until=e8),
        E("fig", cue(7, "fell", 6), ll=PA, dx=L(40, 20), dy=L(96, 110), text="PORT ARTHUR FELL, 2 JAN 1905", size=int(28 * TS), until=e8),
        E("note", cue(7, "fell", 12), ll=L((96, 2), (104, -6)), text="the port they came\nto save was gone.", size=int(58 * TS), ang=-3, until=e8),
    ]

    # ---- 9  Admiral Togo was waiting at Tsushima
    e9 = STARTS[9]
    els += card(8, [("27 May 1905:", STARTS[8] + 6), ("the strait.", cue(8, "tsushima", -6))], e9)
    els += [
        E("piece", cue(8, "togo", -2), name="togo", ll=(133.4, 33.0), dx=L(120, 60), dy=L(60, 120), ang=-2, until=e9),
        E("fig", cue(8, "togo", 8), ll=(133.4, 33.0), dx=L(120, 60), dy=L(250, 310), text="ADM. TOGO", size=int(28 * TS), until=e9),
        E("piece", cue(8, "waiting", 0), name="ship_s", ll=(131.4, 33.4), dx=L(-40, -30), dy=L(-120, -190), ang=4, until=e9),
        E("ink", cue(8, "tsushima", 0), circle=TSU, r=(70, 52), seed=13, w=5, dur=10, until=e9),
        E("fig", cue(8, "tsushima", 8), ll=TSU, dx=L(-120, -90), dy=L(86, 110), text="TSUSHIMA STRAIT", size=int(26 * TS), until=e9),
    ]

    # ---- 10  seven months, 18,000 nautical miles, 38 ships
    e10 = STARTS[10]
    els += card(9, [("Seven months.", STARTS[9] + 6)], e10, h=int(200 * TS))
    els += [
        E("ink", cue(9, "months", 4), path=ROUTE, w=6, dur=cue(9, "miles", 6) - cue(9, "months", 4), until=e10),
        E("sheet", cue(9, "eighteen", -8), x=L(1290, 540), y=L(880, 1702), w=L(900, 950), h=250, seed=57, ang=1.1, until=e10),
        E("ransom", cue(9, "thousand", -6), x=L(1290, 540), y=L(866, 1688), text="18,000", size=int(128 * (0.92 if VERT else 1)), seed=8, every=3, until=e10),
        E("fig", cue(9, "miles", 2), x=L(1290, 540), y=L(1000, 1812), text="NAUTICAL MILES", size=int(30 * TS), until=e10),
        E("fig", cue(9, "thirtyeight", 0), x=L(1480, 540), y=L(250, 1448), text="38 SHIPS AT TSUSHIMA", size=int(30 * TS), until=e10),
    ]

    # ---- 11  three reached Vladivostok
    els += card(10, [("Reached", STARTS[10] + 4), ("Vladivostok:", cue(10, "vladivostok", -8))], DUR + 1)
    els += [
        E("ink", cue(10, "three", -2), circle=VLAD, r=(64, 48), seed=21, w=6, dur=10),
        E("piece", cue(10, "three", 2), name="ship_xs", ll=VLAD, dx=L(-120, -90), dy=L(-80, -140), ang=-4),
        E("piece", cue(10, "three", 6), name="ship_xs", ll=VLAD, dx=L(-30, -20), dy=L(-140, -230), ang=3),
        E("piece", cue(10, "three", 10), name="ship_xs", ll=VLAD, dx=L(60, 50), dy=L(-70, -120), ang=-2),
        E("piece", cue(10, "reached", 2), name="sailor_sad", ll=L((116.0, 41.0), (125.0, 38.0)), dx=L(-80, -170), dy=L(-40, 190), ang=-3),
        E("sheet", cue(10, "vladivostok", -10), x=L(1180, 540), y=L(900, 1702), w=L(820, 950), h=240, seed=90, ang=0.9),
        E("ransom", cue(10, "vladivostok", -4), x=L(1180, 540), y=L(884, 1688), text="THREE.", size=int(118 * TS), seed=6, every=3),
        E("fig", cue(10, "vladivostok", 8), x=L(1180, 540), y=L(1010, 1812), text="OF THIRTY-EIGHT", size=int(30 * TS)),
        E("note", cue(10, "vladivostok", 14), ll=L((110.0, 38.0), (133.0, 34.0)), text="5,045 dead.", size=int(58 * TS), ang=-4),
    ]

    els = [e for e in els if e.get("until", 1) > 0]
    for i, e in enumerate(els): e["id"] = ("m", i)
    for e in els:
        k, at = e["kind"], e["at"]
        if k in ("piece", "clip") and e.get("slap", True): sfx("slap", at, 0.45)
        elif k in ("sheet", "fig"): sfx("slap", at, 0.35)
        elif k == "title": sfx("type", at, 0.45)
        elif k == "note": sfx("marker", at, 0.55)
        elif k == "ink": sfx("scribble" if e.get("style") == "highlight" else "marker", at,
                             0.35 if e.get("style") == "highlight" else 0.45)
        elif k == "mover": sfx("slide", at, 0.5)
        elif k == "ransom":
            for i, ch in enumerate(e["text"]):
                if ch not in " .,": sfx("slap", at + i * e.get("every", 3), 0.38)
    for (f0, a), (f1, b) in zip(KEYS, KEYS[1:]):
        if a != b and f1 - f0 < 40: sfx("slide", f0, 0.35)
    return els


ELS = []


def frame(f):
    global PAPER, SPECKS
    if PAPER is None:
        PAPER = make_paper(); SPECKS = [make_specks(s) for s in (1, 2, 3)]
    sf = (f // 2) * 2
    c = cam(sf)
    cv = np.empty((H, W, 3), np.float32)
    draw_board(cv, c, sf)
    for el in ELS: draw_el(el, cv, sf, c)
    cv *= PAPER[..., None]
    cv *= SPECKS[(f // 8) % 3][..., None] * 0.35 + 0.65
    return np.clip(cv, 0, 255).astype(np.uint8)


def setup():
    global ELS
    ELS = build()

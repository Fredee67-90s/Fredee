"""The Long Way to Tsushima - the voyage of the Russian Second Pacific Squadron, 1904-05.

One engraved map from the Atlantic to Japan, a keyframed camera, collage pieces pinned to places.
Every date and number on screen is sourced; see SOURCES.md.
"""
import os
HERE = os.path.dirname(os.path.abspath(__file__))
import math
import numpy as np, cv2
from lib import *
import figures as fg
import atlas
import scene as base

cue, STARTS, DUR = base.cue, base.STARTS, base.DUR
SFX = []


def sfx(name, at, vol=1.0): SFX.append((name, int(at), vol))


A = atlas
MIPS = YEL_L = None
PAPER = SPECKS = None
P = base.P

# ---------------------------------------------------------------- places (lon, lat)
LIB = (21.01, 56.52)        # Libau (Liepaja), sailed 15-16 Oct 1904
DOG = (2.77, 54.72)         # Dogger Bank, night of 21/22 Oct 1904
HULL = (-0.33, 53.74)
TAN = (-5.81, 35.78)        # Tangier, squadron split 3 Nov 1904
DAK = (-17.45, 14.69)
CGH = (18.42, -33.93)       # Cape of Good Hope
NOSY = (48.27, -13.33)      # Nosy Be, Madagascar
SING = (103.82, 1.29)
CAM = (109.20, 11.90)       # Cam Ranh Bay, French Indochina
PA = (121.26, 38.81)        # Port Arthur, fell 2 Jan 1905
TSU = (130.15, 34.45)       # Tsushima Strait, 27-28 May 1905
VLAD = (131.89, 43.12)
SUEZ = (32.55, 29.97)

# the route, as a spline through real waypoints
ROUTE = [LIB, (12.0, 57.6), DOG, (-5.0, 48.5), (-10.0, 43.0), TAN, (-15.0, 28.0), DAK,
         (-9.0, -2.0), (11.0, -17.0), CGH, (33.0, -31.0), NOSY, (62.0, -10.0), (80.0, 2.0),
         SING, CAM, (114.0, 20.0), TSU]
ATL_LEG = [TAN, (-15.0, 28.0), DAK, (-9.0, -2.0), (11.0, -17.0), CGH]
# great-circle Libau -> Port Arthur, 3,812 nmi: what the trip would have been as the crow flies
ARC = [(21.01, 56.52), (34.67, 59.92), (50.58, 61.65), (67.27, 61.39), (82.70, 59.20),
       (95.69, 55.44), (106.12, 50.56), (114.46, 44.93), (121.26, 38.81)]


# ---------------------------------------------------------------- camera
def C(lon, lat, z):
    x, y = A.M(lon, lat); return (x, y, z)


def check_cam(name, lon, lat, z):
    """No shot may show blank board past the map edge."""
    dlon = 1920 / (2 * z * A.COS * A.K); dlat = 1080 / (2 * z * A.K)
    bad = []
    if lon - dlon < A.LON0: bad.append(f"west {lon - dlon:.1f} < {A.LON0}")
    if lon + dlon > A.LON1: bad.append(f"east {lon + dlon:.1f} > {A.LON1}")
    if lat - dlat < A.LAT0: bad.append(f"south {lat - dlat:.1f} < {A.LAT0}")
    if lat + dlat > A.LAT1: bad.append(f"north {lat + dlat:.1f} > {A.LAT1}")
    if bad: raise SystemExit(f"camera {name} (lon {lon}, lat {lat}, z {z}) off map: " + "; ".join(bad))
    return C(lon, lat, z)


BALT = check_cam("BALT", 18, 53, 0.62)            # 1  the Baltic
BALT2 = check_cam("BALT2", 20, 52, 0.58)
PULL = check_cam("PULL", 71, 42, 0.45)            # 2  Libau -> Port Arthur
NSEA = check_cam("NSEA", 2.0, 55.0, 1.30)         # 3-5 the North Sea
NSEA2 = check_cam("NSEA2", 1.4, 54.6, 1.38)
BRIT = check_cam("BRIT", -5, 53.5, 0.88)          # 6  Britain
ATL0 = check_cam("ATL0", -20, 4, 0.41)            # 7  Tangier to the Cape in one shot
ATL1 = check_cam("ATL1", -14, -2, 0.455)
NOSYC = check_cam("NOSYC", 56, -10, 0.85)         # 8  anchored off Madagascar
MADA = check_cam("MADA", 84.5, 12.7, 0.42)        #    pull out as Port Arthur falls
TSUC = check_cam("TSUC", 130.1, 34.6, 1.35)       # 9  the strait
TSUC2 = check_cam("TSUC2", 130.4, 34.8, 1.44)
WIDE = check_cam("WIDE", 53, 10, 0.30)            # 10 the whole route
VLADC = check_cam("VLADC", 124, 43, 0.85)         # 11 Vladivostok
VLADC2 = check_cam("VLADC2", 124.4, 43.2, 0.92)

KEYS = [(0, BALT), (STARTS[1] - 30, BALT2), (STARTS[1] + 2, BALT2), (STARTS[1] + 46, PULL),
        (STARTS[2], PULL), (STARTS[2] + 34, NSEA),
        (STARTS[3], NSEA), (STARTS[4], NSEA2), (STARTS[5], NSEA2), (STARTS[5] + 20, BRIT),
        (STARTS[6], BRIT), (STARTS[6] + 26, ATL0), (cue(6, "sixty", -4), ATL0),
        (cue(6, "africa", 10), ATL1), (STARTS[7], ATL1), (STARTS[7] + 24, NOSYC),
        (cue(7, "when", -8), NOSYC), (cue(7, "fell", -8), MADA),
        (STARTS[8], MADA), (STARTS[8] + 24, TSUC), (STARTS[9] - 10, TSUC2),
        (STARTS[9] + 22, WIDE), (STARTS[10], WIDE), (STARTS[10] + 24, VLADC), (DUR, VLADC2)]


def cam(f):
    for (f0, a), (f1, b) in zip(KEYS, KEYS[1:]):
        if f0 <= f <= f1:
            t = ease((f - f0) / max(1, f1 - f0))
            z = math.exp(math.log(a[2]) + (math.log(b[2]) - math.log(a[2])) * t)
            return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, z)
    return KEYS[-1][1]


def S(lon, lat, c, dx=0, dy=0):
    x, y = A.M(lon, lat)
    return ((x - c[0]) * c[2] + W / 2 + dx, (y - c[1]) * c[2] + H / 2 + dy)


# yellow paint: (layer tag, frame it starts, lat band swept south -> north, sweep frames)
PAINT = []


def draw_map(cv, c, f):
    cx, cy, z = c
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


# ---------------------------------------------------------------- elements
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


def card(b, lines, until, h=None, note=None, fig=None):
    s = STARTS[b]
    h = h or (90 + len(lines) * 78 + (100 if note else 0))
    els = [E("sheet", s, x=330, y=40 + h / 2, w=560, h=h, seed=80 + b, ang=-1.2, until=until),
           E("fig", s + 2, x=110, y=72, text=fig or f"FIG. {b + 1:02d}", until=until)]
    for i, (text, at) in enumerate(lines):
        els.append(E("title", at, x=78, y=100 + i * 78, text=text, size=68, until=until))
    if note:
        els.append(E("note", note[1], x=90, y=100 + len(lines) * 78 + 4, text=note[0], size=74, ang=-3, until=until))
    return els


def build():
    global MIPS, YEL_L
    PAINT.clear()
    base.build_pieces()
    for name, pic, sc, kw in [
            ("ship", fg.battleship(), 0.30, {}), ("ship_s", fg.battleship(False), 0.26, {}),
            ("ship_xs", fg.battleship(False), 0.13, {}),
            ("trawler", fg.trawler(), 0.60, {}), ("trawler_s", fg.trawler(), 0.42, {}),
            ("coal", fg.coal_sack(), 0.42, {}), ("coal_s", fg.coal_sack(), 0.26, {}),
            ("togo", fg.officer(), 0.40, {}), ("sailor_sad", fg.officer("sad"), 0.44, {}),
            ("anchor", fg.anchor(), 0.40, {}), ("clock", fg.clock(), 0.52, {}),
            ("crown", fg.crown(), 0.44, {}), ("flag_dn", fg.flag(True), 0.38, {})]:
        P[name] = base.piece_from(pic, sc, **kw)
    MIPS, YEL_L = atlas.build()
    els = []

    # ---- 1  Russia sends its Baltic Fleet, Oct 1904
    e1 = STARTS[1]
    els += card(0, [("Russia sends", 4), ("its Baltic Fleet.", cue(0, "baltic", -4))], e1)
    els += [
        E("ransom", cue(0, "1904", -4), ll=(32, 47.5), text="1904", size=120, seed=5, every=4, until=e1),
        E("ink", cue(0, "russia", 0), circle=LIB, r=(46, 34), seed=3, w=5, dur=10, until=e1),
        E("fig", cue(0, "russia", 8), ll=LIB, dx=16, dy=56, text="LIBAU, 15 OCT 1904", size=24, until=e1),
        E("piece", cue(0, "fleet", -2), name="ship", ll=LIB, dx=250, dy=-150, ang=-2, until=e1),
        E("piece", cue(0, "fleet", 4), name="ship_s", ll=LIB, dx=430, dy=-32, ang=3, until=e1),
        E("piece", cue(0, "fleet", 10), name="ship_s", ll=LIB, dx=300, dy=96, ang=-5, until=e1),
        E("ink", cue(0, "fleet", 14), pts=[(72, 250), (330, 244), (470, 252)], w=28, color=YEL,
          style="highlight", dur=8, until=e1),
        E("note", cue(0, "save", 2), ll=(44, 38.0), text="48 ships.", size=66, ang=-5, until=e1),
    ]

    # ---- 2  Port Arthur lay most of the way around the planet
    e2 = STARTS[2]
    els += card(1, [("The port:", STARTS[1] + 6), ("Port Arthur.", cue(1, "arthur", -4))], e2)
    els += [
        E("ink", cue(1, "most", -2), path=ARC, dashed=True, w=5,
          dur=cue(1, "planet", 2) - cue(1, "most", -2), until=e2),
        E("ink", cue(1, "arthur", 0), circle=PA, r=(40, 30), seed=7, w=5, dur=10, until=e2),
        E("fig", cue(1, "arthur", 6), ll=PA, dx=-30, dy=-62, text="PORT ARTHUR", size=26, until=e2),
        E("fig", cue(1, "planet", -4), ll=(66, 52), text="3,812 N. MILES DIRECT", size=28, until=e2),
        E("fig", cue(1, "planet", 4), ll=(99, 21), text="BESIEGED SINCE 1904", size=26, until=e2),
        E("note", cue(1, "planet", 6), ll=(52, 6), text="the long way round.", size=58, ang=3, until=e2),
    ]

    # ---- 3  Eight days out, the Hull fishing fleet
    e3 = STARTS[3]
    els += card(2, [("Eight days out:", STARTS[2] + 6), ("the North Sea.", cue(2, "hull", -8))], e3)
    els += [
        E("piece", cue(2, "eight", -4), name="ship", ll=DOG, dx=-300, dy=-180, ang=-2, until=STARTS[5]),
        E("piece", cue(2, "days", 2), name="ship_s", ll=DOG, dx=-120, dy=-250, ang=4, until=STARTS[5]),
        E("piece", cue(2, "hull", -2), name="trawler", ll=DOG, dx=150, dy=40, ang=-3, until=STARTS[5]),
        E("piece", cue(2, "fleet", 2), name="trawler_s", ll=DOG, dx=400, dy=150, ang=4, until=STARTS[5]),
        E("piece", cue(2, "fleet", 8), name="trawler_s", ll=DOG, dx=-40, dy=210, ang=-6, until=STARTS[5]),
        E("fig", cue(2, "out", -2), ll=DOG, dx=120, dy=-150, text="DOGGER BANK, 21 OCT 1904", size=26, until=STARTS[5]),
        E("fig", cue(2, "hull", 10), ll=HULL, dx=-30, dy=-50, text="HULL TRAWLERS", size=24, until=STARTS[5]),
    ]

    # ---- 4  They opened fire, certain the trawlers were Japanese torpedo boats
    e4 = STARTS[4]
    els += card(3, [("They opened", STARTS[3] + 6), ("fire.", cue(3, "fire", -4))], e4)
    els += [
        E("ink", cue(3, "fire", -2), ll=DOG, dx=150, dy=40, burst=1, r0=70, r1=150, w=7, dur=8,
          angles=(-170, -130, -90, -50, -10, 30), seed=2, until=e4),
        E("ink", cue(3, "certain", 0), pts=[(1180, 300), (1500, 420), (1180, 540)], w=46, color=YEL,
          style="highlight", dur=10, until=e4),
        E("fig", cue(3, "japanese", -2), ll=DOG, dx=330, dy=-60, text="JAPANESE NAVY ?", size=30, until=e4),
        E("note", cue(3, "boats", 0), ll=DOG, dx=60, dy=250, text="they were not.", size=66, ang=-4, until=e4),
    ]

    # ---- 5  The Oryol fired five hundred shells and hit nothing
    e5 = STARTS[5]
    els += card(4, [("The Oryol:", STARTS[4] + 6)], e5, h=200)
    els += [
        E("sheet", cue(4, "five", -8), x=1330, y=300, w=840, h=230, seed=55, ang=1.4, until=e5),
        E("ransom", cue(4, "five", -2), x=1330, y=296, text="500 SHELLS", size=76, seed=4, every=3, until=e5),
        E("fig", cue(4, "shells", 6), x=1330, y=426, text="FIRED, REPORTEDLY", size=26, until=e5),
        E("ink", cue(4, "nothing", -4), ll=DOG, dx=150, dy=40, burst=1, r0=90, r1=230, w=5, dur=10,
          angles=(-150, -100, -60, -20, 20, 60, 110), seed=9, until=e5),
        E("note", cue(4, "nothing", 2), x=1180, y=760, text="Japan was 5,000\nmiles away.", size=64, ang=-3, until=e5),
    ]

    # ---- 6  Britain nearly went to war
    e6 = STARTS[6]
    els += card(5, [("Britain:", STARTS[5] + 6), ("not amused.", cue(5, "war", -6))], e6)
    els += [
        E("clip", cue(5, "britain", 0), x=1420, y=430, w=430, seed=71, ang=2.5, scale=1.3,
          head="The Russian Outrage",
          dek="Hull trawlers fired on in the North Sea",
          body="The Baltic Fleet opened fire on the Hull fishing fleet at the Dogger Bank on the night of "
               "21 October. The trawler Crane was sunk and her skipper and boatswain killed. Six more "
               "fishermen were hurt. The Home Fleet was ordered to raise steam.", until=e6),
        E("piece", cue(5, "nearly", 0), name="crown", ll=(-3.0, 55.6), dx=-170, dy=40, ang=-7, until=e6),
        E("fig", cue(5, "went", 0), ll=(-4.5, 50.6), dx=-120, dy=60, text="28 BATTLESHIPS RAISE STEAM", size=24, until=e6),
        E("fig", cue(5, "war", 6), ll=(-4.5, 49.2), dx=-120, dy=110, text="RUSSIA PAID £66,000", size=24, until=e6),
    ]

    # ---- 7  No neutral port would coal them; 60 German colliers around Africa
    e7 = STARTS[7]
    els += card(6, [("No neutral port", STARTS[6] + 6), ("would coal them.", cue(6, "coal", -4))], e7)
    els += [
        E("ink", cue(6, "neutral", 0), cross=SUEZ, r=26, w=7, dur=6, until=cue(6, "sixty", 10)),
        E("fig", cue(6, "port", 4), ll=SUEZ, dx=150, dy=-40, text="SUEZ: SPLIT 3 NOV 1904", size=24,
          until=cue(6, "sixty", 10)),
        E("ink", cue(6, "coal", -4), path=ATL_LEG, w=6, dur=cue(6, "africa", 12) - cue(6, "coal", -4),
          arrow=True, until=e7),
        E("piece", cue(6, "would", -2), name="ship_s", ll=TAN, dx=90, dy=90, ang=-4, until=e7),
        E("mover", cue(6, "colliers", -6), end=cue(6, "africa", 14), name="coal", path=ATL_LEG, until=e7),
        E("fig", cue(6, "german", 0), ll=(-20, 14), text="60 GERMAN COLLIERS", size=28, until=e7),
        E("fig", cue(6, "around", 0), ll=(-22, -4), text="500,000 TONS OF COAL", size=26, until=e7),
        E("note", cue(6, "africa", 8), ll=(30, -42), text="no port would\ntake them.", size=58, ang=-3, until=e7),
    ]

    # ---- 8  Off Madagascar when Port Arthur fell
    e8 = STARTS[8]
    els += card(7, [("Nosy Be,", STARTS[7] + 6), ("Madagascar.", cue(7, "madagascar", -2))], e8)
    els += [
        E("piece", cue(7, "were", 0), name="anchor", ll=NOSY, dx=210, dy=-40, ang=-4,
          until=cue(7, "fell", -8)),
        E("fig", cue(7, "off", 2), ll=NOSY, dx=150, dy=130, text="ANCHORED, DEC 1904", size=24,
          until=cue(7, "fell", -8)),
        E("ink", cue(7, "fell", -4), cross=PA, r=46, w=9, dur=7, until=e8),
        E("piece", cue(7, "fell", 0), name="flag_dn", ll=PA, dx=-160, dy=170, until=e8),
        E("fig", cue(7, "fell", 6), ll=PA, dx=40, dy=96, text="PORT ARTHUR FELL, 2 JAN 1905", size=28, until=e8),
        E("note", cue(7, "fell", 12), ll=(96, 2), text="the port they came\nto save was gone.", size=58, ang=-3, until=e8),
    ]

    # ---- 9  Admiral Togo was waiting at Tsushima
    e9 = STARTS[9]
    PAINT.append(("yel_jap", cue(8, "tsushima", -4), 29.0, 46.0, 18))
    els += card(8, [("27 May 1905:", STARTS[8] + 6), ("the strait.", cue(8, "tsushima", -6))], e9)
    els += [
        E("piece", cue(8, "togo", -2), name="togo", ll=(133.4, 33.0), dx=120, dy=60, ang=-2, until=e9),
        E("fig", cue(8, "togo", 8), ll=(133.4, 33.0), dx=120, dy=250, text="ADM. TOGO", size=28, until=e9),
        E("piece", cue(8, "waiting", 0), name="ship_s", ll=(131.4, 33.4), dx=-40, dy=-120, ang=4, until=e9),
        E("piece", cue(8, "waiting", 6), name="ship_s", ll=(132.4, 32.2), dx=-20, dy=-60, ang=-3, until=e9),
        E("ink", cue(8, "tsushima", 0), circle=TSU, r=(70, 52), seed=13, w=5, dur=10, until=e9),
        E("fig", cue(8, "tsushima", 8), ll=TSU, dx=-120, dy=86, text="TSUSHIMA STRAIT", size=26, until=e9),
        E("ink", cue(8, "at", 0), path=[(127.0, 31.0), (128.6, 33.2), (129.6, 35.0)], arrow=True, w=5,
          dur=10, until=e9),
    ]

    # ---- 10  Seven months. Eighteen thousand nautical miles. Thirty-eight ships.
    e10 = STARTS[10]
    els += card(9, [("Seven months.", STARTS[9] + 6)], e10, h=200)
    els += [
        E("ink", cue(9, "months", 4), path=ROUTE, w=6, dur=cue(9, "miles", 6) - cue(9, "months", 4), until=e10),
        E("sheet", cue(9, "eighteen", -8), x=1290, y=880, w=900, h=250, seed=57, ang=1.1, until=e10),
        E("ransom", cue(9, "thousand", -6), x=1290, y=866, text="18,000", size=128, seed=8, every=3, until=e10),
        E("fig", cue(9, "miles", 2), x=1290, y=1000, text="NAUTICAL MILES", size=30, until=e10),
        E("fig", cue(9, "thirtyeight", 0), x=1480, y=250, text="38 SHIPS AT TSUSHIMA", size=30, until=e10),
    ]
    for i in range(8):
        lo, la = ROUTE[2 + i * 2]
        els.append(E("piece", cue(9, "thirtyeight", 2 + i * 2), name="ship_xs", ll=(lo, la), ang=-3 + i * 2, until=e10))

    # ---- 11  Three reached Vladivostok
    els += card(10, [("Reached", STARTS[10] + 4), ("Vladivostok:", cue(10, "vladivostok", -8))], DUR + 1)
    els += [
        E("ink", cue(10, "three", -2), circle=VLAD, r=(64, 48), seed=21, w=6, dur=10),
        E("piece", cue(10, "three", 2), name="ship_xs", ll=VLAD, dx=-120, dy=-80, ang=-4),
        E("piece", cue(10, "three", 6), name="ship_xs", ll=VLAD, dx=-30, dy=-140, ang=3),
        E("piece", cue(10, "three", 10), name="ship_xs", ll=VLAD, dx=60, dy=-70, ang=-2),
        E("piece", cue(10, "reached", 2), name="sailor_sad", ll=(116.0, 41.0), dx=-80, dy=-40, ang=-3),
        E("sheet", cue(10, "vladivostok", -10), x=1180, y=900, w=820, h=240, seed=90, ang=0.9),
        E("ransom", cue(10, "vladivostok", -4), x=1180, y=884, text="THREE.", size=118, seed=6, every=3),
        E("fig", cue(10, "vladivostok", 8), x=1180, y=1010, text="OF THIRTY-EIGHT", size=30),
        E("note", cue(10, "vladivostok", 14), ll=(110.0, 38.0), text="5,045 dead.", size=58, ang=-4),
    ]

    els = [e for e in els if e.get("until", 1) > 0]
    for i, e in enumerate(els): e["id"] = ("m", i)
    for e in els:
        k, at = e["kind"], e["at"]
        if e.get("silent"): continue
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
    draw_map(cv, c, sf)
    for el in ELS: draw_el(el, cv, sf, c)
    cv *= PAPER[..., None]
    cv *= SPECKS[(f // 8) % 3][..., None] * 0.35 + 0.65
    return np.clip(cv, 0, 255).astype(np.uint8)


def setup():
    global ELS
    ELS = build()

#!/usr/bin/env python3
"""Generates assets/characters/ninja_base.glb -- an original ninja character.

Why this exists: the CC0 character packs reachable for this project are all
chibi (~3.5 heads tall), and the brief needs anime-heroic proportions. Rather
than stretch someone else's chibi mesh -- which was tried and looked worse --
this builds our own body from scratch.

The trick that keeps it cheap: the skeleton is the KayKit rig's bone names,
hierarchy and LOCAL ROTATIONS exactly, with only the bone offset *lengths*
changed. Keeping the local axes identical means every one of the 76 animation
clips still drives it correctly; only the position tracks need the same
rescaling applied, which scripts/player/ninja_appearance.gd does at load.

Run from the project root:   python3 tools/build_ninja.py
"""
import json, math, os, struct

SRC = "assets/characters/Rogue_Hooded.glb"
DST = "assets/characters/ninja_base.glb"

# ---------------------------------------------------------------- proportions
# Per-bone multiplier on that bone's offset from its parent. A scalar scales
# uniformly; a triple scales x/y/z separately (used where a limb must lengthen
# while the body narrows). Chosen to land a ~1.75 m, ~7.5-head figure.
SCALE = {
    "hips":        2.20,
    "spine":       0.99,
    "chest":       0.667,
    "head":        0.632,

    "upperleg.l": (0.55, 0.50, 1.0), "upperleg.r": (0.55, 0.50, 1.0),
    "lowerleg.l":  1.98, "lowerleg.r":  1.98,   # thigh
    "foot.l":      2.74, "foot.r":      2.74,   # shin
    "toes.l":      1.30, "toes.r":      1.30,   # foot length

    "upperarm.l": (0.85, 0.90, 1.0), "upperarm.r": (0.85, 0.90, 1.0),
    "lowerarm.l":  1.16, "lowerarm.r":  1.16,   # upper arm
    "wrist.l":     0.96, "wrist.r":     0.96,   # forearm
    "hand.l":      1.08, "hand.r":      1.08,
}

# Flat colours; the cel shader does the rest. Kept mid-to-light: a cel shadow
# band multiplies these down hard, so anything dark here renders as a
# silhouette rather than as clothing.
MATERIALS = {
    "skin":    (0.98, 0.82, 0.70),
    "hair":    (0.29, 0.26, 0.32),
    "suit":    (0.34, 0.39, 0.52),
    "suit_lt": (0.50, 0.56, 0.70),
    "vest":    (0.62, 0.47, 0.31),
    "wrap":    (0.91, 0.89, 0.84),
    "metal":   (0.78, 0.80, 0.84),
    "scarf":   (0.84, 0.31, 0.27),
}

# ------------------------------------------------------------------ gltf read
def load_glb(path):
    data = open(path, "rb").read()
    off, js = 12, None
    while off < len(data):
        ln, ty = struct.unpack_from("<II", data, off); off += 8
        if ty == 0x4E4F534A:
            js = json.loads(data[off:off + ln].decode("utf-8"))
        off += ln
    return js


def qmat(q):
    x, y, z, w = q
    n = math.sqrt(x * x + y * y + z * z + w * w) or 1.0
    x, y, z, w = x / n, y / n, z / n, w / n
    return [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
            [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
            [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]


def mat4(basis, origin):
    return [[basis[i][0], basis[i][1], basis[i][2], origin[i]] for i in range(3)] + [[0, 0, 0, 1]]


def mmul(A, B):
    return [[sum(A[i][k] * B[k][j] for k in range(4)) for j in range(4)] for i in range(4)]


def inv_rigid(M):
    """Inverse of a rotation+translation matrix."""
    R = [[M[i][j] for j in range(3)] for i in range(3)]
    t = [M[i][3] for i in range(3)]
    Rt = [[R[j][i] for j in range(3)] for i in range(3)]
    ti = [-sum(Rt[i][k] * t[k] for k in range(3)) for i in range(3)]
    return [[Rt[i][0], Rt[i][1], Rt[i][2], ti[i]] for i in range(3)] + [[0, 0, 0, 1]]


def xform(M, p):
    return [sum(M[i][j] * p[j] for j in range(3)) + M[i][3] for i in range(3)]


def rot_only(M, v):
    return [sum(M[i][j] * v[j] for j in range(3)) for i in range(3)]


def norm(v):
    L = math.sqrt(sum(c * c for c in v)) or 1.0
    return [c / L for c in v]


def sub(a, b): return [a[i] - b[i] for i in range(3)]
def add(a, b): return [a[i] + b[i] for i in range(3)]
def mul(a, s): return [c * s for c in a]
def cross(a, b):
    return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]


# --------------------------------------------------------------- skeleton
class Rig:
    def __init__(self, src):
        g = load_glb(src)
        nodes = g["nodes"]
        skin = g["skins"][0]
        parent = {}
        for i, n in enumerate(nodes):
            for c in n.get("children", []):
                parent[c] = i
        self.order = skin["joints"]
        self.name = {j: nodes[j]["name"] for j in self.order}
        self.index = {nodes[j]["name"]: k for k, j in enumerate(self.order)}
        self.parent_of = {}
        for k, j in enumerate(self.order):
            p = parent.get(j)
            self.parent_of[k] = self.index.get(nodes[p]["name"]) if p is not None and nodes[p]["name"] in self.index else None

        self.local = []
        for j in self.order:
            n = nodes[j]
            t = list(n.get("translation", [0, 0, 0]))
            r = list(n.get("rotation", [0, 0, 0, 1]))
            s = SCALE.get(n["name"], 1.0)
            if isinstance(s, tuple):
                t = [t[0] * s[0], t[1] * s[1], t[2] * s[2]]
            else:
                t = [c * s for c in t]
            self.local.append((t, r))

        self.globals = []
        for k in range(len(self.order)):
            t, r = self.local[k]
            M = mat4(qmat(r), t)
            p = self.parent_of[k]
            self.globals.append(M if p is None else mmul(self.globals[p], M))

    def pos(self, bone):
        M = self.globals[self.index[bone]]
        return [M[0][3], M[1][3], M[2][3]]

    def jid(self, bone):
        return self.index[bone]


# ------------------------------------------------------------------ geometry
class Mesh:
    def __init__(self):
        self.prims = {}

    def add(self, material, verts, norms, joints, weights, tris):
        p = self.prims.setdefault(material, dict(v=[], n=[], j=[], w=[], i=[]))
        base = len(p["v"])
        p["v"] += verts; p["n"] += norms; p["j"] += joints; p["w"] += weights
        p["i"] += [a + base for a in tris]


def ring(center, axis, right, up, rx, rz, sides):
    pts, nrm = [], []
    for s in range(sides):
        a = TAU * s / sides
        c, si = math.cos(a), math.sin(a)
        off = add(mul(right, c * rx), mul(up, si * rz))
        pts.append(add(center, off))
        nrm.append(norm(add(mul(right, c / max(rx, 1e-4)), mul(up, si / max(rz, 1e-4)))))
    return pts, nrm


TAU = math.pi * 2


def frame(direction):
    """A stable right/up pair perpendicular to `direction`."""
    d = norm(direction)
    ref = [0, 0, 1] if abs(d[2]) < 0.9 else [1, 0, 0]
    r = norm(cross(ref, d))
    u = norm(cross(d, r))
    return r, u


def tube(mesh, material, a, b, profile, sides, j_a, j_b, blend_from=0.62, cap_a=False, cap_b=False):
    """A tapered tube from point a to point b.

    `profile` is a list of (t, radius_x, radius_z). Vertices are weighted to
    joint j_a, easing over to j_b past `blend_from` so the joint deforms
    smoothly instead of creasing.
    """
    d = sub(b, a)
    r, u = frame(d)
    rings, rnorms, jts, wts = [], [], [], []
    for (t, rx, rz) in profile:
        c = add(a, mul(d, t))
        pts, nrm = ring(c, d, r, u, rx, rz, sides)
        rings.append(pts); rnorms.append(nrm)
        if t <= blend_from:
            w = 0.0
        else:
            w = (t - blend_from) / max(1.0 - blend_from, 1e-4)
            w = w * w * (3 - 2 * w) * 0.85
        for _ in range(sides):
            jts.append([j_a, j_b, 0, 0]); wts.append([1.0 - w, w, 0.0, 0.0])

    verts = [p for rg in rings for p in rg]
    norms = [p for rg in rnorms for p in rg]
    tris = []
    n_rings = len(rings)
    for i in range(n_rings - 1):
        for s in range(sides):
            s2 = (s + 1) % sides
            a0 = i * sides + s; a1 = i * sides + s2
            b0 = (i + 1) * sides + s; b1 = (i + 1) * sides + s2
            tris += [a0, b0, b1, a0, b1, a1]

    if cap_a:
        ci = len(verts); verts.append(a); norms.append(norm(mul(d, -1)))
        jts.append([j_a, 0, 0, 0]); wts.append([1, 0, 0, 0])
        for s in range(sides):
            tris += [ci, (s + 1) % sides, s]
    if cap_b:
        ci = len(verts); verts.append(b); norms.append(norm(d))
        jts.append([j_b, 0, 0, 0]); wts.append([1, 0, 0, 0])
        off = (n_rings - 1) * sides
        for s in range(sides):
            tris += [ci, off + s, off + (s + 1) % sides]
    mesh.add(material, verts, norms, jts, wts, tris)


def blob(mesh, material, center, radii, joint, segments=12, rings_n=8, squash_front=1.0):
    """An ellipsoid: heads, hair masses, shoulder pads."""
    verts, norms, jts, wts, tris = [], [], [], [], []
    for i in range(rings_n + 1):
        phi = math.pi * i / rings_n
        sy = math.cos(phi); sr = math.sin(phi)
        for s in range(segments):
            th = TAU * s / segments
            nx, ny, nz = sr * math.cos(th), sy, sr * math.sin(th)
            z = nz * (squash_front if nz > 0 else 1.0)
            verts.append([center[0] + nx * radii[0], center[1] + ny * radii[1], center[2] + z * radii[2]])
            norms.append(norm([nx / radii[0], ny / radii[1], nz / radii[2]]))
            jts.append([joint, 0, 0, 0]); wts.append([1, 0, 0, 0])
    for i in range(rings_n):
        for s in range(segments):
            s2 = (s + 1) % segments
            a0 = i * segments + s; a1 = i * segments + s2
            b0 = (i + 1) * segments + s; b1 = (i + 1) * segments + s2
            tris += [a0, b0, b1, a0, b1, a1]
    mesh.add(material, verts, norms, jts, wts, tris)


def slab(mesh, material, center, half, joint, rot_y=0.0, tilt_x=0.0):
    """An oriented box: headband plate, sandals, hair spikes, scarf tails."""
    cy, sy = math.cos(rot_y), math.sin(rot_y)
    cx, sx = math.cos(tilt_x), math.sin(tilt_x)
    def place(p):
        y1 = [p[0], p[1] * cx - p[2] * sx, p[1] * sx + p[2] * cx]
        y2 = [y1[0] * cy + y1[2] * sy, y1[1], -y1[0] * sy + y1[2] * cy]
        return add(center, y2)
    corners = [[-1, -1, -1], [1, -1, -1], [1, 1, -1], [-1, 1, -1],
               [-1, -1, 1], [1, -1, 1], [1, 1, 1], [-1, 1, 1]]
    faces = [(0, 1, 2, 3, [0, 0, -1]), (5, 4, 7, 6, [0, 0, 1]), (4, 0, 3, 7, [-1, 0, 0]),
             (1, 5, 6, 2, [1, 0, 0]), (3, 2, 6, 7, [0, 1, 0]), (4, 5, 1, 0, [0, -1, 0])]
    verts, norms, jts, wts, tris = [], [], [], [], []
    for a, b, c, d, n in faces:
        base = len(verts)
        for idx in (a, b, c, d):
            verts.append(place([corners[idx][k] * half[k] for k in range(3)]))
            nn = place(n)
            norms.append(norm(sub(nn, center)))
            jts.append([joint, 0, 0, 0]); wts.append([1, 0, 0, 0])
        tris += [base, base + 1, base + 2, base, base + 2, base + 3]
    mesh.add(material, verts, norms, jts, wts, tris)


# ------------------------------------------------------------- the character
def build_body(rig):
    """Assembles our ninja. Original design: hooded collar, wrapped forearms
    and shins, sleeveless layered tunic, a shoulder sash and a short scarf."""
    m = Mesh()
    J = rig.jid
    P = rig.pos

    hips, spine, chest, head = P("hips"), P("spine"), P("chest"), P("head")
    head_top = add(head, [0, 0.235, 0])

    # ---- torso: hips -> spine -> chest, elliptical so it reads as a body
    tube(m, "suit", hips, spine,
         [(0.0, 0.112, 0.082), (0.5, 0.108, 0.078), (1.0, 0.104, 0.074)],
         14, J("hips"), J("spine"), cap_a=True)
    tube(m, "suit", spine, chest,
         [(0.0, 0.104, 0.074), (0.45, 0.118, 0.083), (1.0, 0.132, 0.090)],
         14, J("spine"), J("chest"))
    # layered tunic over the midriff
    tube(m, "vest", add(hips, [0, 0.03, 0]), add(spine, [0, 0.10, 0]),
         [(0.0, 0.122, 0.094), (0.6, 0.126, 0.096), (1.0, 0.118, 0.090)],
         14, J("hips"), J("spine"))
    # chest wrap / flak layer
    tube(m, "suit_lt", add(spine, [0, 0.06, 0]), add(chest, [0, 0.02, 0]),
         [(0.0, 0.126, 0.090), (0.5, 0.136, 0.096), (1.0, 0.138, 0.098)],
         14, J("spine"), J("chest"))

    # ---- neck and head
    neck_base = add(chest, [0, 0.045, 0])
    tube(m, "skin", neck_base, add(head, [0, -0.01, 0]),
         [(0.0, 0.044, 0.044), (1.0, 0.040, 0.040)], 10, J("chest"), J("head"))
    # high collar
    tube(m, "scarf", add(chest, [0, 0.030, 0]), add(chest, [0, 0.135, 0]),
         [(0.0, 0.092, 0.080), (0.6, 0.078, 0.070), (1.0, 0.066, 0.060)],
         12, J("chest"), J("head"), blend_from=0.35)

    head_c = add(head, [0, 0.118, 0])
    blob(m, "skin", head_c, [0.098, 0.122, 0.100], J("head"), 14, 10, squash_front=0.96)
    # jaw/chin taper
    blob(m, "skin", add(head, [0, 0.040, 0.006]), [0.082, 0.070, 0.088], J("head"), 12, 8)

    # ---- hair: a back mass plus forward spikes. Angular, not a smooth cap.
    blob(m, "hair", add(head_c, [0, 0.022, -0.012]), [0.108, 0.120, 0.112], J("head"), 14, 10)
    spikes = [
        (-0.072, 0.188, 0.052, 0.55, 0.30), (-0.028, 0.206, 0.070, 0.20, 0.42),
        (0.028, 0.206, 0.070, -0.20, 0.42), (0.072, 0.188, 0.052, -0.55, 0.30),
        (-0.092, 0.150, -0.030, 0.95, 0.10), (0.092, 0.150, -0.030, -0.95, 0.10),
        (-0.040, 0.196, -0.090, 2.60, 0.34), (0.040, 0.196, -0.090, -2.60, 0.34),
    ]
    for (dx, dy, dz, ry, tilt) in spikes:
        slab(m, "hair", add(head, [dx, dy, dz]), [0.030, 0.062, 0.024],
             J("head"), rot_y=ry, tilt_x=tilt)
    # fringe
    slab(m, "hair", add(head, [0.0, 0.168, 0.086]), [0.086, 0.040, 0.020], J("head"), tilt_x=0.28)

    # ---- headband: band around the forehead with a plain metal plate
    tube(m, "suit", add(head, [0, 0.148, 0]), add(head, [0, 0.182, 0]),
         [(0.0, 0.104, 0.106), (1.0, 0.104, 0.106)], 14, J("head"), J("head"), blend_from=2.0)
    slab(m, "metal", add(head, [0.0, 0.165, 0.094]), [0.052, 0.022, 0.012], J("head"))
    # trailing band ties
    slab(m, "suit", add(head, [-0.030, 0.090, -0.118]), [0.016, 0.085, 0.010], J("head"), tilt_x=-0.30)
    slab(m, "suit", add(head, [0.022, 0.070, -0.124]), [0.014, 0.070, 0.010], J("head"), tilt_x=-0.45)

    # ---- shoulder sash across the chest
    slab(m, "scarf", add(chest, [-0.020, 0.020, 0.072]), [0.118, 0.030, 0.028],
         J("chest"), rot_y=0.0, tilt_x=0.0)

    # ---- arms, legs
    for side, sgn in (("l", 1.0), ("r", -1.0)):
        sh, el, wr, hd = P("upperarm." + side), P("lowerarm." + side), P("wrist." + side), P("hand." + side)
        blob(m, "suit_lt", sh, [0.052, 0.050, 0.052], J("upperarm." + side), 10, 7)
        tube(m, "skin", sh, el,
             [(0.0, 0.044, 0.044), (0.5, 0.039, 0.039), (1.0, 0.034, 0.034)],
             10, J("upperarm." + side), J("lowerarm." + side))
        tube(m, "wrap", el, wr,
             [(0.0, 0.036, 0.036), (0.55, 0.033, 0.033), (1.0, 0.028, 0.028)],
             10, J("lowerarm." + side), J("wrist." + side))
        tube(m, "suit", wr, hd,
             [(0.0, 0.030, 0.030), (1.0, 0.030, 0.032)], 8, J("wrist." + side), J("hand." + side))
        slab(m, "suit", add(hd, [0, 0.030, 0.0]), [0.030, 0.042, 0.022], J("hand." + side))

        hip, knee, ankle, toe = P("upperleg." + side), P("lowerleg." + side), P("foot." + side), P("toes." + side)
        tube(m, "suit", hip, knee,
             [(0.0, 0.073, 0.073), (0.5, 0.064, 0.064), (1.0, 0.055, 0.055)],
             12, J("upperleg." + side), J("lowerleg." + side), cap_a=True)
        tube(m, "suit", knee, add(knee, mul(sub(ankle, knee), 0.45)),
             [(0.0, 0.055, 0.055), (1.0, 0.050, 0.050)],
             10, J("lowerleg." + side), J("lowerleg." + side), blend_from=2.0)
        tube(m, "wrap", add(knee, mul(sub(ankle, knee), 0.40)), ankle,
             [(0.0, 0.052, 0.052), (0.6, 0.045, 0.045), (1.0, 0.038, 0.038)],
             10, J("lowerleg." + side), J("foot." + side))
        # sandal
        foot_len = sub(toe, ankle)
        slab(m, "suit", add(ankle, mul(foot_len, 0.45)), [0.044, 0.028, 0.098], J("foot." + side))
        slab(m, "suit", add(ankle, mul(foot_len, 0.95)), [0.038, 0.022, 0.040], J("toes." + side))

    # ---- short scarf tails off the collar
    for (dx, ry) in ((-0.052, 0.22), (0.030, -0.18)):
        slab(m, "scarf", add(chest, [dx, 0.010, -0.104]), [0.030, 0.105, 0.014],
             J("chest"), rot_y=ry, tilt_x=-0.22)
    return m


# --------------------------------------------------------------- glb writer
def write_glb(path, rig, mesh):
    buf = bytearray()
    views, accessors, prims = [], [], []

    def view(data, target=None):
        while len(buf) % 4:
            buf.append(0)
        off = len(buf); buf.extend(data)
        v = {"buffer": 0, "byteOffset": off, "byteLength": len(data)}
        if target:
            v["target"] = target
        views.append(v)
        return len(views) - 1

    def acc(view_i, comp, count, typ, mn=None, mx=None):
        a = {"bufferView": view_i, "componentType": comp, "count": count, "type": typ}
        if mn: a["min"] = mn; a["max"] = mx
        accessors.append(a)
        return len(accessors) - 1

    mat_index, materials = {}, []
    for name, (r, g, b) in MATERIALS.items():
        mat_index[name] = len(materials)
        materials.append({
            "name": name,
            "pbrMetallicRoughness": {"baseColorFactor": [r, g, b, 1.0],
                                     "metallicFactor": 0.0, "roughnessFactor": 0.85},
        })

    for name, p in mesh.prims.items():
        v, n, j, w, idx = p["v"], p["n"], p["j"], p["w"], p["i"]
        vb = view(struct.pack("<%df" % (len(v) * 3), *[c for q in v for c in q]), 34962)
        nb = view(struct.pack("<%df" % (len(n) * 3), *[c for q in n for c in q]), 34962)
        jb = view(struct.pack("<%dH" % (len(j) * 4), *[c for q in j for c in q]), 34962)
        wb = view(struct.pack("<%df" % (len(w) * 4), *[c for q in w for c in q]), 34962)
        ib = view(struct.pack("<%dI" % len(idx), *idx), 34963)
        mn = [min(q[k] for q in v) for k in range(3)]
        mx = [max(q[k] for q in v) for k in range(3)]
        prims.append({
            "attributes": {
                "POSITION": acc(vb, 5126, len(v), "VEC3", mn, mx),
                "NORMAL": acc(nb, 5126, len(n), "VEC3"),
                "JOINTS_0": acc(jb, 5123, len(j), "VEC4"),
                "WEIGHTS_0": acc(wb, 5126, len(w), "VEC4"),
            },
            "indices": acc(ib, 5125, len(idx), "SCALAR"),
            "material": mat_index[name],
        })

    ibm = []
    for k in range(len(rig.order)):
        M = inv_rigid(rig.globals[k])
        for c in range(4):
            for r in range(4):
                ibm.append(M[r][c])            # glTF wants column-major
    ib_view = view(struct.pack("<%df" % len(ibm), *ibm))
    ibm_acc = acc(ib_view, 5126, len(rig.order), "MAT4")

    nodes = []
    NODE0 = 2                                   # 0 = scene root, 1 = mesh node
    for k, j in enumerate(rig.order):
        t, r = rig.local[k]
        node = {"name": rig.name[j], "translation": [round(c, 6) for c in t],
                "rotation": [round(c, 6) for c in r]}
        kids = [c + NODE0 for c in range(len(rig.order)) if rig.parent_of[c] == k]
        if kids:
            node["children"] = kids
        nodes.append(node)

    roots = [k + NODE0 for k in range(len(rig.order)) if rig.parent_of[k] is None]
    skeleton_root = roots[0]
    gltf = {
        "asset": {"version": "2.0", "generator": "Shinobi Arena tools/build_ninja.py"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"name": "Ninja", "children": [1] + roots}] +
                 [{"name": "Body", "mesh": 0, "skin": 0}] + nodes,
        "meshes": [{"name": "NinjaBody", "primitives": prims}],
        "skins": [{"inverseBindMatrices": ibm_acc,
                   "joints": [k + NODE0 for k in range(len(rig.order))],
                   "skeleton": skeleton_root}],
        "materials": materials,
        "accessors": accessors,
        "bufferViews": views,
        "buffers": [{"byteLength": len(buf)}],
    }

    js = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(js) % 4:
        js += b" "
    while len(buf) % 4:
        buf.append(0)
    out = bytearray()
    out += struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(buf))
    out += struct.pack("<II", len(js), 0x4E4F534A) + js
    out += struct.pack("<II", len(buf), 0x004E4942) + bytes(buf)
    open(path, "wb").write(out)
    return len(out)


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    root = os.path.normpath(os.path.join(here, ".."))
    rig = Rig(os.path.join(root, SRC))
    mesh = build_body(rig)
    size = write_glb(os.path.join(root, DST), rig, mesh)

    tris = sum(len(p["i"]) // 3 for p in mesh.prims.values())
    verts = sum(len(p["v"]) for p in mesh.prims.values())
    print("wrote %s  (%.1f KB)" % (DST, size / 1024.0))
    print("  %d verts, %d tris, %d materials, %d joints"
          % (verts, tris, len(mesh.prims), len(rig.order)))
    print("  hip %.3f  chest %.3f  head %.3f  ankle %.3f"
          % (rig.pos("hips")[1], rig.pos("chest")[1], rig.pos("head")[1], rig.pos("foot.l")[1]))
    top = rig.pos("head")[1] + 0.235
    print("  approx height %.3f m  (~%.1f heads)" % (top, top / 0.235))


if __name__ == "__main__":
    main()

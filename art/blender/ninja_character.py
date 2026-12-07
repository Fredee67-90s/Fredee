"""Builds the Fredee base body, outfit and humanoid rig.

Read docs/reference/character/ before changing any number in here.

Proportions follow section 7: about 6 heads tall, youthful teenage build, slim,
narrow shoulders, no muscle definition, loose clothing so the silhouette is
soft shapes rather than anatomy. Not chibi, not realistic 7.5-8 heads.

Clothing variants, clan features and the customisation system are out of
scope — one character, one outfit, enough to test movement on.
"""

from __future__ import annotations

import math

import bpy
import bmesh
from mathutils import Vector

from ninja_common import (
    box, ellipsoid, join, link, set_material, shade_smooth, tube,
)

# ---------------------------------------------------------------------------
# Proportions. Total height 1.62 m, head 0.265 m -> 6.1 heads.
# ---------------------------------------------------------------------------

H = 1.62

Z_ANKLE = 0.085
Z_KNEE = 0.455
Z_CROTCH = 0.80
Z_HIP = 0.88
Z_WAIST = 0.97
Z_CHEST = 1.18
Z_SHOULDER = 1.255
Z_NECK = 1.30
Z_CHIN = 1.36
Z_HEAD_TOP = 1.625

X_SHOULDER = 0.155
X_HIP = 0.078

Z_ELBOW = 0.995
Z_WRIST = 0.760
Z_FINGERTIP = 0.615

COL = {
    "skin": (0.92, 0.80, 0.70),
    "face": (0.93, 0.82, 0.72),
    "hair": (0.045, 0.040, 0.048),
    "eye_white": (0.96, 0.96, 0.95),
    "eye_dark": (0.11, 0.09, 0.10),
    "brow": (0.09, 0.07, 0.08),
    "shirt": (0.26, 0.24, 0.17),       # dark olive-brown
    "trousers": (0.42, 0.31, 0.24),    # mid-brown
    "sash": (0.33, 0.28, 0.58),        # purple-blue
    "wraps": (0.86, 0.85, 0.80),       # off-white
    "sandals": (0.52, 0.48, 0.42),     # grey-tan
}

# Which bones each part is allowed to be weighted to. Keeping these tight is
# what stops the hair being dragged by a shoulder or the sash by a thigh.
PART_BONES: dict[str, list[str]] = {}


def _register(obj: bpy.types.Object, bones: list[str]) -> bpy.types.Object:
    PART_BONES[obj.name] = bones
    return obj


SPINE = ["Hips", "Spine", "Chest", "UpperChest"]
ARM_L = ["LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand"]
ARM_R = ["RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand"]
LEG_L = ["Hips", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "LeftToes"]
LEG_R = ["Hips", "RightUpperLeg", "RightLowerLeg", "RightFoot", "RightToes"]
HEADB = ["Head"]


# ---------------------------------------------------------------------------
# Head
# ---------------------------------------------------------------------------

Z_EYE = 1.470
Z_BROW = 1.498
Z_MOUTH = 1.407
Z_HAIRLINE = 1.516      # where the fringe stops, just over the brows


def build_head() -> list[bpy.types.Object]:
    parts: list[bpy.types.Object] = []

    # Cranium down to a soft jaw and a slightly pointed chin. The lower rings
    # sit slightly forward so the jaw reads youthful rather than heavy.
    profile = [
        (1.364, 0.038, 0.046, -0.016),
        (1.390, 0.056, 0.070, -0.012),
        (1.418, 0.072, 0.088, -0.006),
        (1.450, 0.080, 0.096, -0.002),
        (1.482, 0.083, 0.100, 0.0),
        (1.520, 0.082, 0.098, 0.004),
        (1.560, 0.075, 0.090, 0.008),
        (1.598, 0.056, 0.067, 0.010),
        (1.622, 0.020, 0.024, 0.010),
    ]
    head = tube(
        "head",
        [Vector((0.0, y, z)) for z, _rx, _ry, y in profile],
        [(rx, ry) for _z, rx, ry, _y in profile],
        segments=22,
    )
    set_material(head, "face", COL["face"])
    shade_smooth(head)
    parts.append(_register(head, HEADB))

    parts.extend(build_hair())
    parts.extend(build_face_features())
    return parts


def build_hair() -> list[bpy.types.Object]:
    """One solid geometry mass with a spiky silhouette.

    Not strand cards, not alpha planes: a sculpted chunk, flat black with
    barely any highlight, as section 7 asks for.

    Built as three things that do different jobs. A smooth cap that wraps the
    back and sides of the skull and is cut away at the front. A ring of long
    spikes sweeping up and back off the crown, which is what gives the
    silhouette. And a short row of locks hanging over the forehead, stopping
    above the brows.

    The locks matter more than they sound. An earlier version cut a sawtooth
    into the bottom edge of the cap instead, and the result read as a bowl cut
    with a zigzag hem rather than as hair: the teeth all pointed straight down,
    the same length, evenly spaced. Separate locks of different lengths, each
    bowed forward off the skull, read as hair falling.
    """
    pieces: list[bpy.types.Object] = []

    # Enough rings to follow the skull. With only a handful the wall between
    # them is straight, and a straight wall around a head is a crash helmet:
    # the bottom third was one unbroken cylinder and read as moulded plastic.
    # The nape ring tucks back in so the mass ends rather than being sawn off.
    cap_profile = [
        (1.420, 0.080, 0.094),
        (1.446, 0.086, 0.100),
        (1.474, 0.088, 0.103),
        (1.504, 0.088, 0.103),
        (1.534, 0.086, 0.100),
        (1.564, 0.079, 0.092),
        (1.594, 0.064, 0.074),
        (1.618, 0.040, 0.046),
        (1.640, 0.013, 0.015),
    ]
    cap = tube(
        "hair_cap",
        [Vector((0.0, 0.008, z)) for z, _a, _b in cap_profile],
        [(rx, ry) for _z, rx, ry in cap_profile],
        segments=28,
        cap_start=False,
    )
    # The fringe hangs just over this edge, so the edge itself must sit low.
    # Lifted clear of the brows it becomes a visible brim with a bare
    # forehead above it, which is the one thing a fringe is there to prevent.
    _shape_hairline(cap, bottom_z=1.420, front_z=Z_HAIRLINE - 0.004,
                    side_z=1.458)
    # Just enough to stop it reading as a moulded helmet, far less than the
    # amount that turned the whole mass into noise.
    _jag(cap, amount=0.003)
    set_material(cap, "hair", COL["hair"])
    shade_smooth(cap)
    pieces.append(_register(cap, HEADB))

    locks: list[bpy.types.Object] = []

    # Crown spikes. `a` is measured from dead ahead, which is -Y: the
    # character is modelled facing Blender's forward.
    for i in range(13):
        a = (i / 13.0) * math.tau + 0.24
        back = max(0.0, math.cos(a))          # 1 behind, 0 in front
        k = ((i * 5) % 7) / 6.0
        # Swept, not radial. Spikes of one length pointing straight out make a
        # sea urchin; the silhouette wants most of the mass travelling back.
        length = 0.040 + 0.072 * (0.30 + 0.70 * back) * (0.45 + 0.55 * k)
        ring_z = 1.560 + 0.026 * math.cos(a * 2.0 + 0.5)
        # Based outside the cap, not on it. Started flush and angled shallow,
        # a spike lies along the dome and reads as a ridge moulded into a
        # helmet rather than as a lock standing off the head.
        base = Vector((
            math.sin(a) * 0.082,
            -math.cos(a) * 0.096 + 0.008,
            ring_z,
        ))
        direction = Vector((
            math.sin(a) * (0.40 + 0.20 * k),
            -math.cos(a) * (0.20 + 0.16 * k) + 0.58,   # swept back
            0.80 + 0.24 * k,
        )).normalized()
        tip = base + direction * length
        locks.append(_lock(f"hair_spike_{i}", base, tip,
                           width=0.017 + 0.008 * k,
                           thickness=0.012 + 0.005 * k,
                           bow=Vector((0.0, 0.008, 0.008))))

    # Fringe. Seven locks across the forehead, bowed forward off the skull,
    # tips stopping at the hairline so the eyes stay clear.
    for i in range(7):
        t = i / 6.0
        a = math.radians(-78.0 + 156.0 * t)
        k = ((i * 3) % 4) / 3.0
        drop = 0.060 + 0.034 * k - 0.016 * abs(t - 0.5) * 2.0
        base = Vector((
            math.sin(a) * 0.078,
            -math.cos(a) * 0.094 + 0.008,
            1.580 + 0.010 * k,
        ))
        # Hanging, not pointing. The tip stays close to the skull in plan and
        # most of the travel is downward, or the fringe aims at the camera.
        tip = Vector((
            math.sin(a) * 0.086,
            -math.cos(a) * 0.104 + 0.008,
            max(Z_HAIRLINE - 0.034, base.z - drop - 0.030),
        ))
        locks.append(_lock(f"hair_fringe_{i}", base, tip,
                           width=0.013 + 0.006 * k,
                           thickness=0.009,
                           bow=Vector((math.sin(a) * 0.004,
                                       -math.cos(a) * 0.007,
                                       0.002))))

    # Side locks in front of the ears, and a few at the nape.
    for side, sx in (("l", -1.0), ("r", 1.0)):
        locks.append(_lock(
            f"hair_side_{side}",
            Vector((sx * 0.086, -0.026, 1.542)),
            Vector((sx * 0.094, -0.052, 1.436)),
            width=0.020, thickness=0.013,
            bow=Vector((sx * 0.006, -0.008, 0.0)),
        ))
        for j, (y, z0, z1) in enumerate(((0.060, 1.472, 1.408),
                                         (0.080, 1.458, 1.412))):
            locks.append(_lock(
                f"hair_nape_{side}_{j}",
                Vector((sx * (0.054 - 0.018 * j), y, z0)),
                Vector((sx * (0.046 - 0.016 * j), y + 0.016, z1)),
                width=0.022, thickness=0.014,
                bow=Vector((0.0, 0.006, 0.0)),
            ))

    for s in locks:
        set_material(s, "hair", COL["hair"])
        shade_smooth(s)
        pieces.append(_register(s, HEADB))
    return pieces


def _lock(name: str, base: Vector, tip: Vector, width: float,
          thickness: float, bow: Vector | None = None) -> bpy.types.Object:
    """A tapered lock of hair: wider than it is thick, bowed, ending in a point.

    `width` is across the lock and `thickness` through it, so a lock reads as
    a flattened chunk rather than a round spike. `bow` displaces the midpoint,
    which is what keeps a lock from looking like a drawn line.
    """
    axis = tip - base
    mid = base.lerp(tip, 0.52) + (bow or Vector((0.0, 0.0, 0.0)))
    return tube(
        name,
        [base - axis * 0.22, base, mid, tip],
        [(width * 0.72, thickness * 0.72),
         (width, thickness),
         (width * 0.60, thickness * 0.64),
         (0.0024, 0.0024)],
        segments=7,
    )


def _spike(name: str, base: Vector, direction: Vector, length: float,
           radius: float) -> bpy.types.Object:
    return _spike_to(name, base, base + direction * length, radius)


def _spike_to(name: str, base: Vector, tip: Vector,
              radius: float) -> bpy.types.Object:
    axis = (tip - base)
    return tube(
        name,
        [base - axis * 0.25, base + axis * 0.40, tip],
        [(radius, radius), (radius * 0.52, radius * 0.52), (0.0022, 0.0022)],
        segments=5,
    )


def _shape_hairline(obj: bpy.types.Object, bottom_z: float,
                    front_z: float, side_z: float) -> None:
    """Lift the hair's bottom edge by how far round the head it is.

    The cap is built as a plain dome, so its bottom edge is a flat ring. Left
    flat it comes down to jaw level the whole way round, past the ear, and the
    result is unmistakably a crash helmet with a chin guard.

    Hair does not do that. It is lowest at the nape, rises in front of the ear
    and is cut away entirely at the forehead for the fringe to hang over. So
    the edge is lifted to `front_z` dead ahead, `side_z` at the ears, and left
    where it is at the back.
    """
    band = 0.090
    for v in obj.data.vertices:
        if v.co.z > bottom_z + band:
            continue
        # 0 is dead ahead, pi is the back of the head.
        t = abs(math.atan2(v.co.x, -(v.co.y - 0.008))) / math.pi
        if t < 0.5:
            u = t / 0.5
            target = front_z + (side_z - front_z) * (u * u * (3.0 - 2.0 * u))
        else:
            u = (t - 0.5) / 0.5
            target = side_z + (bottom_z - side_z) * (u * u * (3.0 - 2.0 * u))
        depth = min(1.0, (bottom_z + band - v.co.z) / band)
        v.co.z += (target - bottom_z) * depth


def _jag(obj: bpy.types.Object, amount: float) -> None:
    """Push verts out along their own radius by a deterministic pattern, so the
    hair mass reads as cut chunks rather than a smooth helmet."""
    mesh = obj.data
    for i, v in enumerate(mesh.vertices):
        radial = Vector((v.co.x, v.co.y - 0.008, 0.0))
        if radial.length < 1e-5:
            continue
        k = ((i * 13) % 9) / 8.0
        v.co += radial.normalized() * (amount * (0.2 + k))
        v.co.z += amount * 0.35 * (((i * 5) % 4) / 3.0 - 0.5)


def build_face_features() -> list[bpy.types.Object]:
    parts: list[bpy.types.Object] = []

    for side, sx in (("l", -1.0), ("r", 1.0)):
        # Almond sclera: an ellipsoid squashed flat and pinched at the corners.
        # Set shallow in the face. At the eye's distance off the centre line
        # the skull has already curved back to about y -0.084, so a sclera any
        # further forward stops being an eye in a socket and becomes a bead
        # glued to the face.
        centre = Vector((sx * 0.0445, -0.075, Z_EYE))
        sclera = ellipsoid(f"eye_white_{side}", centre,
                           Vector((0.029, 0.013, 0.0145)),
                           segments=18, rings=12)
        _almond(sclera, centre, half_width=0.029)
        set_material(sclera, "eye_white", COL["eye_white"])
        shade_smooth(sclera)
        parts.append(_register(sclera, HEADB))

        # The iris nearly fills the opening, and it is a flat lens rather than
        # a ball. A round iris set into a round sclera buries its own rim: the
        # sclera surface curves forward faster than the iris does, so only the
        # very middle of the iris shows and the eye reads as a dark slit.
        # Flat and sitting proud of the white avoids that entirely.
        iris = ellipsoid(f"eye_dark_{side}",
                         Vector((sx * 0.0445, -0.0885, Z_EYE - 0.0008)),
                         Vector((0.0132, 0.0026, 0.0126)),
                         segments=14, rings=10)
        set_material(iris, "eye_dark", COL["eye_dark"])
        shade_smooth(iris)
        parts.append(_register(iris, HEADB))

        # Dark upper lash line, following the top of the eye.
        lash = tube(
            f"eye_lash_{side}",
            [Vector((sx * 0.018, -0.082, Z_EYE + 0.008)),
             Vector((sx * 0.044, -0.090, Z_EYE + 0.0140)),
             Vector((sx * 0.070, -0.082, Z_EYE + 0.007))],
            [(0.0030, 0.0038), (0.0038, 0.0046), (0.0026, 0.0032)],
            segments=6,
        )
        set_material(lash, "eye_dark", COL["eye_dark"])
        shade_smooth(lash)
        parts.append(_register(lash, HEADB))

        # Thin dark arc, separate geometry from the hair.
        brow = tube(
            f"brow_{side}",
            [Vector((sx * 0.020, -0.082, Z_BROW - 0.003)),
             Vector((sx * 0.046, -0.088, Z_BROW + 0.004)),
             Vector((sx * 0.072, -0.079, Z_BROW - 0.002))],
            [(0.0030, 0.0042), (0.0036, 0.0048), (0.0026, 0.0036)],
            segments=6,
        )
        set_material(brow, "brow", COL["brow"])
        shade_smooth(brow)
        parts.append(_register(brow, HEADB))

        ear = ellipsoid(f"ear_{side}", Vector((sx * 0.082, 0.002, 1.462)),
                        Vector((0.009, 0.017, 0.026)), segments=10, rings=8)
        set_material(ear, "face", COL["face"])
        shade_smooth(ear)
        parts.append(_register(ear, HEADB))

    # Minimal nose. Almost invisible front-on — just a hint — but a proper
    # bridge in profile. The geometry exists; it simply is not shaded from the
    # front, which the nearly flat face ramp takes care of.
    nose = tube(
        "nose",
        [Vector((0.0, -0.084, Z_EYE + 0.012)),
         Vector((0.0, -0.095, 1.455)),
         Vector((0.0, -0.101, 1.437)),
         Vector((0.0, -0.092, 1.429))],
        [(0.005, 0.004), (0.008, 0.008), (0.011, 0.009), (0.009, 0.006)],
        segments=8,
    )
    set_material(nose, "face", COL["face"])
    shade_smooth(nose)
    parts.append(_register(nose, HEADB))

    mouth = tube(
        "mouth",
        [Vector((-0.014, -0.084, Z_MOUTH)),
         Vector((0.0, -0.089, Z_MOUTH)),
         Vector((0.014, -0.084, Z_MOUTH))],
        [(0.0022, 0.0022), (0.0026, 0.0026), (0.0022, 0.0022)],
        segments=5,
    )
    set_material(mouth, "brow", COL["brow"])
    shade_smooth(mouth)
    parts.append(_register(mouth, HEADB))

    return parts


def _almond(obj: bpy.types.Object, centre: Vector, half_width: float) -> None:
    """Pinch an ellipsoid toward its corners so it reads almond, not round."""
    for v in obj.data.vertices:
        local = v.co - centre
        t = min(abs(local.x) / half_width, 1.0)
        v.co.z = centre.z + local.z * (1.0 - 0.80 * t * t)


# ---------------------------------------------------------------------------
# Body
# ---------------------------------------------------------------------------

def build_body() -> list[bpy.types.Object]:
    parts: list[bpy.types.Object] = []

    neck = tube(
        "neck",
        [Vector((0.0, 0.004, 1.250)), Vector((0.0, 0.006, 1.300)),
         Vector((0.0, 0.006, 1.372))],
        [(0.054, 0.056), (0.045, 0.045), (0.039, 0.039)],
        segments=12,
    )
    set_material(neck, "skin", COL["skin"])
    shade_smooth(neck)
    parts.append(_register(neck, ["Neck", "Head", "UpperChest"]))

    torso_profile = [
        (Z_HIP - 0.04, 0.116, 0.088),
        (Z_WAIST, 0.106, 0.080),
        (Z_CHEST - 0.05, 0.126, 0.088),
        (Z_CHEST, 0.134, 0.092),
        (Z_SHOULDER - 0.01, 0.140, 0.090),
        (Z_NECK, 0.092, 0.068),
    ]
    torso = tube(
        "torso",
        [Vector((0.0, 0.0, z)) for z, _a, _b in torso_profile],
        [(rx, ry) for _z, rx, ry in torso_profile],
        segments=18,
    )
    set_material(torso, "skin", COL["skin"])
    shade_smooth(torso)
    parts.append(_register(torso, SPINE + ["Neck"]))

    # Seat, so the trousers and the hips do not read as a diaper where two
    # separate leg tubes overlap at the centre line.
    seat = tube(
        "seat",
        [Vector((0.0, 0.0, 0.960)), Vector((0.0, 0.0, 0.900)),
         Vector((0.0, 0.0, 0.845)), Vector((0.0, 0.0, 0.800)),
         Vector((0.0, 0.0, 0.776))],
        [(0.102, 0.080), (0.108, 0.084), (0.114, 0.086),
         (0.112, 0.078), (0.086, 0.058)],
        segments=16,
    )
    # Coloured as the trousers, not as skin: it sits under them, and if it
    # ever pokes through at an extreme hip angle brown is the right answer.
    set_material(seat, "trousers", COL["trousers"])
    shade_smooth(seat)
    parts.append(_register(seat, ["Hips", "LeftUpperLeg", "RightUpperLeg"]))

    for side, sx, bones in (("l", -1.0, ARM_L), ("r", 1.0, ARM_R)):
        arm = tube(
            f"arm_{side}",
            [Vector((sx * X_SHOULDER, 0.0, Z_SHOULDER + 0.02)),
             Vector((sx * (X_SHOULDER + 0.008), 0.0, Z_ELBOW + 0.08)),
             Vector((sx * (X_SHOULDER + 0.010), 0.0, Z_ELBOW)),
             Vector((sx * (X_SHOULDER + 0.008), 0.0, Z_WRIST + 0.06)),
             Vector((sx * (X_SHOULDER + 0.004), 0.0, Z_WRIST))],
            [(0.050, 0.050), (0.040, 0.040), (0.034, 0.034),
             (0.029, 0.029), (0.025, 0.025)],
            segments=12,
        )
        set_material(arm, "skin", COL["skin"])
        shade_smooth(arm)
        parts.append(_register(arm, bones))

        # Hands open and flat, trailing — the naruto run pose needs a paddle,
        # not a fist. A paddle, though, not a spike: the first version was one
        # tube tapering to a point, which at arm's length in profile read as
        # a blade on the end of the wrist. Palm, four fingers and a thumb is
        # barely more geometry and reads as a hand from any angle.
        hand_bones = [bones[-1], bones[-2]]
        wrist_x = sx * (X_SHOULDER + 0.004)
        knuckle_z = Z_WRIST - 0.078

        palm = tube(
            f"palm_{side}",
            [Vector((wrist_x, 0.0, Z_WRIST + 0.006)),
             Vector((wrist_x, -0.004, Z_WRIST - 0.028)),
             Vector((wrist_x, -0.008, Z_WRIST - 0.058)),
             Vector((wrist_x, -0.010, knuckle_z))],
            [(0.023, 0.018), (0.030, 0.018), (0.032, 0.016), (0.031, 0.014)],
            segments=10,
        )
        set_material(palm, "skin", COL["skin"])
        shade_smooth(palm)
        parts.append(_register(palm, hand_bones))

        # Index to little, middle longest, fanning very slightly outward and
        # curling forward: a dead straight splay reads as a rake.
        for i, length in enumerate((0.050, 0.056, 0.051, 0.041)):
            off = (i - 1.5) * 0.0168
            base = Vector((wrist_x + sx * off, -0.010, knuckle_z + 0.004))
            tip = Vector((wrist_x + sx * (off * 1.18),
                          -0.016,
                          knuckle_z + 0.004 - length))
            mid = base.lerp(tip, 0.5) + Vector((0.0, -0.005, 0.0))
            finger = tube(
                f"finger_{side}_{i}",
                [base, mid, tip],
                [(0.0088, 0.0076), (0.0080, 0.0070), (0.0058, 0.0052)],
                segments=6,
            )
            set_material(finger, "skin", COL["skin"])
            shade_smooth(finger)
            parts.append(_register(finger, hand_bones))

        thumb = tube(
            f"thumb_{side}",
            [Vector((wrist_x - sx * 0.020, -0.006, Z_WRIST - 0.026)),
             Vector((wrist_x - sx * 0.032, -0.016, Z_WRIST - 0.050)),
             Vector((wrist_x - sx * 0.038, -0.026, Z_WRIST - 0.070))],
            [(0.0105, 0.0095), (0.0092, 0.0084), (0.0062, 0.0058)],
            segments=6,
        )
        set_material(thumb, "skin", COL["skin"])
        shade_smooth(thumb)
        parts.append(_register(thumb, hand_bones))

        leg_bones = LEG_L if sx < 0 else LEG_R
        leg = tube(
            f"leg_{side}",
            [Vector((sx * X_HIP, 0.0, 0.900)),
             Vector((sx * X_HIP, 0.0, Z_KNEE + 0.17)),
             Vector((sx * (X_HIP + 0.002), 0.0, Z_KNEE)),
             Vector((sx * X_HIP, 0.004, Z_KNEE - 0.15)),
             Vector((sx * X_HIP, 0.006, 0.120)),
             Vector((sx * X_HIP, 0.008, Z_ANKLE))],
            [(0.066, 0.068), (0.058, 0.060), (0.050, 0.052),
             (0.047, 0.049), (0.035, 0.037), (0.031, 0.033)],
            segments=12,
        )
        set_material(leg, "skin", COL["skin"])
        shade_smooth(leg)
        parts.append(_register(leg, leg_bones))

        # Foot reaching the ground at the heel as well as the ball, so the
        # sandal is not a plank floating under an ankle.
        foot = tube(
            f"foot_{side}",
            [Vector((sx * X_HIP, 0.020, 0.062)),
             Vector((sx * X_HIP, 0.004, 0.038)),
             Vector((sx * X_HIP, -0.040, 0.030)),
             Vector((sx * X_HIP, -0.098, 0.028)),
             Vector((sx * X_HIP, -0.138, 0.026))],
            [(0.030, 0.024), (0.036, 0.022), (0.040, 0.019),
             (0.037, 0.015), (0.026, 0.012)],
            segments=10,
        )
        set_material(foot, "skin", COL["skin"])
        shade_smooth(foot)
        parts.append(_register(foot, [leg_bones[-2], leg_bones[-1]]))

    return parts


# ---------------------------------------------------------------------------
# Outfit
# ---------------------------------------------------------------------------

def build_outfit() -> list[bpy.types.Object]:
    parts: list[bpy.types.Object] = []

    # Loose v-neck short-sleeve shirt, dark olive-brown. The hem hangs past
    # the waist and the sash is tied over it. Cutting the hem above the sash
    # instead leaves a band of bare torso between the two that no amount of
    # tuning elsewhere will hide.
    shirt_profile = [
        (0.858, 0.151, 0.113),
        (0.898, 0.149, 0.111),
        (0.934, 0.146, 0.108),
        (0.962, 0.144, 0.106),
        (0.980, 0.144, 0.106),
        (Z_WAIST + 0.05, 0.142, 0.104),
        (Z_CHEST - 0.04, 0.149, 0.108),
        (Z_CHEST + 0.02, 0.156, 0.110),
        (Z_SHOULDER + 0.005, 0.158, 0.104),
        (1.300, 0.098, 0.076),
    ]
    shirt = tube(
        "shirt",
        [Vector((0.0, 0.0, z)) for z, _a, _b in shirt_profile],
        [(rx, ry) for _z, rx, ry in shirt_profile],
        segments=22,
        cap_start=False,
        cap_end=False,
    )
    _cut_v_neck(shirt, collar_z=1.300, depth=0.108, half_angle=math.radians(50.0))
    set_material(shirt, "shirt", COL["shirt"])
    shade_smooth(shirt)
    parts.append(_register(shirt, SPINE + ["Neck", "LeftShoulder", "RightShoulder"]))

    for side, sx, bones in (("l", -1.0, ARM_L), ("r", 1.0, ARM_R)):
        # The sleeve runs down the arm, not out from the shoulder. Built
        # mostly sideways it ended in a large ring facing outward, which
        # rendered as a stiff pointed flap standing proud of each shoulder.
        sleeve = tube(
            f"sleeve_{side}",
            [Vector((sx * 0.095, 0.0, Z_SHOULDER + 0.030)),
             Vector((sx * 0.140, 0.0, Z_SHOULDER + 0.006)),
             Vector((sx * 0.158, 0.0, Z_SHOULDER - 0.075)),
             Vector((sx * 0.164, 0.0, Z_ELBOW + 0.085)),
             Vector((sx * 0.166, 0.0, Z_ELBOW + 0.050))],
            [(0.068, 0.076), (0.074, 0.078), (0.068, 0.070),
             (0.060, 0.062), (0.057, 0.059)],
            segments=14,
            cap_start=False,
            cap_end=False,
        )
        set_material(sleeve, "shirt", COL["shirt"])
        shade_smooth(sleeve)
        parts.append(_register(sleeve, [bones[0], bones[1], "UpperChest"]))

        leg_bones = LEG_L if sx < 0 else LEG_R
        # Loose tapered trousers gathered at the calf.
        trouser = tube(
            f"trouser_{side}",
            [Vector((sx * 0.056, 0.0, 0.962)),
             Vector((sx * 0.062, 0.0, 0.900)),
             Vector((sx * 0.070, 0.0, 0.840)),
             Vector((sx * 0.076, 0.0, Z_CROTCH - 0.03)),
             Vector((sx * 0.080, 0.0, Z_KNEE + 0.17)),
             Vector((sx * 0.080, 0.0, Z_KNEE)),
             Vector((sx * 0.080, 0.004, 0.340)),
             Vector((sx * 0.080, 0.006, 0.282)),
             Vector((sx * 0.080, 0.006, 0.262))],
            # About 2cm of slack over the leg. The first pass carried 4cm,
            # which is not loose trousers, it is a pair of balloons.
            [(0.086, 0.080), (0.086, 0.080), (0.086, 0.082), (0.084, 0.082),
             (0.078, 0.078), (0.072, 0.072), (0.065, 0.065),
             (0.050, 0.050), (0.047, 0.047)],
            segments=14,
            cap_start=False,
            cap_end=False,
        )
        set_material(trouser, "trousers", COL["trousers"])
        shade_smooth(trouser)
        parts.append(_register(trouser, leg_bones))

        # Off-white shin wraps, calf to ankle.
        wrap = tube(
            f"wrap_{side}",
            [Vector((sx * X_HIP, 0.005, 0.272)),
             Vector((sx * X_HIP, 0.006, 0.210)),
             Vector((sx * X_HIP, 0.007, 0.130)),
             Vector((sx * X_HIP, 0.008, 0.078))],
            [(0.050, 0.052), (0.043, 0.045), (0.038, 0.040), (0.035, 0.037)],
            segments=12,
            cap_start=False,
            cap_end=False,
        )
        set_material(wrap, "wraps", COL["wraps"])
        shade_smooth(wrap)
        parts.append(_register(wrap, [leg_bones[2], leg_bones[3]]))

        # Open-toe sandals: a thin sole that follows the foot, and two straps.
        # Nothing over the toes.
        sole = tube(
            f"sole_{side}",
            [Vector((sx * X_HIP, 0.034, 0.009)),
             Vector((sx * X_HIP, -0.020, 0.008)),
             Vector((sx * X_HIP, -0.100, 0.008)),
             Vector((sx * X_HIP, -0.152, 0.009))],
            [(0.036, 0.009), (0.044, 0.009), (0.040, 0.009), (0.026, 0.008)],
            segments=10,
        )
        set_material(sole, "sandals", COL["sandals"])
        shade_smooth(sole)
        parts.append(_register(sole, [leg_bones[3], leg_bones[4]]))

        for i, (yy, zz, w, h) in enumerate(
                ((-0.104, 0.026, 0.038, 0.020), (-0.046, 0.044, 0.042, 0.024))):
            strap = tube(
                f"strap_{side}_{i}",
                [Vector((sx * X_HIP - w, yy, zz - 0.006)),
                 Vector((sx * X_HIP, yy, zz + h * 0.5)),
                 Vector((sx * X_HIP + w, yy, zz - 0.006))],
                [(0.008, 0.009), (0.010, 0.010), (0.008, 0.009)],
                segments=6,
            )
            set_material(strap, "sandals", COL["sandals"])
            shade_smooth(strap)
            parts.append(_register(strap, [leg_bones[3], leg_bones[4]]))

    # Purple-blue sash tied at the waist, below the shirt hem.
    sash = tube(
        "sash",
        [Vector((0.0, 0.0, 0.966)), Vector((0.0, 0.0, 0.932)),
         Vector((0.0, 0.0, 0.900))],
        [(0.152, 0.114), (0.158, 0.119), (0.151, 0.113)],
        segments=20,
        cap_start=False,
        cap_end=False,
    )
    set_material(sash, "sash", COL["sash"])
    shade_smooth(sash)
    parts.append(_register(sash, ["Hips", "Spine"]))

    # On the hip. Sitting forward of it, the knot reads from the front as a
    # lump in the middle of the character, which is not what anyone wants.
    knot = ellipsoid("sash_knot", Vector((-0.146, -0.040, 0.930)),
                     Vector((0.026, 0.023, 0.025)), segments=10, rings=8)
    set_material(knot, "sash", COL["sash"])
    shade_smooth(knot)
    parts.append(_register(knot, ["Hips", "Spine"]))

    tail = tube(
        "sash_tail",
        [Vector((-0.150, -0.040, 0.912)),
         Vector((-0.157, -0.034, 0.830)),
         Vector((-0.160, -0.026, 0.756))],
        [(0.019, 0.010), (0.016, 0.008), (0.010, 0.006)],
        segments=8,
    )
    set_material(tail, "sash", COL["sash"])
    shade_smooth(tail)
    parts.append(_register(tail, ["Hips", "Spine"]))

    return parts


def _cut_v_neck(obj: bpy.types.Object, collar_z: float, depth: float,
                half_angle: float) -> None:
    """Pull the front of the collar ring down into a V.

    Done by moving vertices rather than by a boolean, so the collar stays a
    clean quad loop that deforms without tearing when the spine pitches to 60
    degrees for the naruto run.
    """
    for v in obj.data.vertices:
        if v.co.z < collar_z - 0.05:
            continue
        angle = math.atan2(v.co.x, -v.co.y)   # 0 is dead ahead
        t = 1.0 - min(abs(angle) / half_angle, 1.0)
        reach = (v.co.z - (collar_z - 0.05)) / 0.05
        v.co.z -= depth * (t ** 1.4) * reach


# ---------------------------------------------------------------------------
# Rig
# ---------------------------------------------------------------------------

# Godot's SkeletonProfileHumanoid bone names, so retargeting and the humanoid
# profile work without a mapping table.
BONES: list[tuple[str, str | None, Vector, Vector]] = [
    ("Hips", None, Vector((0.0, 0.0, Z_HIP)), Vector((0.0, 0.0, 0.96))),
    ("Spine", "Hips", Vector((0.0, 0.0, 0.96)), Vector((0.0, 0.0, 1.06))),
    ("Chest", "Spine", Vector((0.0, 0.0, 1.06)), Vector((0.0, 0.0, 1.16))),
    ("UpperChest", "Chest", Vector((0.0, 0.0, 1.16)), Vector((0.0, 0.0, 1.27))),
    ("Neck", "UpperChest", Vector((0.0, 0.0, 1.27)), Vector((0.0, 0.004, 1.355))),
    ("Head", "Neck", Vector((0.0, 0.004, 1.355)), Vector((0.0, 0.004, 1.60))),

    ("LeftShoulder", "UpperChest", Vector((-0.040, 0.0, 1.245)),
     Vector((-X_SHOULDER, 0.0, Z_SHOULDER))),
    ("LeftUpperArm", "LeftShoulder", Vector((-X_SHOULDER, 0.0, Z_SHOULDER)),
     Vector((-0.165, 0.0, Z_ELBOW))),
    ("LeftLowerArm", "LeftUpperArm", Vector((-0.165, 0.0, Z_ELBOW)),
     Vector((-0.159, 0.0, Z_WRIST))),
    ("LeftHand", "LeftLowerArm", Vector((-0.159, 0.0, Z_WRIST)),
     Vector((-0.155, -0.006, Z_FINGERTIP))),

    ("RightShoulder", "UpperChest", Vector((0.040, 0.0, 1.245)),
     Vector((X_SHOULDER, 0.0, Z_SHOULDER))),
    ("RightUpperArm", "RightShoulder", Vector((X_SHOULDER, 0.0, Z_SHOULDER)),
     Vector((0.165, 0.0, Z_ELBOW))),
    ("RightLowerArm", "RightUpperArm", Vector((0.165, 0.0, Z_ELBOW)),
     Vector((0.159, 0.0, Z_WRIST))),
    ("RightHand", "RightLowerArm", Vector((0.159, 0.0, Z_WRIST)),
     Vector((0.155, -0.006, Z_FINGERTIP))),

    ("LeftUpperLeg", "Hips", Vector((-X_HIP, 0.0, Z_HIP)),
     Vector((-X_HIP - 0.002, 0.0, Z_KNEE))),
    ("LeftLowerLeg", "LeftUpperLeg", Vector((-X_HIP - 0.002, 0.0, Z_KNEE)),
     Vector((-X_HIP, 0.006, Z_ANKLE))),
    ("LeftFoot", "LeftLowerLeg", Vector((-X_HIP, 0.006, Z_ANKLE)),
     Vector((-X_HIP, -0.075, 0.022))),
    ("LeftToes", "LeftFoot", Vector((-X_HIP, -0.075, 0.022)),
     Vector((-X_HIP, -0.135, 0.016))),

    ("RightUpperLeg", "Hips", Vector((X_HIP, 0.0, Z_HIP)),
     Vector((X_HIP + 0.002, 0.0, Z_KNEE))),
    ("RightLowerLeg", "RightUpperLeg", Vector((X_HIP + 0.002, 0.0, Z_KNEE)),
     Vector((X_HIP, 0.006, Z_ANKLE))),
    ("RightFoot", "RightLowerLeg", Vector((X_HIP, 0.006, Z_ANKLE)),
     Vector((X_HIP, -0.075, 0.022))),
    ("RightToes", "RightFoot", Vector((X_HIP, -0.075, 0.022)),
     Vector((X_HIP, -0.135, 0.016))),
]


def build_armature() -> bpy.types.Object:
    data = bpy.data.armatures.new("Armature")
    arm = link(bpy.data.objects.new("Armature", data))
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")

    created: dict[str, bpy.types.EditBone] = {}
    for name, parent, head, tail in BONES:
        eb = data.edit_bones.new(name)
        eb.head = head
        eb.tail = tail
        eb.roll = 0.0
        if parent:
            eb.parent = created[parent]
            eb.use_connect = (eb.head - created[parent].tail).length < 1e-5
        created[name] = eb

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


# ---------------------------------------------------------------------------
# Weighting
# ---------------------------------------------------------------------------

def _distance_to_bone(point: Vector, head: Vector, tail: Vector) -> float:
    axis = tail - head
    length_sq = axis.length_squared
    if length_sq < 1e-9:
        return (point - head).length
    t = max(0.0, min(1.0, (point - head).dot(axis) / length_sq))
    return (point - (head + axis * t)).length


def weight_part(obj: bpy.types.Object, arm: bpy.types.Object,
                bone_names: list[str], smooth_passes: int = 6) -> None:
    """Nearest-two-bones weighting with a smoothing pass.

    Deliberately not heat-diffusion automatic weights: these meshes are a pile
    of separate tubes, and automatic weights either fail on them or bleed
    between parts. Restricting the candidate bones per part and then smoothing
    is what keeps the loose trouser legs and the shirt hem from pinching at the
    extremes of the naruto-run spine pitch and the double-jump roll — the three
    stress cases section 7 calls out.
    """
    segments = []
    for name in bone_names:
        bone = arm.data.bones[name]
        segments.append((name, bone.head_local.copy(), bone.tail_local.copy()))

    groups = {name: obj.vertex_groups.new(name=name) for name, _h, _t in segments}
    weights: list[dict[str, float]] = []

    for v in obj.data.vertices:
        distances = [
            (max(_distance_to_bone(v.co, h, t), 1e-4), name)
            for name, h, t in segments
        ]
        distances.sort()
        near = distances[:2] if len(distances) > 1 else distances
        inv = [(1.0 / (d ** 2.4), name) for d, name in near]
        total = sum(w for w, _n in inv)
        weights.append({name: w / total for w, name in inv})

    for _ in range(smooth_passes):
        weights = _smooth_weights(obj, weights)

    for i, wmap in enumerate(weights):
        for name, w in wmap.items():
            if w > 0.0015:
                groups[name].add([i], w, "REPLACE")


def _smooth_weights(obj: bpy.types.Object,
                    weights: list[dict[str, float]]) -> list[dict[str, float]]:
    neighbours: list[list[int]] = [[] for _ in obj.data.vertices]
    for edge in obj.data.edges:
        a, b = edge.vertices
        neighbours[a].append(b)
        neighbours[b].append(a)

    out: list[dict[str, float]] = []
    for i, wmap in enumerate(weights):
        acc: dict[str, float] = {k: v * 1.4 for k, v in wmap.items()}
        for j in neighbours[i]:
            for k, v in weights[j].items():
                acc[k] = acc.get(k, 0.0) + v
        total = sum(acc.values()) or 1.0
        out.append({k: v / total for k, v in acc.items()})
    return out


# ---------------------------------------------------------------------------
# Assembly
# ---------------------------------------------------------------------------

def build() -> tuple[bpy.types.Object, bpy.types.Object]:
    arm = build_armature()

    parts = build_head() + build_body() + build_outfit()
    for part in parts:
        weight_part(part, arm, PART_BONES[part.name])

    body = join(parts, "Ninja")
    body.parent = arm
    modifier = body.modifiers.new("Armature", "ARMATURE")
    modifier.object = arm

    # Scale applied, transforms cleared, armature at origin facing -Y
    # (which the glTF exporter turns into -Z, Godot's forward).
    for obj in (arm, body):
        obj.location = Vector()
        obj.rotation_euler = (0.0, 0.0, 0.0)
        obj.scale = Vector((1.0, 1.0, 1.0))

    bpy.context.view_layer.objects.active = arm
    return arm, body

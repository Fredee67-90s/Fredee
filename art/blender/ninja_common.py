"""Shared helpers for building the Fredee base character in Blender.

Run everything through `bpy` as a Python module (Blender 5.x):

    python3 -I art/blender/make_art.py

Axis convention used everywhere in this folder:

    +X  character's right        (glTF +X)
    -Y  the direction they face  (glTF -Z, which is what Godot calls forward)
    +Z  up                       (glTF +Y)

Origin is on the floor, between the feet.
"""

from __future__ import annotations

import math
from dataclasses import dataclass, field

import bpy
import bmesh
from mathutils import Matrix, Quaternion, Vector


# ---------------------------------------------------------------------------
# Scene setup
# ---------------------------------------------------------------------------

def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0
    scene.render.fps = 24


def link(obj: bpy.types.Object) -> bpy.types.Object:
    bpy.context.scene.collection.objects.link(obj)
    return obj


# ---------------------------------------------------------------------------
# Geometry
# ---------------------------------------------------------------------------

def _frames(points: list[Vector]) -> list[tuple[Vector, Vector, Vector]]:
    """Parallel-transport frames along a polyline, so lofted tubes do not twist."""
    tangents: list[Vector] = []
    for i, _p in enumerate(points):
        if i == 0:
            t = points[1] - points[0]
        elif i == len(points) - 1:
            t = points[-1] - points[-2]
        else:
            t = points[i + 1] - points[i - 1]
        tangents.append(t.normalized())

    seed = Vector((1.0, 0.0, 0.0))
    if abs(seed.dot(tangents[0])) > 0.9:
        seed = Vector((0.0, 1.0, 0.0))
    normal = (seed - tangents[0] * seed.dot(tangents[0])).normalized()

    out = []
    for i, t in enumerate(tangents):
        if i > 0:
            prev = tangents[i - 1]
            axis = prev.cross(t)
            if axis.length > 1e-6:
                angle = math.atan2(axis.length, prev.dot(t))
                normal = (Matrix.Rotation(angle, 3, axis.normalized()) @ normal)
            normal = (normal - t * normal.dot(t)).normalized()
        binormal = t.cross(normal).normalized()
        out.append((t, normal, binormal))
    return out


def tube(
    name: str,
    points: list[Vector],
    radii: list[tuple[float, float]],
    segments: int = 12,
    cap_start: bool = True,
    cap_end: bool = True,
    squash: list[float] | None = None,
) -> bpy.types.Object:
    """Loft an elliptical tube along a centreline.

    `radii[i]` is (along-normal, along-binormal) for ring i. This is the
    workhorse: torso, limbs, neck, sleeves, trouser legs and wraps are all
    tubes with different profiles.
    """
    assert len(points) == len(radii)
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()

    frames = _frames(points)
    rings: list[list[bmesh.types.BMVert]] = []
    for i, p in enumerate(points):
        _t, n, b = frames[i]
        rx, ry = radii[i]
        ring = []
        for s in range(segments):
            a = (s / segments) * math.tau
            offset = n * (math.cos(a) * rx) + b * (math.sin(a) * ry)
            ring.append(bm.verts.new(p + offset))
        rings.append(ring)

    for i in range(len(rings) - 1):
        a, b_ring = rings[i], rings[i + 1]
        for s in range(segments):
            s2 = (s + 1) % segments
            bm.faces.new((a[s], a[s2], b_ring[s2], b_ring[s]))

    if cap_start:
        bm.faces.new(tuple(reversed(rings[0])))
    if cap_end:
        bm.faces.new(tuple(rings[-1]))

    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    return link(obj)


def ellipsoid(name: str, centre: Vector, radii: Vector, segments: int = 20,
              rings: int = 14) -> bpy.types.Object:
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(
        bm, u_segments=segments, v_segments=rings, radius=1.0
    )
    bmesh.ops.scale(bm, vec=radii, verts=bm.verts)
    bmesh.ops.translate(bm, vec=centre, verts=bm.verts)
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    return link(bpy.data.objects.new(name, mesh))


def box(name: str, centre: Vector, size: Vector) -> bpy.types.Object:
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    bmesh.ops.translate(bm, vec=centre, verts=bm.verts)
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    return link(bpy.data.objects.new(name, mesh))


def set_material(obj: bpy.types.Object, mat_name: str, colour: tuple[float, float, float]) -> None:
    mat = bpy.data.materials.get(mat_name)
    if mat is None:
        mat = bpy.data.materials.new(mat_name)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            bsdf.inputs["Base Color"].default_value = (*colour, 1.0)
            if "Specular IOR Level" in bsdf.inputs:
                bsdf.inputs["Specular IOR Level"].default_value = 0.0
            bsdf.inputs["Roughness"].default_value = 1.0
        mat.diffuse_color = (*colour, 1.0)
    obj.data.materials.clear()
    obj.data.materials.append(mat)


def shade_smooth(obj: bpy.types.Object, angle_degrees: float = 50.0) -> None:
    mesh = obj.data
    for poly in mesh.polygons:
        poly.use_smooth = True
    # Blender 4.1+ dropped auto_smooth_angle in favour of a modifier; a plain
    # smooth shade with sane normals is enough for a cel-shaded character and
    # avoids a version-dependent operator.
    _ = angle_degrees


def join(objects: list[bpy.types.Object], name: str) -> bpy.types.Object:
    """Join into the first object and rename it."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    merged = bpy.context.view_layer.objects.active
    merged.name = name
    merged.data.name = name + "_mesh"
    return merged


# ---------------------------------------------------------------------------
# Rig maths
# ---------------------------------------------------------------------------

def q_char(pitch: float = 0.0, yaw: float = 0.0, roll: float = 0.0) -> Quaternion:
    """A rotation in character axes, from degrees.

    pitch  about +X — positive pitches the torso forward (and swings a hanging
           limb *backward*, because a hanging limb points down)
    yaw    about +Z — positive turns to the character's left
    roll   about +Y — positive rolls the character's right side down
    """
    qp = Quaternion(Vector((1.0, 0.0, 0.0)), math.radians(pitch))
    qy = Quaternion(Vector((0.0, 0.0, 1.0)), math.radians(yaw))
    qr = Quaternion(Vector((0.0, 1.0, 0.0)), math.radians(roll))
    return qy @ qp @ qr


class PoseBuilder:
    """Builds a whole-body pose as armature-space orientations.

    Every entry is an absolute orientation in character axes, so authoring a
    pose never depends on what a parent bone happens to be doing. `rel` is the
    exception and exists for joints that genuinely are relative — an elbow
    bends with respect to the upper arm, not with respect to the world.
    """

    def __init__(self, armature: bpy.types.Object) -> None:
        self.arm = armature
        self.q: dict[str, Quaternion] = {}
        # World-space offset for the hips only. Vertical bob and a little
        # lateral sway are not root motion; the Y component is asserted to
        # stay zero at export so no clip ever travels.
        self.loc: dict[str, Vector] = {}

    def world(self, bone: str, pitch: float = 0.0, yaw: float = 0.0,
              roll: float = 0.0) -> "PoseBuilder":
        self.q[bone] = q_char(pitch, yaw, roll)
        return self

    def world_q(self, bone: str, quat: Quaternion) -> "PoseBuilder":
        self.q[bone] = quat.copy()
        return self

    def rel(self, bone: str, pitch: float = 0.0, yaw: float = 0.0,
            roll: float = 0.0) -> "PoseBuilder":
        parent = self.arm.data.bones[bone].parent
        base = self.q.get(parent.name, Quaternion()) if parent else Quaternion()
        self.q[bone] = base @ q_char(pitch, yaw, roll)
        return self

    def get(self, bone: str) -> Quaternion:
        return self.q.get(bone, Quaternion())

    def blend_toward(self, other: "PoseBuilder", t: float) -> "PoseBuilder":
        """Slerp every bone toward another pose. Used to land the tail of the
        double jump exactly on the fall pose the controller returns to."""
        names = set(self.q) | set(other.q)
        for name in names:
            self.q[name] = self.get(name).slerp(other.get(name), t)
        for name, value in other.loc.items():
            self.loc[name] = self.loc.get(name, Vector()).lerp(value, t)
        return self

    def apply_global(self, quat: Quaternion) -> "PoseBuilder":
        """Rotate the whole body in armature space.

        Needed for the double jump: the 360 degree revolution has to carry
        every bone, and because orientations here are absolute they would
        otherwise stay put while only the hips turned.
        """
        for bone in self.arm.data.bones:
            self.q[bone.name] = quat @ self.get(bone.name)
        return self


def apply_pose(armature: bpy.types.Object, pose: PoseBuilder,
               align: dict[str, Matrix] | None = None,
               only: set[str] | None = None) -> None:
    """Turn armature-space orientations into Blender's local pose basis.

    Blender composes a bone as
        pose = parent_pose @ parent.matrix_local^-1 @ matrix_local @ basis
    and we want the bone's armature-space 3x3 to come out as
        A[b] = Q[b] @ M[b]
    so the basis is whatever makes that true, given the parent's A.

    `align` retargets the pose onto a skeleton whose rest differs from the one
    the pose functions were authored against — a VRoid rig, say, which rests in
    a T-pose with its own bone rolls. Pass `align[b] = M_authored[b] @
    M_this[b]^-1` and the bone's armature-space orientation comes out as
        A[b] = Q[b] @ M_authored[b]
    which is exactly what the authored rig would have done, twist included. The
    bone's *length* and head stay this rig's, so proportions are preserved and
    only the orientation is borrowed. See vrm_retarget.py.

    `only` names the bones the pose is allowed to drive. Anything outside it
    keeps an identity basis and so simply follows its parent, which is what a
    borrowed rig's fingers, eyes and hair bones want: without it they would be
    counter-rotated to hold a fixed world orientation while the hand turned.
    Left as None every bone is driven, which is the behaviour the project's own
    22-bone rig has always had.
    """
    rest: dict[str, Matrix] = {}
    world: dict[str, Matrix] = {}

    for bone in _bones_parents_first(armature):
        name = bone.name
        m = bone.matrix_local.to_3x3()
        rest[name] = m

        parent = bone.parent
        if parent is None:
            carrier = m
        else:
            carrier = world[parent.name] @ rest[parent.name].inverted() @ m

        pbone = armature.pose.bones[name]
        pbone.rotation_mode = "QUATERNION"

        if only is not None and name not in only:
            # Not ours to drive: ride along with the parent.
            world[name] = carrier
            pbone.rotation_quaternion = Quaternion()
            continue

        q = pose.get(name).to_matrix()
        if align is not None and name in align:
            q = q @ align[name]
        target = q @ m
        world[name] = target

        basis = carrier.inverted() @ target
        pbone.rotation_quaternion = basis.to_quaternion()

        offset = pose.loc.get(name)
        if offset is not None:
            # pose_bone.location is in the bone's own rest axes, so a world
            # offset has to be rotated into them first.
            pbone.location = m.inverted() @ offset


def _bones_parents_first(armature: bpy.types.Object) -> list[bpy.types.Bone]:
    ordered: list[bpy.types.Bone] = []

    def walk(bone: bpy.types.Bone) -> None:
        ordered.append(bone)
        for child in bone.children:
            walk(child)

    for bone in armature.data.bones:
        if bone.parent is None:
            walk(bone)
    return ordered


def clear_pose(armature: bpy.types.Object) -> None:
    for pbone in armature.pose.bones:
        pbone.rotation_mode = "QUATERNION"
        pbone.rotation_quaternion = Quaternion()
        pbone.location = Vector()
        pbone.scale = Vector((1.0, 1.0, 1.0))


# ---------------------------------------------------------------------------
# Keyframing
# ---------------------------------------------------------------------------

def action_fcurves(action: bpy.types.Action) -> list:
    """Every fcurve in an action, across Blender's layered-action API.

    Blender 4.4 moved fcurves from `action.fcurves` into
    layer -> strip -> channelbag(slot) -> fcurves, and 5.0 removed the old
    attribute. This returns them either way.
    """
    legacy = getattr(action, "fcurves", None)
    if legacy is not None:
        return list(legacy)

    out = []
    for layer in action.layers:
        for strip in layer.strips:
            for slot in action.slots:
                bag = strip.channelbag(slot)
                if bag is not None:
                    out.extend(bag.fcurves)
    return out


def key_pose(armature: bpy.types.Object, frame: int, bones: list[str]) -> None:
    """Key every rotation channel on `frame`, linear.

    Every clip in this project is sampled on every single frame from a
    continuous function, so there are no drivers, no constraints and no
    interpolation guesswork to survive into the export. For looping clips the
    function is periodic and frame N is evaluated at phase 1.0, which is the
    same sample as phase 0.0 — that is what makes the loop seamless rather
    than merely close.
    """
    for name in bones:
        pbone = armature.pose.bones[name]
        pbone.keyframe_insert(data_path="rotation_quaternion", frame=frame)

    action = armature.animation_data.action
    for fcurve in action_fcurves(action):
        for kp in fcurve.keyframe_points:
            if kp.co.x == frame:
                kp.interpolation = "LINEAR"


@dataclass
class Clip:
    name: str
    frames: int
    loop: bool
    pose_fn: object = field(repr=False, default=None)

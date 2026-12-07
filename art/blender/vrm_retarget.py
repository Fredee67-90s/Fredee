"""Put the nine clips onto a VRoid (.vrm) avatar instead of the built-in body.

    python3 -I art/blender/vrm_retarget.py /path/to/avatar.vrm [--renders]

A VRM file is glTF 2.0 with extra extensions, so Blender's stock importer
reads it with no add-on; the VRM-specific parts it drops are MToon (which
brings the outlines section 7 forbids) and the spring-bone config (physics
Godot would not run anyway).

Two things have to be reconciled, and only one of them is a name:

  * **Bone names.** VRoid ships `J_Bip_C_Hips`; the clips drive `Hips`. The
    mapping is fixed by the VRM humanoid spec, so it is a table, not a guess.

  * **Rest pose.** The clips were authored against a rig whose arms hang down
    and whose bones point along the limb. VRoid rests in a T-pose, and the
    glTF importer gives every joint an arbitrary tail (all +Z), because glTF
    stores no bone length or roll. The same world orientation therefore means
    something different on each rig.

The second is handled by `alignment()`: for every driven bone it computes
`M_authored @ M_this^-1`, and `apply_pose` right-multiplies the pose by it. The
bone's armature-space orientation then comes out as exactly what the authored
rig would have produced, twist included, while head positions and bone lengths
stay VRoid's — so the avatar keeps its own proportions and inherits only the
motion.
"""

from __future__ import annotations

import math
import os
import shutil
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)

import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import ninja_character  # noqa: E402
from ninja_anim import ALL_BONES  # noqa: E402
from ninja_common import reset_scene  # noqa: E402

# VRM 0.x humanoid bone -> VRoid node name -> the name the clips use. The
# middle column is what the file's own `VRM.humanoid.humanBones` reports, so
# this table is the spec's mapping written out rather than a convention.
VRM_BONES: dict[str, str] = {
    "Hips": "J_Bip_C_Hips",
    "Spine": "J_Bip_C_Spine",
    "Chest": "J_Bip_C_Chest",
    "UpperChest": "J_Bip_C_UpperChest",
    "Neck": "J_Bip_C_Neck",
    "Head": "J_Bip_C_Head",
    "LeftShoulder": "J_Bip_L_Shoulder",
    "LeftUpperArm": "J_Bip_L_UpperArm",
    "LeftLowerArm": "J_Bip_L_LowerArm",
    "LeftHand": "J_Bip_L_Hand",
    "RightShoulder": "J_Bip_R_Shoulder",
    "RightUpperArm": "J_Bip_R_UpperArm",
    "RightLowerArm": "J_Bip_R_LowerArm",
    "RightHand": "J_Bip_R_Hand",
    "LeftUpperLeg": "J_Bip_L_UpperLeg",
    "LeftLowerLeg": "J_Bip_L_LowerLeg",
    "LeftFoot": "J_Bip_L_Foot",
    "LeftToes": "J_Bip_L_ToeBase",
    "RightUpperLeg": "J_Bip_R_UpperLeg",
    "RightLowerLeg": "J_Bip_R_LowerLeg",
    "RightFoot": "J_Bip_R_Foot",
    "RightToes": "J_Bip_R_ToeBase",
}

assert set(VRM_BONES) == set(ALL_BONES), "the clips and the map disagree"


def authored_rest() -> dict[str, Matrix]:
    """Rest orientation of every driven bone on the rig the clips were made
    for. Built in a scratch scene and thrown away; only the 3x3s escape."""
    reset_scene()
    arm = ninja_character.build_armature()
    out = {b.name: b.matrix_local.to_3x3().copy() for b in arm.data.bones}
    reset_scene()
    return {name: out[name] for name in ALL_BONES}


def import_vrm(path: str) -> bpy.types.Object:
    """Import a .vrm through the stock glTF importer.

    The importer dispatches on the file extension, so the file is copied to a
    `.glb` name in a temporary directory first. The copy also keeps the
    importer from writing anything next to the user's original.
    """
    with tempfile.TemporaryDirectory() as tmp:
        glb = os.path.join(tmp, "avatar.glb")
        shutil.copyfile(path, glb)
        bpy.ops.import_scene.gltf(filepath=glb,
                                  bone_heuristic="TEMPERANCE",
                                  guess_original_bind_pose=False)

    armatures = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]
    if len(armatures) != 1:
        raise RuntimeError(f"expected one armature, found {len(armatures)}")
    arm = armatures[0]
    arm.name = "Armature"
    arm.data.name = "Armature"
    return arm


def drop_strays(arm: bpy.types.Object) -> list[str]:
    """Remove objects that are not part of the avatar.

    VRoid exports a unit icosphere as a look-at / bounds helper. It is not
    skinned to the armature, and left in it doubles the reported height and
    swallows the camera framing.
    """
    dropped = []
    for obj in list(bpy.context.scene.objects):
        if obj is arm:
            continue
        if obj.parent is arm or any(
                m.type == "ARMATURE" and m.object is arm
                for m in getattr(obj, "modifiers", [])):
            continue
        dropped.append(obj.name)
        bpy.data.objects.remove(obj, do_unlink=True)
    return dropped


def face_negative_y(arm: bpy.types.Object) -> bool:
    """Turn the avatar to face -Y, which is the direction the clips assume.

    VRM stores an avatar facing glTF +Z, and Blender's importer maps that to
    +Y, so a stock VRoid export stands with its back to the camera my rig
    calls "front". Applying the clips to it unchanged mirrors every pose
    front-to-back: the naruto run's forward lean folds the character
    backwards and its arms end up thrown forwards.

    The direction is measured from the foot rather than assumed, because a
    rig that already faces -Y must not be spun. Measured, then baked into the
    data (edit-bone matrices and mesh vertices alike) rather than left on the
    object, because `apply_pose` works in armature space and would otherwise
    keep posing in the old frame.
    """
    bones = arm.data.bones
    ankle = bones[VRM_BONES["LeftFoot"]].head_local
    toe = bones[VRM_BONES["LeftToes"]].head_local
    if (toe - ankle).y < 0.0:
        return False  # already faces -Y

    turn = Matrix.Rotation(math.pi, 4, "Z")

    for obj in bpy.context.scene.objects:
        if obj.type != "MESH":
            continue
        drift = max(abs(a - b) for row_a, row_b
                    in zip(obj.matrix_world, Matrix.Identity(4))
                    for a, b in zip(row_a, row_b))
        if drift > 1e-6:
            raise RuntimeError(f"{obj.name} is not at the origin; "
                               "turning it would need its transform applied")
        # shape_keys=True is not optional here. A VRoid face carries dozens of
        # blend shapes and the mesh is evaluated from those key blocks, not
        # from the raw vertices, so turning the vertices alone leaves the
        # eyes, mouth and brows facing the old way while the head turns. The
        # result is a face that reads as caved in.
        obj.data.transform(turn, shape_keys=True)
        obj.data.update()

    previous = bpy.context.view_layer.objects.active
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    # EditBone.matrix carries head, tail and roll together, so assigning the
    # turned matrix keeps the roll consistent instead of silently dropping it.
    for eb in arm.data.edit_bones:
        eb.matrix = turn @ eb.matrix
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.context.view_layer.objects.active = previous
    return True


def rename_bones(arm: bpy.types.Object) -> None:
    """VRoid names -> clip names, on the bones and on the vertex groups.

    Blender renames a child mesh's vertex groups along with the bone, but only
    for meshes that are already bound, so the groups are swept afterwards in
    case an export arrives wired differently.
    """
    missing = [v for v in VRM_BONES.values() if v not in arm.data.bones]
    if missing:
        raise RuntimeError("not a VRM humanoid rig, missing: "
                           + ", ".join(missing))

    # Anything already sitting on a target name would collide, and Blender
    # would silently suffix the rename to `Hips.001`.
    for mine in VRM_BONES:
        existing = arm.data.bones.get(mine)
        if existing is not None and existing.name != VRM_BONES[mine]:
            existing.name = mine + "_vrm_original"

    for mine, theirs in VRM_BONES.items():
        arm.data.bones[theirs].name = mine

    for obj in bpy.context.scene.objects:
        if obj.type != "MESH":
            continue
        for mine, theirs in VRM_BONES.items():
            group = obj.vertex_groups.get(theirs)
            if group is not None and obj.vertex_groups.get(mine) is None:
                group.name = mine


# Each driven bone points at this child. Leaves continue their parent, which
# is what the project's own rig does (the head carries on up the neck, the
# hand on down the forearm, the toes on along the foot).
CHILD_OF: dict[str, str] = {
    "Hips": "Spine", "Spine": "Chest", "Chest": "UpperChest",
    "UpperChest": "Neck", "Neck": "Head",
    "LeftShoulder": "LeftUpperArm", "LeftUpperArm": "LeftLowerArm",
    "LeftLowerArm": "LeftHand",
    "RightShoulder": "RightUpperArm", "RightUpperArm": "RightLowerArm",
    "RightLowerArm": "RightHand",
    "LeftUpperLeg": "LeftLowerLeg", "LeftLowerLeg": "LeftFoot",
    "LeftFoot": "LeftToes",
    "RightUpperLeg": "RightLowerLeg", "RightLowerLeg": "RightFoot",
    "RightFoot": "RightToes",
}


def normalise_rest(arm: bpy.types.Object) -> None:
    """Rebuild every driven bone's rest frame the way this project builds one.

    This is the step that makes retargeting work at all, and it is not
    cosmetic. glTF stores no bone length or roll, so the importer invents
    both, and what it invents is not even self-consistent: as shipped, this
    avatar's hips have their local +Z pointing world +Y while the upper chest
    has its own pointing -Y, a 180 degree disagreement across one spine. Feed
    that to `alignment()` and it dutifully twists the pelvis one way and the
    chest the other, which tears the torso and leaves the character's facing
    up to whichever bones carry the most weight.

    So: point each bone at its child (leaves carry on through their parent)
    and set roll to zero, which is exactly what `ninja_character.BONES` does.
    Both rigs then derive their frames from bone direction alone, by the same
    deterministic rule, and the alignment reduces to an honest limb-direction
    correction with the twist coming out right.

    Heads never move and the mesh is not reweighted, so the rest shape is
    untouched: Blender deforms by pose-relative-to-rest, and at rest that is
    the identity whatever the roll happens to be.
    """
    previous = bpy.context.view_layer.objects.active
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    ebs = arm.data.edit_bones

    heads = {name: ebs[name].head.copy() for name in ALL_BONES}
    lengths = {name: ebs[name].length for name in ALL_BONES}
    directions: dict[str, Vector] = {}

    for name in ALL_BONES:          # ALL_BONES is parents before children
        child = CHILD_OF.get(name)
        if child is not None:
            step = heads[child] - heads[name]
        else:
            parent = ebs[name].parent
            step = directions.get(parent.name if parent else "", Vector((0, 0, 1)))
        if step.length < 1e-6:
            step = Vector((0.0, 0.0, 1.0))
        step = step.normalized()
        directions[name] = step

        eb = ebs[name]
        eb.use_connect = False
        eb.tail = heads[name] + step * max(lengths[name], 1e-3)
        eb.roll = 0.0

    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.context.view_layer.objects.active = previous


# Bones left out of the alignment, so the pose drives them from their own rest
# instead of the authored rig's.
#
# Aligning a bone makes it adopt the authored rig's rest orientation, which is
# exactly what the arms need: this avatar rests in a T-pose and the clips are
# written as "forward = 0 means hanging at the side", so the arms have to come
# down before any of those angles mean anything.
#
# The feet are the opposite case, and getting this wrong put the character on
# permanent tiptoe. Both rigs already rest the same way there - standing, soles
# flat - but they draw the bone differently: the authored foot runs 52 degrees
# down-forward from the ankle to the ball, this avatar's runs much flatter.
# Aligning them forces his shoe about 25 degrees past flat, and every clip
# lands on the toes. `foot_pitch = 0` means "sole flat on the ground", which is
# already his rest, so the honest correction is none at all.
UNALIGNED = {"LeftFoot", "LeftToes", "RightFoot", "RightToes"}


def alignment(arm: bpy.types.Object,
              authored: dict[str, Matrix]) -> dict[str, Matrix]:
    """`M_authored @ M_this^-1` per driven bone. See the module docstring."""
    align: dict[str, Matrix] = {}
    for name, target in authored.items():
        if name in UNALIGNED:
            continue
        mine = arm.data.bones[name].matrix_local.to_3x3()
        align[name] = target @ mine.inverted()
    return align


def measure(arm: bpy.types.Object) -> dict[str, float]:
    """The handful of numbers the rest of the project is tuned against."""
    bones = arm.data.bones
    lo = hi = None
    for obj in bpy.context.scene.objects:
        if obj.type != "MESH":
            continue
        for corner in obj.bound_box:
            z = (obj.matrix_world @ Vector(corner)).z
            lo = z if lo is None else min(lo, z)
            hi = z if hi is None else max(hi, z)
    hip = bones["LeftUpperLeg"].head_local
    ankle = bones["LeftFoot"].head_local
    return {
        "height": (hi - lo) if lo is not None else 0.0,
        "foot_z": lo if lo is not None else 0.0,
        "hip_z": bones["Hips"].head_local.z,
        "head_z": bones["Head"].head_local.z,
        "leg": (hip - ankle).length,
    }


def prepare(path: str) -> tuple[bpy.types.Object, dict[str, Matrix]]:
    """Import, clean, rename, and return the rig with its alignment table."""
    authored = authored_rest()
    arm = import_vrm(path)
    dropped = drop_strays(arm)
    if dropped:
        print(f"[fredee] dropped non-avatar objects: {', '.join(dropped)}")
    if face_negative_y(arm):
        print("[fredee] avatar faced +Y; turned it to face -Y like the rig")
    rename_bones(arm)
    normalise_rest(arm)
    align = alignment(arm, authored)
    return arm, align

"""Bake the nine clips onto a VRoid avatar and export art/ninja_vrm.glb.

    python3 -I art/blender/make_vrm_art.py [avatar.vrm] [--renders]

Same output shape as make_art.py — one .glb holding the rig, the skinned
meshes and all nine actions as separate NLA strips — but the body is the
supplied VRM instead of the generated one. See vrm_retarget.py for how the
clips are moved across; the short version is that the avatar is turned to
face -Y, its humanoid bones are renamed, its rest frames are rebuilt to this
project's convention, and the pose is then right-multiplied by a per-bone
alignment so each bone lands exactly where the authored rig would put it.
"""

from __future__ import annotations

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)

import bpy  # noqa: E402

import ninja_anim  # noqa: E402
import vrm_retarget  # noqa: E402
from make_art import push_to_nla  # noqa: E402
from ninja_anim import ALL_BONES  # noqa: E402
from ninja_common import action_fcurves, clear_pose  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
DEFAULT_VRM = os.path.join(ROOT, "art", "source", "avatar.vrm")
GLB_PATH = os.path.join(ROOT, "art", "ninja_vrm.glb")
BLEND_PATH = os.path.join(ROOT, "art", "source", "ninja_vrm.blend")


def export(arm_obj) -> None:
    os.makedirs(os.path.dirname(GLB_PATH), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in bpy.context.scene.objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.export_scene.gltf(
        filepath=GLB_PATH,
        export_format="GLB",
        export_yup=True,
        export_apply=False,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_force_sampling=True,
        export_bake_animation=True,
        export_optimize_animation_size=False,
        export_optimize_animation_keep_anim_armature=True,
        export_anim_single_armature=True,
        export_rest_position_armature=True,
        export_skins=True,
        export_influence_nb=4,
        export_materials="EXPORT",
        export_cameras=False,
        export_lights=False,
        use_selection=True,
    )


def clip_speeds(leg_length: float) -> dict[str, float]:
    """Ground speed each looping clip is authored at, for this body.

    Two steps a cycle, each reaching 2 * leg * sin(thigh). The numbers go into
    the AnimationTree so playback is scaled by real speed / authored speed and
    the feet do not skate; a taller avatar covers more ground per cycle, so
    they move with the leg rather than staying as typed.
    """
    import math
    fps = 24.0
    out = {}
    for name, thigh, frames in (("walk", 34.0, 32), ("run", 58.0, 20),
                                ("naruto_run", 72.0, 18)):
        per_cycle = 4.0 * leg_length * math.sin(math.radians(thigh))
        out[name] = per_cycle / (frames / fps)
    return out


def main() -> None:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    vrm_path = args[0] if args else DEFAULT_VRM
    if not os.path.exists(vrm_path):
        raise SystemExit(f"no avatar at {vrm_path}")

    arm_obj, align = vrm_retarget.prepare(vrm_path)
    only = set(ALL_BONES)
    size = vrm_retarget.measure(arm_obj)
    print("[fredee] avatar: %.3f m tall, hips %.3f, leg %.3f, %d bones"
          % (size["height"], size["hip_z"], size["leg"],
             len(arm_obj.data.bones)))

    actions = []
    for name, frames, loop, fn in ninja_anim.CLIPS:
        action = ninja_anim.bake_clip(arm_obj, name, frames, loop, fn,
                                      align, only)
        actions.append(action)
        print(f"[fredee] baked {name}: {frames} frames, loop={loop}, "
              f"{len(action_fcurves(action))} curves")

    clear_pose(arm_obj)
    push_to_nla(arm_obj, actions)

    speeds = clip_speeds(size["leg"])
    print("[fredee] clip stride speeds for this body: "
          + ", ".join(f"{k} {v:.2f} m/s" for k, v in speeds.items()))

    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    export(arm_obj)
    print(f"[fredee] wrote {GLB_PATH} "
          f"({os.path.getsize(GLB_PATH) / 1024.0 / 1024.0:.1f} MiB)")

    if "--renders" in sys.argv:
        import ninja_renders
        ninja_renders.set_subject(size["height"])
        ninja_renders.render_clip_pair(
            arm_obj, ["walk", "run", "naruto_run", "jump_rise", "jump_fall",
                      "double_jump"], align, only, prefix="vrm")


if __name__ == "__main__":
    main()

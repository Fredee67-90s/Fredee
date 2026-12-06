"""Build the character, bake the nine clips, export art/ninja.glb.

    python3 -I art/blender/make_art.py [--renders]

`--renders` additionally writes pose check images so the result can be held
next to docs/reference/ instead of taken on trust.
"""

from __future__ import annotations

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)

import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import ninja_anim  # noqa: E402
import ninja_character  # noqa: E402
from ninja_common import action_fcurves, clear_pose, reset_scene  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
GLB_PATH = os.path.join(ROOT, "art", "ninja.glb")
BLEND_PATH = os.path.join(ROOT, "art", "source", "ninja.blend")


def push_to_nla(arm_obj, actions) -> None:
    """One NLA track per clip, named exactly as the action.

    The export checklist asks for one .glb containing the armature and all
    actions as separate NLA strips, and the AnimationTree looks the clips up
    by name, so the strip, the track and the action all carry the same name.
    """
    anim = arm_obj.animation_data
    anim.action = None
    for track in list(anim.nla_tracks):
        anim.nla_tracks.remove(track)

    for action in actions:
        track = anim.nla_tracks.new()
        track.name = action.name
        strip = track.strips.new(action.name, 0, action)
        strip.name = action.name
        if hasattr(strip, "action_slot") and getattr(action, "slots", None):
            try:
                strip.action_slot = action.slots[0]
            except Exception:
                pass
        track.mute = False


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


def main() -> None:
    reset_scene()
    arm_obj, body = ninja_character.build()
    print(f"[fredee] mesh: {len(body.data.vertices)} verts, "
          f"{len(body.data.polygons)} faces, "
          f"{len(body.data.materials)} materials")

    actions = []
    for name, frames, loop, fn in ninja_anim.CLIPS:
        action = ninja_anim.bake_clip(arm_obj, name, frames, loop, fn)
        actions.append(action)
        print(f"[fredee] baked {name}: {frames} frames, loop={loop}, "
              f"{len(action_fcurves(action))} curves")

    clear_pose(arm_obj)
    push_to_nla(arm_obj, actions)

    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)

    export(arm_obj)
    print(f"[fredee] wrote {GLB_PATH} "
          f"({os.path.getsize(GLB_PATH) / 1024.0:.0f} KiB)")

    if "--renders" in sys.argv:
        import ninja_renders
        ninja_renders.render_all(arm_obj)


if __name__ == "__main__":
    main()

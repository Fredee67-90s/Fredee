"""Pose check renders.

These exist so the character and the clips can be held next to
docs/reference/ rather than taken on trust — the spec is explicit that where
the text is ambiguous, the images decide.

Written as contact sheets into docs/renders/.
"""

from __future__ import annotations

import math
import os
import shutil

import bpy
from mathutils import Vector

from ninja_anim import CLIPS
from ninja_common import PoseBuilder, apply_pose, clear_pose

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT, "docs", "renders")

TILE_W = 300
TILE_H = 430

# The sheets were framed for the 1.62 m built-in body. A borrowed avatar is a
# different height, so the ortho window and the look-at point scale with it
# rather than being re-typed; set_subject() is what vrm_retarget calls.
BASE_HEIGHT = 1.62
_subject_height = BASE_HEIGHT


def set_subject(height: float) -> None:
    global _subject_height
    _subject_height = max(height, 0.5)


def _scale() -> float:
    return _subject_height / BASE_HEIGHT


def _setup(samples: int = 12) -> None:
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.render.resolution_x = TILE_W
    scene.render.resolution_y = TILE_H
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.film_transparent = False
    scene.view_settings.view_transform = "Standard"

    world = bpy.data.worlds.new("W")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.62, 0.66, 0.60, 1.0)
    bg.inputs[1].default_value = 1.1

    sun_data = bpy.data.lights.new("Sun", type="SUN")
    sun_data.energy = 3.2
    sun_data.angle = 0.3
    sun = bpy.data.objects.new("Sun", sun_data)
    bpy.context.scene.collection.objects.link(sun)
    sun.rotation_euler = (math.radians(58.0), 0.0, math.radians(38.0))

    cam_data = bpy.data.cameras.new("Cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 2.05
    cam = bpy.data.objects.new("Cam", cam_data)
    bpy.context.scene.collection.objects.link(cam)
    scene.camera = cam


def _view(name: str) -> None:
    cam = bpy.context.scene.camera
    k = _scale()
    centre = Vector((0.0, 0.0, 0.84 * k))
    if name == "behind":
        cam.location = centre + Vector((0.0, 6.0, 0.0))
        cam.rotation_euler = (math.radians(90.0), 0.0, math.radians(180.0))
    elif name == "front":
        cam.location = centre + Vector((0.0, -6.0, 0.0))
        cam.rotation_euler = (math.radians(90.0), 0.0, 0.0)
    elif name == "side":
        cam.location = centre + Vector((6.0, 0.0, 0.0))
        cam.rotation_euler = (math.radians(90.0), 0.0, math.radians(90.0))
    elif name == "three_quarter":
        cam.location = centre + Vector((4.2, -4.2, 1.1))
        cam.rotation_euler = (math.radians(80.0), 0.0, math.radians(45.0))
    elif name == "head_front":
        cam.location = Vector((0.0, -6.0, 1.49 * k))
        cam.rotation_euler = (math.radians(90.0), 0.0, 0.0)
        cam.data.ortho_scale = 0.40 * k
    elif name == "head_side":
        cam.location = Vector((6.0, 0.0, 1.49 * k))
        cam.rotation_euler = (math.radians(90.0), 0.0, math.radians(90.0))
        cam.data.ortho_scale = 0.40 * k
    if not name.startswith("head"):
        cam.data.ortho_scale = 2.05 * k


def _render_tile(path: str) -> None:
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def _sheet(name: str, tiles: list[str], columns: int) -> str:
    """Stitch rendered tiles into one image using Blender's own image API, so
    this needs no imaging library beyond bpy."""
    rows = (len(tiles) + columns - 1) // columns
    sheet = bpy.data.images.new(name, TILE_W * columns, TILE_H * rows,
                                alpha=False)
    buf = [0.0] * (sheet.size[0] * sheet.size[1] * 4)

    for index, tile_path in enumerate(tiles):
        img = bpy.data.images.load(tile_path)
        px = list(img.pixels)
        cx = (index % columns) * TILE_W
        cy = (rows - 1 - index // columns) * TILE_H
        for y in range(TILE_H):
            src = y * TILE_W * 4
            dst = ((cy + y) * sheet.size[0] + cx) * 4
            buf[dst:dst + TILE_W * 4] = px[src:src + TILE_W * 4]
        bpy.data.images.remove(img)

    sheet.pixels = buf
    out = os.path.join(OUT_DIR, f"{name}.png")
    sheet.filepath_raw = out
    sheet.file_format = "PNG"
    sheet.save()
    return out


def _pose_at(arm_obj, pose_fn, phase: float, align=None, only=None) -> None:
    clear_pose(arm_obj)
    builder = PoseBuilder(arm_obj)
    pose_fn(builder, phase)
    apply_pose(arm_obj, builder, align, only)
    bpy.context.view_layer.update()


def render_all(arm_obj, align=None, only=None) -> None:
    # Posing by hand has to win over the NLA, or every tile comes out as
    # whatever the stacked strips evaluate to on the current frame.
    anim = arm_obj.animation_data
    if anim is not None:
        anim.action = None
        anim.use_nla = False
        for track in anim.nla_tracks:
            track.mute = True

    os.makedirs(OUT_DIR, exist_ok=True)
    tmp = os.path.join(OUT_DIR, "_tiles")
    os.makedirs(tmp, exist_ok=True)
    _setup()

    clips = {c[0]: c for c in CLIPS}

    # Character sheet: idle front, side, three-quarter, plus head close-ups.
    tiles = []
    for i, view in enumerate(("front", "side", "three_quarter")):
        _pose_at(arm_obj, clips["idle"][3], 0.0, align, only)
        _view(view)
        path = os.path.join(tmp, f"char_{i}.png")
        _render_tile(path)
        tiles.append(path)
    print("[renders]", _sheet("character_idle", tiles, 3))

    tiles = []
    for i, view in enumerate(("head_front", "head_side")):
        _view(view)
        path = os.path.join(tmp, f"head_{i}.png")
        _render_tile(path)
        tiles.append(path)
    print("[renders]", _sheet("character_head", tiles, 2))

    # One sheet per clip, sampled evenly, viewed from the side because that is
    # where stride, lean and arm angle actually read.
    for name, frames, _loop, fn in CLIPS:
        count = 6 if frames <= 24 else 8
        view = "side"
        tiles = []
        for i in range(count):
            phase = i / float(count) if _loop else i / float(count - 1)
            _pose_at(arm_obj, fn, phase, align, only)
            _view(view)
            path = os.path.join(tmp, f"{name}_{i}.png")
            _render_tile(path)
            tiles.append(path)
        print("[renders]", _sheet(f"clip_{name}", tiles, count))

    # Rig stress cases from section 7, checked rather than assumed.
    tiles = []
    stress = [
        ("naruto spine", clips["naruto_run"][3], 0.0),
        ("arms back", clips["naruto_run"][3], 0.25),
        ("jump T pose", clips["jump_rise"][3], 1.0),
        ("flip quarter", clips["double_jump"][3], 0.25),
        ("flip half", clips["double_jump"][3], 0.45),
        ("land absorb", clips["jump_land"][3], 0.35),
    ]
    for i, (_label, fn, phase) in enumerate(stress):
        _pose_at(arm_obj, fn, phase, align, only)
        _view("three_quarter")
        path = os.path.join(tmp, f"stress_{i}.png")
        _render_tile(path)
        tiles.append(path)
    print("[renders]", _sheet("rig_stress_cases", tiles, 6))

    clear_pose(arm_obj)
    shutil.rmtree(tmp, ignore_errors=True)


def render_clip_pair(arm_obj, names: list[str], align=None, only=None,
                     prefix: str = "clip") -> list[str]:
    """One sheet per named clip, each clip rendered from the side and from
    directly behind.

    The side tells you stride, lean and arm angle; behind is the only view
    that shows whether the legs actually alternate and whether the naruto-run
    arms are back along the torso rather than out to the sides. The two rows
    of one sheet are the same phases, so a column is one instant from both
    angles.
    """
    anim = arm_obj.animation_data
    if anim is not None:
        anim.action = None
        anim.use_nla = False
        for track in anim.nla_tracks:
            track.mute = True

    os.makedirs(OUT_DIR, exist_ok=True)
    tmp = os.path.join(OUT_DIR, "_tiles")
    os.makedirs(tmp, exist_ok=True)
    _setup()

    clips = {c[0]: c for c in CLIPS}
    written = []
    for name in names:
        _name, frames, loop, fn = clips[name]
        count = 6
        tiles = []
        for view in ("side", "behind"):
            for i in range(count):
                phase = i / float(count) if loop else i / float(count - 1)
                _pose_at(arm_obj, fn, phase, align, only)
                _view(view)
                path = os.path.join(tmp, f"{name}_{view}_{i}.png")
                _render_tile(path)
                tiles.append(path)
        written.append(_sheet(f"{prefix}_{name}_two_views", tiles, count))
        print("[renders]", written[-1])

    clear_pose(arm_obj)
    shutil.rmtree(tmp, ignore_errors=True)
    return written

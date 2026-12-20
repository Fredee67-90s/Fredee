#!/usr/bin/env python3
"""Generates scenes/environments/training_arena.tscn.

The arena is kept as data here rather than as hand-placed nodes so the layout
can be retuned in one place. Re-run from the project root:

    python3 tools/build_arena.py

Every solid is an axis-aligned or yaw-rotated box: flat, predictable faces are
what make wall running and wall climbing behave, and boxes are the cheapest
thing an Android GPU can draw.
"""
import math
import os

# collision layers (see project.godot [layer_names])
L_WORLD = 1
L_WALLRUN = 4  # bit 3

MATERIALS = {
    "ground":  dict(albedo=(0.33, 0.46, 0.26), rough=0.95, metal=0.0),
    "stone":   dict(albedo=(0.62, 0.61, 0.58), rough=0.85, metal=0.0),
    "plaster": dict(albedo=(0.85, 0.83, 0.76), rough=0.80, metal=0.0),
    "wood":    dict(albedo=(0.45, 0.30, 0.19), rough=0.88, metal=0.0),
    "roof":    dict(albedo=(0.22, 0.26, 0.34), rough=0.65, metal=0.0),
    "accent":  dict(albedo=(0.72, 0.21, 0.17), rough=0.70, metal=0.0),
    "foliage": dict(albedo=(0.24, 0.45, 0.24), rough=0.95, metal=0.0),
    "trunk":   dict(albedo=(0.31, 0.22, 0.15), rough=0.92, metal=0.0),
    "mat":     dict(albedo=(0.74, 0.62, 0.40), rough=0.92, metal=0.0),
}

# name, size (x,y,z), centre (x,y,z), material, yaw degrees, wallrun
SOLIDS = []


def box(name, size, centre, material, yaw=0.0, wallrun=False):
    SOLIDS.append(dict(name=name, size=size, centre=centre,
                       material=material, yaw=yaw, wallrun=wallrun))


def building(name, w, h, d, x, z, body="plaster", yaw=0.0):
    """A block with a flat, landable roof slab slightly overhanging it."""
    box(name, (w, h, d), (x, h / 2.0, z), body, yaw, wallrun=True)
    box(name + "_Roof", (w + 0.7, 0.4, d + 0.7), (x, h + 0.2, z), "roof", yaw)


# ---------------------------------------------------------------- ground
box("Ground", (96, 2, 96), (0, -1, 0), "ground")

# Central training plaza: the clear area the brief asks for, slightly raised so
# its edge reads as a landmark from the rooftops.
box("Plaza", (26, 0.4, 26), (0, 0.2, 0), "stone")
box("PlazaMat", (10, 0.12, 10), (0, 0.46, 0), "mat")

# ------------------------------------------------------------- buildings
building("House_NW", 11, 6, 11, -22, -18)
building("House_NE", 9, 9, 9, 21, -20)
building("House_E", 13, 4, 9, 25, 9, body="wood")
building("House_SW", 10, 12, 10, -25, 17)          # tall: climbing target
building("House_N", 15, 7, 7, 1, -31, body="wood")
building("House_S", 12, 5, 12, -6, 30)
building("Tower", 6, 17, 6, -13, -3, body="stone")  # tallest vertical test

# ------------------------------------------------- dedicated wall-run walls
# Long, clean, unbroken faces at a height that rewards a running approach.
box("RunWall_A", (22, 7, 0.7), (6, 3.5, 20), "plaster", 0.0, wallrun=True)
box("RunWall_B", (18, 6, 0.7), (14, 3.0, -8), "plaster", 90.0, wallrun=True)
box("RunWall_C", (16, 8, 0.7), (-9, 4.0, -24), "stone", 0.0, wallrun=True)
# A facing pair, close enough to chain wall jumps between in Milestone 3.
box("ChasmWall_L", (12, 9, 0.7), (-3.4, 4.5, -40), "stone", 90.0, wallrun=True)
box("ChasmWall_R", (12, 9, 0.7), (3.4, 4.5, -40), "stone", 90.0, wallrun=True)

# ------------------------------------------------- platforms and rooftop path
box("Plat_A", (6, 0.5, 6), (11, 3.4, 15), "wood")
box("Plat_B", (5, 0.5, 5), (17, 6.2, 19), "wood")
box("Plat_C", (6, 0.5, 6), (-11, 4.6, -11), "wood")
box("Plat_D", (4.5, 0.5, 4.5), (-4, 7.4, -17), "wood")
box("Plat_E", (5, 0.5, 5), (8, 9.0, -22), "wood")
# A deliberately double-jump-only gap between Plat_E and the NE roof.
box("Plat_F", (4, 0.5, 4), (16, 9.4, -14), "wood")

# ------------------------------------------------------------------ ramps
# Sloped boxes give a running start onto the low roofs without a jump.
box("Ramp_Plaza", (5, 0.4, 7.5), (14.2, 1.55, 3.0), "wood", 0.0)
SOLIDS[-1]["pitch"] = -22.0
box("Ramp_North", (5, 0.4, 8.0), (-17.0, 1.7, -24.5), "wood", 90.0)
SOLIDS[-1]["pitch"] = -24.0

# -------------------------------------------------------- training fixtures
for i, (px, pz) in enumerate([(-7, -7), (7, -7), (-7, 7), (7, 7)]):
    box("Post_%d" % (i + 1), (0.45, 2.6, 0.45), (px, 1.5, pz), "wood")
    box("PostTop_%d" % (i + 1), (0.75, 0.18, 0.75), (px, 2.89, pz), "accent")

# ------------------------------------------------------------------ trees
TREES = [(-32, -5), (31, -4), (-30, 33), (33, 28), (18, 33), (-34, -33)]

# ------------------------------------------------------- perimeter boundary
# Low wall: reads as the village edge and stops a casual walk off the map,
# while still being jumpable so the respawn volume gets exercised.
for name, size, centre, yaw in [
    ("Bound_N", (96, 3, 1.0), (0, 1.5, -47.5), 0.0),
    ("Bound_S", (96, 3, 1.0), (0, 1.5, 47.5), 0.0),
    ("Bound_W", (94, 3, 1.0), (-47.5, 1.5, 0), 90.0),
    ("Bound_E", (94, 3, 1.0), (47.5, 1.5, 0), 90.0),
]:
    box(name, size, centre, "stone", yaw, wallrun=True)


# --------------------------------------------------------------- emit tscn
def mat_res(key):
    m = MATERIALS[key]
    r, g, b = m["albedo"]
    return (
        '[sub_resource type="StandardMaterial3D" id="M_%s"]\n'
        "albedo_color = Color(%.3f, %.3f, %.3f, 1)\n"
        "roughness = %.2f\n"
        "metallic = %.2f\n" % (key, r, g, b, m["rough"], m["metal"])
    )


def transform(size, centre, yaw, pitch=0.0):
    cy, sy = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    cp, sp = math.cos(math.radians(pitch)), math.sin(math.radians(pitch))
    # Yaw about Y, then pitch about the rotated X axis.
    ry = [[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]
    rx = [[1, 0, 0], [0, cp, -sp], [0, sp, cp]]
    b = [[sum(ry[i][k] * rx[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    # Godot writes a Transform3D as column-major basis then origin.
    vals = [b[0][0], b[1][0], b[2][0],
            b[0][1], b[1][1], b[2][1],
            b[0][2], b[1][2], b[2][2],
            centre[0], centre[1], centre[2]]
    return "Transform3D(%s)" % ", ".join("%.5f" % v for v in vals)


def main():
    subs = []
    nodes = []

    for key in MATERIALS:
        subs.append(mat_res(key))

    # Dedupe box meshes and shapes by size.
    sizes = {}
    for s in SOLIDS:
        sizes.setdefault(tuple(round(v, 3) for v in s["size"]), len(sizes))
    for size, idx in sizes.items():
        subs.append('[sub_resource type="BoxMesh" id="BM_%d"]\nsize = Vector3(%.3f, %.3f, %.3f)\n'
                    % (idx, size[0], size[1], size[2]))
        subs.append('[sub_resource type="BoxShape3D" id="BS_%d"]\nsize = Vector3(%.3f, %.3f, %.3f)\n'
                    % (idx, size[0], size[1], size[2]))

    subs.append('[sub_resource type="CylinderMesh" id="CM_trunk"]\n'
                "top_radius = 0.28\nbottom_radius = 0.38\nheight = 3.4\nradial_segments = 8\nrings = 1\n")
    subs.append('[sub_resource type="CylinderShape3D" id="CS_trunk"]\nradius = 0.38\nheight = 3.4\n')
    subs.append('[sub_resource type="SphereMesh" id="SM_canopy"]\n'
                "radius = 2.3\nheight = 3.6\nradial_segments = 10\nrings = 5\n")

    subs.append('[sub_resource type="ProceduralSkyMaterial" id="SkyMat"]\n'
                "sky_top_color = Color(0.25, 0.47, 0.82, 1)\n"
                "sky_horizon_color = Color(0.72, 0.84, 0.93, 1)\n"
                "sky_curve = 0.18\n"
                "ground_bottom_color = Color(0.32, 0.36, 0.33, 1)\n"
                "ground_horizon_color = Color(0.72, 0.84, 0.93, 1)\n"
                "sun_angle_max = 18.0\nsun_curve = 0.08\n")
    subs.append('[sub_resource type="Sky" id="Sky"]\nsky_material = SubResource("SkyMat")\n')
    subs.append('[sub_resource type="Environment" id="Env"]\n'
                "background_mode = 2\n"
                'sky = SubResource("Sky")\n'
                "ambient_light_source = 3\n"
                "ambient_light_color = Color(0.68, 0.78, 0.92, 1)\n"
                "ambient_light_sky_contribution = 0.75\n"
                "ambient_light_energy = 0.85\n"
                "tonemap_mode = 3\n"
                "tonemap_white = 2.0\n"
                "glow_enabled = true\n"
                "glow_intensity = 0.25\n"
                "glow_bloom = 0.05\n"
                "glow_hdr_threshold = 1.35\n"
                "fog_enabled = true\n"
                "fog_light_color = Color(0.74, 0.84, 0.93, 1)\n"
                "fog_density = 0.0012\n"
                "fog_sky_affect = 0.0\n")

    nodes.append('[node name="TrainingArena" type="Node3D"]\n'
                 'script = ExtResource("1_arena")\n')
    nodes.append('[node name="WorldEnvironment" type="WorldEnvironment" parent="."]\n'
                 'environment = SubResource("Env")\n')
    # Afternoon key light, angled so the rooftops cast readable shadows.
    nodes.append('[node name="Sun" type="DirectionalLight3D" parent="."]\n'
                 "transform = Transform3D(0.86603, -0.25, 0.43301, 0, 0.86603, 0.5, "
                 "-0.5, -0.43301, 0.75, 0, 24, 0)\n"
                 "light_color = Color(1, 0.96, 0.88, 1)\n"
                 "light_energy = 1.25\n"
                 "shadow_enabled = true\n"
                 "shadow_bias = 0.04\n"
                 "shadow_normal_bias = 1.5\n"
                 "directional_shadow_mode = 1\n"
                 "directional_shadow_max_distance = 70.0\n")

    nodes.append('[node name="Solids" type="Node3D" parent="."]\n')
    for s in SOLIDS:
        idx = sizes[tuple(round(v, 3) for v in s["size"])]
        layer = L_WORLD | (L_WALLRUN if s["wallrun"] else 0)
        xform = transform(s["size"], s["centre"], s["yaw"], s.get("pitch", 0.0))
        nodes.append(
            '[node name="%s" type="StaticBody3D" parent="Solids"]\n'
            "transform = %s\n"
            "collision_layer = %d\n"
            "collision_mask = 0\n" % (s["name"], xform, layer)
        )
        nodes.append(
            '[node name="Mesh" type="MeshInstance3D" parent="Solids/%s"]\n'
            'mesh = SubResource("BM_%d")\n'
            'surface_material_override/0 = SubResource("M_%s")\n'
            % (s["name"], idx, s["material"])
        )
        nodes.append(
            '[node name="Shape" type="CollisionShape3D" parent="Solids/%s"]\n'
            'shape = SubResource("BS_%d")\n' % (s["name"], idx)
        )

    nodes.append('[node name="Trees" type="Node3D" parent="."]\n')
    for i, (tx, tz) in enumerate(TREES):
        n = "Tree_%d" % (i + 1)
        nodes.append('[node name="%s" type="StaticBody3D" parent="Trees"]\n'
                     "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %.2f, 1.7, %.2f)\n"
                     "collision_layer = 1\ncollision_mask = 0\n" % (n, tx, tz))
        nodes.append('[node name="Trunk" type="MeshInstance3D" parent="Trees/%s"]\n'
                     'mesh = SubResource("CM_trunk")\n'
                     'surface_material_override/0 = SubResource("M_trunk")\n' % n)
        nodes.append('[node name="Shape" type="CollisionShape3D" parent="Trees/%s"]\n'
                     'shape = SubResource("CS_trunk")\n' % n)
        nodes.append('[node name="Canopy" type="MeshInstance3D" parent="Trees/%s"]\n'
                     "transform = Transform3D(1.15, 0, 0, 0, 1, 0, 0, 0, 1.15, 0, 2.6, 0)\n"
                     'mesh = SubResource("SM_canopy")\n'
                     'surface_material_override/0 = SubResource("M_foliage")\n' % n)

    # Spawn points: plaza centre first, then a rooftop and a platform so the
    # respawn and the vertical sections can be reached directly while testing.
    nodes.append('[node name="SpawnPoints" type="Node3D" parent="."]\n')
    for i, (sx, sy, sz) in enumerate([(0, 1.2, 8), (-25, 13.4, 17), (11, 4.2, 15), (0, 1.2, -8)]):
        nodes.append('[node name="Spawn_%d" type="Marker3D" parent="SpawnPoints"]\n'
                     "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %.2f, %.2f, %.2f)\n"
                     % (i + 1, sx, sy, sz))

    out = ['[gd_scene load_steps=%d format=3 uid="uid://cshinobiarena01"]\n'
           % (len(subs) + 2)]
    out.append('[ext_resource type="Script" path="res://scripts/environments/training_arena.gd" id="1_arena"]\n')
    out.extend("\n" + s for s in subs)
    out.extend("\n" + n for n in nodes)

    dest = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..",
                        "scenes", "environments", "training_arena.tscn")
    with open(os.path.normpath(dest), "w") as f:
        f.write("".join(out))
    print("wrote %s: %d solids, %d trees, %d sub-resources"
          % (os.path.normpath(dest), len(SOLIDS), len(TREES), len(subs)))


if __name__ == "__main__":
    main()

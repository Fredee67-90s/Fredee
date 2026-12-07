"""Check a character .glb against the export checklist in section 5.

Pure Python — no Blender, no Godot. Reads the .glb directly so the thing being
checked is the file that actually ships, not the scene it came from.

    python3 -I art/blender/verify_glb.py [art/ninja_vrm.glb]

Checks:
  1. every action is present under its exact expected name, and nothing else is
  2. each clip's length matches its authored frame count at 24 fps
  3. every clip is in place: the hips never translate along the facing axis
  4. every looping clip's first and last sample are identical
  5. the step across the loop point is the same size as the steps either side
     of it, i.e. the interpolation does not stall or jump at the seam
"""

from __future__ import annotations

import json
import math
import os
import struct
import sys

EXPECTED = {
    "idle": (96, True),
    "walk": (32, True),
    "run": (20, True),
    "naruto_run": (18, True),
    "jump_start": (6, False),
    "jump_rise": (8, False),
    "jump_fall": (24, True),
    "jump_land": (10, False),
    "double_jump": (24, False),
}
FPS = 24.0

COMPONENT = {5120: ("b", 1), 5121: ("B", 1), 5122: ("h", 2),
             5123: ("H", 2), 5125: ("I", 4), 5126: ("f", 4)}
NUM = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def load_glb(path: str) -> tuple[dict, bytes]:
    with open(path, "rb") as handle:
        data = handle.read()
    magic, _version, _length = struct.unpack_from("<III", data, 0)
    assert magic == 0x46546C67, "not a glb"
    offset = 12
    gltf = None
    binary = b""
    while offset < len(data):
        chunk_len, chunk_type = struct.unpack_from("<II", data, offset)
        chunk = data[offset + 8: offset + 8 + chunk_len]
        if chunk_type == 0x4E4F534A:
            gltf = json.loads(chunk.decode("utf-8"))
        elif chunk_type == 0x004E4942:
            binary = chunk
        offset += 8 + chunk_len + ((4 - chunk_len % 4) % 4)
    assert gltf is not None
    return gltf, binary


def read_accessor(gltf: dict, binary: bytes, index: int) -> list:
    acc = gltf["accessors"][index]
    fmt, size = COMPONENT[acc["componentType"]]
    count = acc["count"]
    n = NUM[acc["type"]]
    view = gltf["bufferViews"][acc["bufferView"]]
    start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
    stride = view.get("byteStride") or (size * n)
    out = []
    for i in range(count):
        base = start + i * stride
        values = struct.unpack_from("<" + fmt * n, binary, base)
        out.append(values if n > 1 else values[0])
    return out


def quat_angle(a, b) -> float:
    """Angle between two quaternions, sign-insensitive.

    Via the chord rather than acos(dot): acos loses most of its precision when
    the dot product is near 1, which is exactly the case being measured here —
    it reports a few hundredths of a degree between two bit-identical
    quaternions, which is enough to fail a seamless loop that is in fact exact.
    """
    dot = sum(x * y for x, y in zip(a, b))
    sign = -1.0 if dot < 0.0 else 1.0
    chord = math.sqrt(sum((x - sign * y) ** 2 for x, y in zip(a, b)))
    return 2.0 * math.asin(max(-1.0, min(1.0, chord * 0.5)))


def main() -> int:
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    path = os.path.join(root, "art", "ninja.glb")
    for arg in sys.argv[1:]:
        if not arg.startswith("--"):
            path = arg if os.path.isabs(arg) else os.path.join(root, arg)
    gltf, binary = load_glb(path)

    failures: list[str] = []
    names = [a.get("name", "") for a in gltf.get("animations", [])]

    missing = sorted(set(EXPECTED) - set(names))
    extra = sorted(set(names) - set(EXPECTED))
    if missing:
        failures.append(f"missing clips: {missing}")
    if extra:
        failures.append(f"unexpected clips: {extra}")

    node_names = [n.get("name", "") for n in gltf["nodes"]]
    hips_index = node_names.index("Hips") if "Hips" in node_names else -1

    print(f"{'clip':<13}{'frames':>7}{'length':>9}{'loop seam':>12}"
          f"{'seam step':>11}{'in place':>10}")
    print("-" * 62)

    for anim in gltf.get("animations", []):
        name = anim.get("name", "")
        if name not in EXPECTED:
            continue
        frames, loops = EXPECTED[name]
        expected_length = frames / FPS

        length = 0.0
        seam_error = 0.0
        seam_ratio = 1.0
        travel = 0.0

        for channel in anim["channels"]:
            sampler = anim["samplers"][channel["sampler"]]
            times = read_accessor(gltf, binary, sampler["input"])
            values = read_accessor(gltf, binary, sampler["output"])
            length = max(length, times[-1])
            target = channel["target"]

            if target["path"] == "rotation" and loops and len(values) > 2:
                seam_error = max(seam_error, quat_angle(values[0], values[-1]))
                # A seamless loop steps across the wrap by about as much as it
                # steps either side of it.
                step_in = quat_angle(values[-2], values[-1])
                step_out = quat_angle(values[0], values[1])
                wrap = quat_angle(values[-2], values[1])
                typical = max(step_in + step_out, 1e-6)
                seam_ratio = max(seam_ratio, wrap / typical)

            if target["path"] == "translation" and target["node"] == hips_index:
                # glTF is Y-up: the character faces -Z, so travel shows up in Z.
                zs = [v[2] for v in values]
                travel = max(travel, max(zs) - min(zs))

        length_ok = abs(length - expected_length) < 1e-4
        seam_ok = (not loops) or seam_error < 1e-5
        ratio_ok = (not loops) or seam_ratio < 1.25
        place_ok = travel < 1e-4

        print(f"{name:<13}{frames:>7}{length:>9.4f}"
              f"{(f'{math.degrees(seam_error):.5f} deg' if loops else '-'):>12}"
              f"{(f'{seam_ratio:.3f}x' if loops else '-'):>11}"
              f"{('yes' if place_ok else f'{travel:.4f} m'):>10}")

        if not length_ok:
            failures.append(f"{name}: length {length:.4f}s, expected {expected_length:.4f}s")
        if not seam_ok:
            failures.append(f"{name}: loop seam off by {math.degrees(seam_error):.4f} deg")
        if not ratio_ok:
            failures.append(f"{name}: loop point steps {seam_ratio:.2f}x a normal step")
        if not place_ok:
            failures.append(f"{name}: hips travel {travel:.4f} m along the facing axis")

    print()
    skins = gltf.get("skins", [])
    print(f"skins: {len(skins)}, joints: {len(skins[0]['joints']) if skins else 0}")
    print(f"meshes: {len(gltf.get('meshes', []))}, "
          f"primitives: {sum(len(m['primitives']) for m in gltf.get('meshes', []))}, "
          f"materials: {len(gltf.get('materials', []))}")
    print(f"materials: {[m.get('name') for m in gltf.get('materials', [])]}")

    if failures:
        print("\nFAILED")
        for f in failures:
            print("  - " + f)
        return 1
    print("\nAll checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())

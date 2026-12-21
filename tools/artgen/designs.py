"""
Kagerai - character design presets.

A Design bundles three independently swappable things:

  proportions : segment lengths + bulk, from which all joint heights derive
  palette     : overrides merged over the base palette
  outfit      : shape flags the part builders branch on

All four presets below are original designs authored for this project.
Adding a fifth is a dict, not a code change - which is the point: character
creation in Phase 5 drives these same fields from the player's choices.
"""
from __future__ import annotations

from dataclasses import dataclass, field

from rig_spec import PALETTE as BASE_PALETTE

# Segment lengths in design pixels. Joint heights are derived, never hand-typed,
# so a proportion change can never leave the skeleton inconsistent.
BASE_PROPORTIONS = {
    "ankle": 14.0,
    "shin": 62.0,
    "thigh": 64.0,
    "pelvis": 17.0,
    "torso": 84.0,
    "neck": 5.0,          # head_base close to the shoulders: a long gap here
                      # leaves bare neck hanging below the jaw
    "head_h": 60.0,
    "head_w": 50.0,       # rounder cranium, shorter jaw
    "shoulder_x": 34.0,   # ~1.4 head-widths across; 1.1 looked weedy
    "hip_x": 18.0,
    "bulk": 1.0,
    "upper_arm": 54.0,
    "forearm": 48.0,
    "hand": 18.0,
}


@dataclass
class Design:
    id: str
    name: str
    blurb: str
    proportions: dict = field(default_factory=dict)
    palette: dict = field(default_factory=dict)
    outfit: dict = field(default_factory=dict)

    def props(self) -> dict:
        p = dict(BASE_PROPORTIONS)
        p.update(self.proportions)
        return p

    def colors(self) -> dict:
        c = dict(BASE_PALETTE)
        c.update(self.palette)
        return c

    def flag(self, key: str, default=False):
        return self.outfit.get(key, default)


# --------------------------------------------------------------- A: Emberveil
EMBERVEIL = Design(
    id="emberveil",
    name="Emberveil",
    blurb="Open jacket, trailing neck scarf. Cool slate with one ember accent.",
    proportions={},
    palette={},
    outfit={"torso": "open_jacket", "sleeves": "full", "neck": "scarf",
            "legs": "wrapped", "feet": "sandal", "head_gear": "headband",
            "hair": "spiky"},
)

# -------------------------------------------------------------- B: Ashen Hood
ASHENHOOD = Design(
    id="ashenhood",
    name="Ashen Hood",
    blurb="Hooded cloak over a wrapped tunic. Charcoal with pale jade.",
    proportions={"shin": 66.0, "thigh": 68.0, "torso": 88.0, "head_h": 58.0,
                 "head_w": 46.0, "bulk": 0.92, "shoulder_x": 32.0},
    palette={
        "jacket": (48, 50, 56, 255), "jacket_shade": (33, 35, 41, 255),
        "jacket_light": (68, 71, 79, 255),
        "pants": (60, 62, 68, 255), "pants_shade": (42, 44, 49, 255),
        "accent": (126, 196, 168, 255), "accent_shade": (84, 146, 123, 255),
        "scarf": (126, 196, 168, 255), "scarf_shade": (84, 146, 123, 255),
        "wrap": (196, 190, 176, 255), "wrap_shade": (158, 152, 139, 255),
        "hair": (58, 52, 48, 255), "hair_shade": (38, 34, 32, 255),
        "hair_light": (86, 77, 70, 255),
        "iris": (143, 199, 176, 255), "iris_dark": (92, 143, 123, 255),
    },
    outfit={"torso": "cloak", "sleeves": "full", "neck": "hood_collar",
            "legs": "plain", "feet": "boot", "head_gear": "hood",
            "hair": "flat"},
)

# -------------------------------------------------------------- C: Stormplate
STORMPLATE = Design(
    id="stormplate",
    name="Stormplate",
    blurb="Plated flak vest, bare arms, guarded shins. Deep teal and brass.",
    proportions={"shin": 58.0, "thigh": 60.0, "torso": 82.0, "head_h": 62.0,
                 "head_w": 51.0, "bulk": 1.18, "shoulder_x": 39.0,
                 "hip_x": 20.0, "upper_arm": 52.0, "forearm": 46.0},
    palette={
        "jacket": (34, 66, 72, 255), "jacket_shade": (22, 47, 53, 255),
        "jacket_light": (52, 90, 97, 255),
        "pants": (46, 56, 60, 255), "pants_shade": (32, 40, 44, 255),
        "accent": (214, 160, 70, 255), "accent_shade": (164, 118, 46, 255),
        "metal": (206, 175, 112, 255), "metal_shade": (148, 120, 70, 255),
        "scarf": (214, 160, 70, 255), "scarf_shade": (164, 118, 46, 255),
        "hair": (36, 33, 30, 255), "hair_shade": (23, 21, 19, 255),
        "hair_light": (62, 56, 50, 255),
        "iris": (206, 175, 112, 255), "iris_dark": (148, 120, 70, 255),
    },
    outfit={"torso": "plated_vest", "sleeves": "short", "neck": "none",
            "legs": "guarded", "feet": "sandal", "head_gear": "headband",
            "hair": "spiky"},
)

# ------------------------------------------------------------- D: Duskrunner
DUSKRUNNER = Design(
    id="duskrunner",
    name="Duskrunner",
    blurb="Long open coat, sleeveless, high collar. Near-black with crimson.",
    proportions={"shin": 68.0, "thigh": 70.0, "torso": 86.0, "head_h": 57.0,
                 "head_w": 46.0, "bulk": 0.90, "shoulder_x": 33.0},
    palette={
        "jacket": (30, 29, 36, 255), "jacket_shade": (19, 18, 24, 255),
        "jacket_light": (49, 47, 58, 255),
        "pants": (41, 40, 48, 255), "pants_shade": (28, 27, 34, 255),
        "accent": (190, 48, 58, 255), "accent_shade": (140, 32, 42, 255),
        "scarf": (190, 48, 58, 255), "scarf_shade": (140, 32, 42, 255),
        "wrap": (62, 60, 70, 255), "wrap_shade": (44, 43, 51, 255),
        "hair": (223, 220, 228, 255), "hair_shade": (178, 175, 188, 255),
        "hair_light": (245, 244, 248, 255),
        "iris": (190, 70, 78, 255), "iris_dark": (134, 42, 50, 255),
        "sandal": (36, 34, 40, 255), "sandal_shade": (24, 23, 28, 255),
    },
    outfit={"torso": "long_coat", "sleeves": "none", "neck": "high_collar",
            "legs": "plain", "feet": "boot", "head_gear": "none",
            "hair": "long_tied"},
)

ALL = [EMBERVEIL, ASHENHOOD, STORMPLATE, DUSKRUNNER]
BY_ID = {d.id: d for d in ALL}


def derive_metrics(design: Design) -> dict:
    """Joint heights and bone table derived from segment lengths."""
    p = design.props()
    b = p["bulk"]
    joints = {}
    joints["ankle"] = p["ankle"]
    joints["knee"] = joints["ankle"] + p["shin"]
    joints["hip"] = joints["knee"] + p["thigh"]
    joints["waist"] = joints["hip"] + p["pelvis"]
    joints["chest"] = joints["waist"] + p["torso"] * 0.63
    joints["shoulder"] = joints["waist"] + p["torso"]
    joints["neck"] = joints["shoulder"] + p["neck"] * 0.65
    joints["head_base"] = joints["shoulder"] + p["neck"]
    joints["head_top"] = joints["head_base"] + p["head_h"]
    bones = {
        "upper_arm": (p["upper_arm"], 12.0 * b, 9.5 * b),
        "forearm": (p["forearm"], 10.5 * b, 7.0 * b),
        "hand": (p["hand"], 8.6 * b, 6.4 * b),
        "thigh": (p["thigh"], 18.5 * b, 12.5 * b),
        "shin": (p["shin"], 13.0 * b, 8.2 * b),
    }
    return {
        "joints": joints,
        "bones": bones,
        "shoulder_x": p["shoulder_x"],
        "hip_x": p["hip_x"],
        "bulk": b,
        "head": {"height": p["head_h"], "width": p["head_w"]},
        "torso": {"length": p["torso"], "waist_r": 22.0 * b, "chest_r": 34.0 * b},
        "pelvis": {"length": p["pelvis"], "top_r": 22.0 * b, "bottom_r": 20.0 * b},
        "foot": {"toe": 30.0 * b, "heel": 11.0 * b, "height": 14.0},
    }

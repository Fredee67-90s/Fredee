"""
Kagerai - single source of truth for character rig metrics and art palette.

Both the art generator (tools/artgen/generate_character_art.py) and the engine
rig (src/character/rig/) consume these numbers, which is why generated parts can
never be misaligned against bones: the art IS the rig.

Coordinate space ("rig space"):
  * origin  = ground contact point between the feet
  * +x      = character forward (character authored facing right)
  * -y      = up   (Godot screen convention: +y is down)
Every value is in design pixels at the 1920x1080 reference viewport.
"""

# ---------------------------------------------------------------- proportions
# Joint heights above ground (positive numbers, converted to -y in engine).
JOINTS = {
    "ankle":     14.0,
    "knee":      76.0,
    "hip":      142.0,
    "waist":    158.0,
    "chest":    212.0,
    "shoulder": 244.0,
    "neck":     252.0,
    "head_base":256.0,
    "head_top": 316.0,
}

# Lateral offsets (half-widths) from the character centre line.
SHOULDER_X = 26.0
HIP_X      = 17.0

BONES = {
    # name:        (length, proximal_radius, distal_radius)
    "upper_arm":   (58.0, 11.0,  9.0),
    "forearm":     (52.0,  9.5,  7.0),
    "hand":        (19.0,  8.2,  6.2),
    "thigh":       (66.0, 17.0, 12.0),
    "shin":        (62.0, 12.0,  8.5),
}

FOOT = {"toe": 30.0, "heel": 11.0, "height": 14.0}
TORSO = {"length": 86.0, "waist_r": 21.0, "chest_r": 30.0}
PELVIS = {"length": 16.0, "top_r": 21.0, "bottom_r": 19.0}
HEAD = {"height": 60.0, "width": 46.0}

CHARACTER_HEIGHT = JOINTS["head_top"]

# -------------------------------------------------------------------- palette
# Deliberate, limited palette: cool slate/indigo costume, warm neutral skin,
# one saturated ember accent used sparingly so the eye always finds the fighter.
PALETTE = {
    "outline":        (26, 24, 33, 255),
    "outline_soft":   (40, 38, 52, 255),

    "skin":           (240, 198, 161, 255),
    "skin_shade":     (211, 157, 118, 255),
    "skin_light":     (250, 221, 193, 255),

    "hair":           (43, 47, 58, 255),
    "hair_shade":     (27, 30, 39, 255),
    "hair_light":     (69, 76, 94, 255),

    "jacket":         (46, 58, 82, 255),
    "jacket_shade":   (31, 40, 59, 255),
    "jacket_light":   (64, 79, 108, 255),

    "pants":          (57, 65, 79, 255),
    "pants_shade":    (40, 47, 58, 255),

    "wrap":           (205, 193, 173, 255),
    "wrap_shade":     (168, 155, 136, 255),

    "sandal":         (58, 54, 48, 255),
    "sandal_shade":   (41, 38, 34, 255),

    "metal":          (185, 194, 204, 255),
    "metal_shade":    (124, 135, 147, 255),

    "accent":         (226, 112, 58, 255),
    "accent_shade":   (176, 80, 38, 255),

    "scarf":          (199, 80, 46, 255),
    "scarf_shade":    (150, 56, 32, 255),

    "eye_white":      (247, 247, 250, 255),
    "iris":           (72, 139, 150, 255),
    "iris_dark":      (44, 94, 107, 255),
}

# Far-side limbs are tinted down at runtime rather than redrawn: one texture,
# two reads, and depth stays readable at any animation pose.
FAR_SIDE_TINT = (0.60, 0.63, 0.72, 1.0)
# Near-side limbs lift a touch so a dark sleeve does not vanish into a dark
# torso. Two modulate values, no extra textures, and depth stays readable.
NEAR_SIDE_TINT = (1.09, 1.07, 1.04, 1.0)

OUTLINE_WIDTH = 2.1
SUPERSAMPLE = 4

# Textures render at 2x design pixels so edges stay crisp on HD phone panels.
# The engine divides by this, so rig maths stays in design pixels throughout.
ART_SCALE = 2.0

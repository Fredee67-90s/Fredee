"""Animation definitions, transcribed from the labels printed on the sheets.

Every entry is verified by eye against the sheet before it is listed here.
`rows` are (y0, y1) bands in the ORIGINAL sheet.
`frames` are explicit (x0, x1) ranges inside that band, in the sheet's own order.
Nothing here is invented: if a label is unclear the animation is left out and
raised with the designer instead.

STAGE 2 (movement) is filled in.  Later stages are appended as they are verified.
"""

NARUTO = {
    # --- Idle -------------------------------------------------------------
    "idle": dict(folder="Idle", label="STANCE", band=(575, 647), loop=True, fps=8,
                 frames=[(7, 56), (62, 112), (115, 167), (170, 222), (223, 279), (279, 331)]),
    # --- Movement ---------------------------------------------------------
    "walk": dict(folder="Movement", label="WALK", band=(755, 825), loop=True, fps=10,
                 frames=[(8, 54), (62, 114), (126, 174), (183, 228), (243, 295), (307, 349)]),
    "run": dict(folder="Movement", label="RUN", band=(669, 722), loop=True, fps=14,
                frames=[(7, 75), (80, 146), (152, 205), (211, 279), (284, 350), (356, 409)]),
    # --- Jump -------------------------------------------------------------
    "jump": dict(folder="Jump", label="JUMP", band=(944, 1015), loop=False, fps=12,
                 frames=[(8, 53), (59, 110), (116, 175), (183, 228), (240, 276)]),
    # --- Dash -------------------------------------------------------------
    "dash": dict(folder="Dash", label="DASH", band=(863, 925), loop=False, fps=14,
                 frames=[(7, 68), (74, 142), (148, 195)]),
    # --- Defence ----------------------------------------------------------
    "guard": dict(folder="Combat", label="GUARD", band=(944, 1015), loop=False, fps=10,
                  frames=[(327, 379)]),
}

SASUKE = {
    "idle": dict(folder="Idle", label="STANCE", band=(270, 359), loop=True, fps=8,
                 frames=[(9, 51), (63, 105), (117, 159), (172, 214)]),
    "run": dict(folder="Movement", label="RUN", band=(371, 439), loop=True, fps=14,
                frames=[(6, 72), (77, 139), (144, 203), (208, 273), (278, 339), (344, 403)]),
    "jump": dict(folder="Jump", label="JUMP", band=(555, 631), loop=False, fps=12,
                 frames=[(6, 59), (80, 149), (168, 218), (234, 285), (302, 338)]),
    "dash": dict(folder="Dash", label="DASH", band=(465, 531), loop=False, fps=14,
                 frames=[(6, 54), (60, 105), (111, 162)]),
    "guard": dict(folder="Combat", label="GUARD", band=(555, 631), loop=False, fps=10,
                  frames=[(458, 508), (525, 572)]),
}

# Sasuke has no WALK animation on his sheet.  Not invented - raised with the designer.

CHARACTERS = {"Naruto": NARUTO, "Sasuke": SASUKE}

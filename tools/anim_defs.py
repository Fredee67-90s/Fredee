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

    # --- Combat (Stage 4) -------------------------------------------------
    # ATTACK COMBO, read left to right across its four sheet rows.
    "light1": dict(folder="Combat", label="ATTACK COMBO (hit 1)", band=(1537, 1607), loop=False, fps=18,
                   align="feet", frames=[(7, 55), (61, 139), (145, 221)]),
    "light2": dict(folder="Combat", label="ATTACK COMBO (hit 2)", band=(1537, 1607), loop=False, fps=18,
                   align="feet", frames=[(255, 308), (314, 395), (401, 480), (485, 532)]),
    "light3": dict(folder="Combat", label="ATTACK COMBO (hit 3)", band=(1706, 1775), loop=False, fps=18,
                   align="feet", frames=[(9, 55), (61, 108), (113, 172), (178, 234), (240, 287)]),
    "light4": dict(folder="Combat", label="ATTACK COMBO (hit 4)", band=(1786, 1851), loop=False, fps=18,
                   align="feet", frames=[(10, 46), (57, 91), (98, 139), (154, 208), (214, 281)]),
    "strong": dict(folder="Combat", label="STRONG ATTACK", band=(2052, 2144), loop=False, fps=15,
                   align="feet", frames=[(5, 68), (83, 161), (168, 220), (228, 330), (347, 448), (468, 576), (582, 629)]),
    "strong_forward": dict(folder="Combat", label="STRONG ATTACK (FORWARD)", band=(2176, 2244), loop=False, fps=15,
                   align="feet", frames=[(5, 61), (70, 138), (145, 205), (221, 268)]),
    "strong_up": dict(folder="Combat", label="STRONG ATTACK (UP)", band=(2262, 2346), loop=False, fps=15,
                   align="feet", frames=[(6, 56), (62, 117), (130, 185), (202, 257), (276, 322)]),
    "strong_down": dict(folder="Combat", label="STRONG ATTACK (DOWN)", band=(2381, 2458), loop=False, fps=15,
                   align="feet", frames=[(9, 48), (55, 114), (127, 179), (196, 253)]),
    # --- Air combat --------------------------------------------------------
    "air_attack": dict(folder="AirCombat", label="ATTACK COMBO (AIR), first row", band=(1876, 1944), loop=False, fps=16,
                   frames=[(11, 53), (59, 115), (121, 174), (221, 268), (273, 344), (350, 398), (404, 448)]),
    "strong_air": dict(folder="AirCombat", label="STRONG ATTACK (AIR)", band=(2505, 2562), loop=False, fps=15,
                   frames=[(7, 45), (55, 97), (115, 149), (205, 272), (280, 347), (357, 424)]),
    # --- Hit reactions -----------------------------------------------------
    # SPECIAL MOVE 1 (WEAK): RASENGAN - label read at y2698.
    # The label covers TWO complete versions of the move, not one sequence:
    #   row 1 x11-322   a clone stands with him and shapes the sphere (4)
    #   row 1 x358-757  he charges in holding it (6)
    #   row 2 x18-335   the thrust (4)
    #   row 2 x364-537  front-on, both hands cupped: he forms it alone (3)
    # So the clone version is charge+run+thrust and the solo version is the
    # front-on charge plus the same thrust.  Both end on the shared strike
    # frames; nothing is reordered within a row.
    "rasengan_clone": dict(folder="SpecialMoves",
        label="SPECIAL MOVE 1 (WEAK): RASENGAN - clone-assisted",
        band=(2739, 2806), loop=False, fps=16, align="feet",
        segments=[
            # The real Naruto is the RIGHT figure: he is the one left standing
            # when the clone goes, so the anchor must ignore the clone.
            dict(band=(2739, 2806), anchor="right", foot_rows=4,
                 frames=[(11, 82), (88, 162), (168, 242), (248, 322)]),
            # A run cycle reads best centred: feet-anchoring would swing the
            # body back and forth by a stride's width each frame.
            dict(band=(2739, 2806), align="center",
                 frames=[(358, 418), (431, 484), (501, 553), (561, 621),
                         (634, 687), (705, 757)]),
            dict(band=(2858, 2924),
                 frames=[(18, 76), (82, 163), (169, 250), (256, 335)]),
        ],
        frames=[]),
    "rasengan_solo": dict(folder="SpecialMoves",
        label="SPECIAL MOVE 1 (WEAK): RASENGAN - solo",
        band=(2858, 2924), loop=False, fps=16, align="feet",
        segments=[
            dict(band=(2858, 2924), frames=[(364, 417), (424, 477), (484, 537)]),
            dict(band=(2858, 2924), frames=[(18, 76), (82, 163), (169, 250), (256, 335)]),
        ],
        frames=[]),
    # The blue sphere from the same label's FX row.  The band starts at 2958,
    # below the white bracket the artist drew at y2953-2956 to group the two
    # swirl frames: that mark is an annotation, not artwork.  The second box
    # holds two spheres that touch; they are split at the column minimum,
    # x59/60.  The row's last two boxes, x97-127 and x133-163, are open chakra
    # wisps with no ball - a dissipation set, not part of the held sphere, so
    # they are left out until there is somewhere to play them.
    "rasengan_fx": dict(folder="Effects", label="SPECIAL MOVE 1 (WEAK): RASENGAN - sphere FX",
        band=(2958, 2993), loop=True, fps=12, align="center",
        frames=[(6, 29), (35, 59), (60, 91)]),
    "hurt": dict(folder="Combat", label="TAKING DAMAGE", band=(1048, 1117), loop=False, fps=14,
                 align="feet", frames=[(7, 60), (66, 114)]),
    "hurt_special": dict(folder="Combat", label="TAKING SPECIAL DAMAGE", band=(1048, 1117), loop=False, fps=14,
                 align="feet", frames=[(188, 223), (229, 279), (285, 350)]),
    "hurt_heavy": dict(folder="Combat", label="TAKING HEAVY DAMAGE 1", band=(1145, 1213), loop=False, fps=13,
                 frames=[(7, 72), (78, 136)]),
    "hurt_heavy2": dict(folder="Combat", label="TAKING HEAVY DAMAGE 2", band=(1145, 1213), loop=False, fps=13,
                 frames=[(197, 246), (252, 287)]),
    "hurt_heavy3": dict(folder="Combat", label="TAKING HEAVY DAMAGE 3", band=(1145, 1213), loop=False, fps=13,
                 frames=[(387, 437)]),
    "knockdown": dict(folder="Combat", label="KNOCKED DOWN", band=(1243, 1302), loop=False, fps=11,
                 frames=[(7, 65), (71, 139), (145, 220), (232, 270), (274, 336), (346, 391)]),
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

    # --- Combat (Stage 4) -------------------------------------------------
    # The blue sheet's ATTACK COMBO is three sword sequences, not four.
    "light1": dict(folder="SwordCombat", label="ATTACK COMBO (hit 1)", band=(973, 1048), loop=False, fps=18,
                   align="feet", frames=[(22, 68), (83, 171), (178, 267), (276, 325), (350, 396)]),
    "light2": dict(folder="SwordCombat", label="ATTACK COMBO (hit 2)", band=(1077, 1150), loop=False, fps=18,
                   align="feet", frames=[(19, 62), (80, 134), (161, 214), (235, 322), (335, 409), (423, 469)]),
    "light3": dict(folder="SwordCombat", label="ATTACK COMBO (hit 3)", band=(1173, 1247), loop=False, fps=18,
                   align="feet", frames=[(28, 75), (93, 148), (164, 227), (238, 325), (329, 435), (445, 516), (533, 596), (603, 649)]),
    "strong": dict(folder="Combat", label="STRONG ATTACK", band=(1508, 1574), loop=False, fps=14,
                   align="feet", frames=[(7, 55), (70, 131)]),
    "strong_forward": dict(folder="SwordCombat", label="STRONG ATTACK (FORWARD)", band=(1625, 1698), loop=False, fps=15,
                   align="feet", frames=[(15, 84), (100, 198), (206, 327), (337, 449), (459, 523), (549, 595)]),
    "strong_up": dict(folder="Combat", label="STRONG ATTACK (UP)", band=(1733, 1809), loop=False, fps=15,
                   align="feet", frames=[(17, 94), (112, 161), (167, 216), (222, 273), (279, 322), (328, 371)]),
    "strong_down": dict(folder="SwordCombat", label="STRONG ATTACK (DOWN)", band=(1845, 1933), loop=False, fps=15,
                   align="feet", frames=[(7, 62), (84, 142), (157, 223), (239, 341), (358, 447)]),
    "strong_back": dict(folder="SwordCombat", label="STRONG ATTACK (BACK)", band=(1960, 2034), loop=False, fps=15,
                   align="feet", frames=[(16, 63), (74, 145), (153, 234), (247, 328), (333, 387), (393, 445), (451, 497), (503, 545)]),
    # --- Air combat --------------------------------------------------------
    "air_attack": dict(folder="AirCombat", label="ATTACK COMBO (AIR), first row", band=(1290, 1362), loop=False, fps=16,
                   frames=[(17, 68), (77, 160), (165, 246), (285, 347), (365, 465), (471, 569)]),
    # --- Hit reactions -----------------------------------------------------
    "hurt": dict(folder="Combat", label="TAKING DAMAGE", band=(656, 732), loop=False, fps=14,
                 align="feet", frames=[(6, 55), (60, 105), (111, 162)]),
    "hurt_special": dict(folder="Combat", label="TAKING SPECIAL DAMAGE", band=(656, 732), loop=False, fps=14,
                 align="feet", frames=[(241, 269), (275, 313), (322, 356)]),
    "hurt_heavy": dict(folder="Combat", label="TAKING HEAVY DAMAGE 1", band=(768, 843), loop=False, fps=13,
                 frames=[(16, 56), (62, 131), (135, 202)]),
    "hurt_heavy2": dict(folder="Combat", label="TAKING HEAVY DAMAGE 2", band=(768, 843), loop=False, fps=13,
                 frames=[(269, 319), (325, 373)]),
    "hurt_heavy3": dict(folder="Combat", label="TAKING HEAVY DAMAGE 3", band=(768, 843), loop=False, fps=13,
                 frames=[(435, 495)]),
    "knockdown": dict(folder="Combat", label="KNOCKED DOWN", band=(863, 932), loop=False, fps=11,
                 frames=[(6, 78), (84, 159), (165, 241), (261, 298), (322, 401), (419, 493), (506, 568), (584, 635)]),
}

# Sasuke has no WALK animation on his sheet.  Not invented - raised with the designer.

CHARACTERS = {"Naruto": NARUTO, "Sasuke": SASUKE}

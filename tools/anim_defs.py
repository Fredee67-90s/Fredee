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
    # The Rasengan sphere now comes off the effects sheet the designer sent,
    # not the small one drawn on Naruto's own sheet.  Same move, better ball.
    "rasengan_fx": dict(folder="Effects", downscale=2, label="Rasengan - spinning sphere",
        sheet="rasengan_fx", band=(106, 154), loop=True, fps=18,
        align="center", vcenter=True,
        frames=[(7, 55), (58, 106), (108, 154), (160, 201)]),
    "rasengan_fade": dict(folder="Effects", downscale=2, label="Rasengan - sphere dying away",
        sheet="rasengan_fx", band=(106, 154), loop=False, fps=16,
        align="center", vcenter=True,
        frames=[(208, 239), (245, 266), (271, 287)]),
    "rasengan_shock": dict(folder="Effects", downscale=2, label="Rasengan - impact shockwave",
        sheet="rasengan_fx", band=(154, 223), loop=False, fps=20,
        align="center", vcenter=True,
        frames=[(220, 240), (250, 276), (288, 319), (328, 363),
                (372, 408), (419, 448), (462, 483)]),
    "rasengan_fx_sheet": dict(folder="Effects",
        label="SPECIAL MOVE 1 (WEAK): RASENGAN - sphere FX (original sheet)",
        band=(2958, 2993), loop=True, fps=12, align="center",
        frames=[(6, 29), (35, 59), (60, 91)]),
    "kage_bunshin": dict(folder="SpecialMoves",
        label="SPECIAL MOVE 2 (WEAK/STRONG): KAGE BUNSHIN NO JUTSU",
        band=(3031, 3096), loop=False, fps=14, align="feet",
        frames=[(1, 65), (76, 130), (142, 192), (217, 263),
                (296, 342), (378, 425), (461, 513), (536, 591)]),
    "kage_bunshin_smoke": dict(folder="Effects",
        label="KAGE BUNSHIN - clones splitting apart",
        band=(3159, 3202), loop=False, fps=14, align="center",
        frames=[(7, 99), (116, 226), (249, 362), (388, 489)]),
    "kage_bunshin_cloud": dict(folder="Effects",
        label="KAGE BUNSHIN - summoning smoke",
        band=(3208, 3314), loop=False, fps=14, align="feet",
        frames=[(7, 32), (48, 123), (138, 216), (233, 313), (333, 380), (390, 424)]),
    "oodama": dict(folder="SpecialMoves",
        label="SPECIAL MOVE 3 (WEAK/STRONG): RISING OODAMA RASENGAN",
        band=(3362, 3441), loop=False, fps=14, align="feet",
        frames=[(9, 48), (55, 114), (127, 179), (196, 253), (279, 324), (330, 381),
                (407, 449), (469, 531), (531, 594), (594, 657), (657, 720), (720, 783)]),
    "oodama_fx": dict(folder="Effects", downscale=2,
        label="Oodama Rasengan - giant sphere",
        sheet="rasengan_fx", band=(226, 300), loop=True, fps=14,
        align="center", vcenter=True,
        frames=[(132, 202), (211, 271), (284, 344), (356, 424)]),
    "oodama_burst": dict(folder="Effects", downscale=2,
        label="Oodama Rasengan - the sphere blowing out",
        sheet="rasengan_fx", band=(226, 300), loop=False, fps=16,
        align="center", vcenter=True,
        frames=[(437, 493), (505, 553), (565, 613), (625, 661),
                (669, 693), (699, 721), (725, 743)]),
    "oodama_fx_sheet": dict(folder="Effects",
        label="RISING OODAMA RASENGAN - sphere FX (original sheet)",
        band=(3497, 3545), loop=True, fps=12, align="center",
        frames=[(5, 28), (34, 57), (63, 90)]),
    "rasen_shuriken": dict(folder="Transformations",
        label="SPECIAL MOVE 4: FUUTON RASEN SHURIKEN",
        band=(3590, 3675), loop=False, fps=12, align="feet",
        frames=[(11, 63), (85, 137), (161, 211), (240, 290), (318, 368),
                (397, 443), (455, 510), (522, 596), (617, 666), (681, 734)]),
    "rasen_shuriken_fx": dict(folder="Effects",
        label="FUUTON RASEN SHURIKEN - spinning disc",
        band=(3699, 3760), loop=True, fps=18, align="center",
        frames=[(339, 371), (384, 415), (425, 460)]),
    "kyuubi": dict(folder="Transformations",
        label="SPECIAL MOVE 5: KYUUBI CHAKRA MODE (3 TAILS)",
        band=(3814, 3878), loop=False, fps=10, align="feet",
        segments=[
            dict(band=(3814, 3878), frames=[(15, 80), (86, 164), (170, 247)]),
            dict(band=(3885, 3959), frames=[(162, 213)]),
        ], frames=[]),
    "kyuubi_rush": dict(folder="SpecialMoves",
        label="SPECIAL MOVE 5: KYUUBI CHAKRA MODE - rushing strike",
        band=(3814, 3878), loop=False, fps=14, align="feet",
        segments=[
            dict(band=(3814, 3878), frames=[(253, 381), (387, 515)]),
            dict(band=(3885, 3959), frames=[(15, 103)]),
            # The curled spin has no feet on the ground - centre it instead.
            dict(band=(3885, 3959), align="center", frames=[(109, 156)]),
        ], frames=[]),
    "kuchiyose": dict(folder="Summons",
        label="SPECIAL MOVE 6: KUCHIYOSE NO JUTSU (GAMAKICHI)",
        band=(4066, 4140), loop=False, fps=12, align="feet",
        frames=[(26, 79), (94, 150), (168, 222), (237, 291), (307, 361)]),
    "kuchiyose_fx": dict(folder="Effects",
        label="KUCHIYOSE NO JUTSU - summoning seal",
        band=(4066, 4140), loop=False, fps=12, align="center",
        frames=[(396, 486)]),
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

    # --- Special moves ----------------------------------------------------
    # SPECIAL MOVE 1 (WEAK/STRONG): KATON - label read at y2192.
    # Four hand seals, then he leans in and breathes, then straightens up.
    # The row carries three more frames at x367-544 (upright, then shouting
    # with the Sharingan lit, then a turning leap) that do not continue this
    # move; they are left unassigned rather than guessed at.
    "katon": dict(folder="SpecialMoves", label="SPECIAL MOVE 1 (WEAK/STRONG): KATON",
        band=(2215, 2296), loop=False, fps=14, align="feet",
        frames=[(8, 44), (50, 86), (92, 131), (137, 177),
                (183, 238), (244, 300), (306, 351)]),
    # The flame itself comes from the author's separate "Katon no jutsu" set
    # at y5486, whose lower row is the jet shape.  The six flames are drawn
    # touching, so they are split at the column minima between them.
    "katon_fx": dict(folder="Effects", label="Katon no jutsu - flame jet",
        band=(5672, 5725), loop=True, fps=16, align="center",
        frames=[(7, 68), (68, 128), (128, 181), (181, 240), (240, 302), (302, 378)]),

    # SPECIAL MOVE 2 (WEAK/STRONG): CHIDORI - label read at y2306.
    # Seal, then two crouching charge frames with the lightning building over
    # his arm, a lunging thrust, then the arm held out as it discharges.
    "chidori": dict(folder="SpecialMoves", label="SPECIAL MOVE 2 (WEAK/STRONG): CHIDORI",
        band=(2355, 2428), loop=False, fps=15, align="feet",
        frames=[(14, 68), (81, 138), (147, 210), (226, 295),
                (306, 342), (360, 425), (427, 498), (511, 564)]),

    # SPECIAL MOVE 3 (WEAK/STRONG): KIRIN - label read at y2446.
    # Four seals, both hands out, then the arm goes up to call it down and
    # swings through.  Kept in sheet order.
    "kirin": dict(folder="SpecialMoves", label="SPECIAL MOVE 3 (WEAK/STRONG): KIRIN",
        band=(2468, 2548), loop=False, fps=14, align="feet",
        frames=[(5, 41), (47, 83), (89, 128), (134, 174), (180, 226), (232, 279),
                (298, 336), (346, 385), (393, 429), (435, 493), (499, 556)]),

    # SPECIAL MOVE 5 (WEAK): TSUKUYOMI OR AMATERASU - label read at y2559.
    # The author did not settle on which, so the move keeps the sheet's own
    # wording in its label and is built as what the frames show: a seal and a
    # held stare, with the Mangekyou drawn on the same row as its effect.
    # SPECIAL MOVE 4 is not printed anywhere on this sheet.
    "tsukuyomi": dict(folder="SpecialMoves",
        label="SPECIAL MOVE 5 (WEAK): TSUKUYOMI OR AMATERASU",
        band=(2582, 2660), loop=False, fps=10, align="feet",
        frames=[(18, 54), (60, 96), (105, 141), (150, 186)]),
    "tsukuyomi_fx": dict(folder="Effects",
        label="SPECIAL MOVE 5 - Mangekyou", band=(2582, 2660), loop=False,
        fps=8, align="center", frames=[(201, 249)]),
}

# Sasuke has no WALK animation on his sheet.  Not invented - raised with the designer.


ITADORI = {
    # Sheet A, "ITADORI" on its own name plate.  A Jump-Ultimate-Stars style
    # sheet: B is the normal attacks, Y the specials (they carry the cursed
    # energy effects), and the labels name every row.
    "idle": dict(folder="Idle", label="Stand", band=(390, 442), loop=True, fps=8,
        align="feet", frames=[(22, 57), (77, 112), (132, 167), (187, 222)]),
    # The row's own "Run:" and "Dash:" labels sit at y450-465, above the
    # sprites - the band starts below them so no text is cut in as artwork.
    "run": dict(folder="Movement", label="Run", band=(470, 519), loop=True, fps=14,
        align="feet", frames=[(17, 59), (78, 118), (134, 171), (192, 222),
                              (241, 279), (295, 336), (357, 396), (411, 441)]),
    "dash": dict(folder="Dash", label="Dash", band=(470, 519), loop=False, fps=14,
        align="feet", frames=[(495, 542), (561, 609)]),
    "jump": dict(folder="Jump", label="Jump", band=(541, 615), loop=False, fps=12,
        align="feet", frames=[(17, 52), (71, 110), (127, 160), (186, 215),
                              (232, 266), (283, 312)]),
    "guard": dict(folder="Combat", label="Guard", band=(645, 697), loop=False, fps=10,
        align="feet", frames=[(21, 54), (70, 104), (124, 157)]),
    "hurt": dict(folder="Combat", label="Hit", band=(740, 796), loop=False, fps=12,
        align="feet", frames=[(20, 57), (82, 118), (145, 184), (211, 243)]),
    "knockdown": dict(folder="Combat", label="Down", band=(740, 796), loop=False,
        fps=12, align="feet",
        frames=[(307, 366), (381, 417), (451, 506), (536, 559), (572, 621),
                (636, 687), (710, 744), (770, 799)]),
    "ultimate": dict(folder="Transformations", label="Ultimate Action",
        band=(857, 912), loop=False, fps=12, align="feet",
        frames=[(21, 54), (71, 104), (120, 161), (175, 216), (237, 342),
                (359, 415), (425, 481), (489, 545), (554, 609), (630, 680),
                (695, 743), (760, 793), (814, 847)]),
    "light1": dict(folder="Combat", label="B", band=(948, 1003), loop=False, fps=14,
        align="feet", frames=[(24, 55), (71, 111), (127, 171), (182, 218)]),
    "strong_forward": dict(folder="Combat", label="Forward + B",
        band=(1042, 1112), loop=False, fps=14, align="feet",
        frames=[(17, 64), (76, 114), (131, 173), (179, 223), (242, 298),
                (303, 357), (365, 398)]),
    "strong_up": dict(folder="Combat", label="Up + B", band=(1136, 1192),
        loop=False, fps=14, align="feet",
        frames=[(15, 54), (57, 102), (119, 147), (166, 198), (219, 256),
                (281, 317), (338, 371)]),
    "strong_down": dict(folder="Combat", label="Down + B", band=(1223, 1279),
        loop=False, fps=14, align="feet",
        frames=[(21, 56), (72, 107), (126, 162), (181, 227), (243, 287),
                (304, 340)]),
    "cursed_jab": dict(folder="SpecialMoves", label="Y", band=(1336, 1386),
        loop=False, fps=14, align="feet",
        frames=[(21, 57), (65, 103), (111, 150), (160, 216), (221, 278),
                (282, 336), (344, 377)]),
    "cursed_beam": dict(folder="SpecialMoves", label="Forward + Y",
        band=(1445, 1496), loop=False, fps=14, align="feet",
        frames=[(22, 58), (66, 104), (112, 151), (176, 267), (297, 364),
                (384, 441), (446, 503), (508, 562), (570, 603)]),
    "cursed_rise": dict(folder="SpecialMoves", label="Up + Y", band=(1521, 1644),
        loop=False, fps=14, align="feet",
        frames=[(23, 57), (65, 103), (119, 170), (179, 206), (228, 255),
                (276, 304), (324, 344), (368, 387), (415, 445), (462, 489),
                (505, 542)]),
    "cursed_slam": dict(folder="SpecialMoves", label="Down + Y", band=(1714, 1771),
        loop=False, fps=14, align="feet",
        frames=[(24, 57), (72, 108), (120, 162), (166, 210), (220, 279),
                (296, 326), (339, 377)]),
    "air_attack": dict(folder="AirCombat", label="Jump + B", band=(1821, 1875),
        loop=False, fps=14, align="feet",
        frames=[(29, 57), (75, 108), (132, 182), (205, 249), (273, 309)]),
    "strong_air": dict(folder="AirCombat", label="Jump + Y", band=(1938, 2002),
        loop=False, fps=14, align="feet",
        frames=[(24, 63), (78, 108), (128, 180), (200, 253), (272, 305),
                (325, 358), (373, 406), (422, 461), (473, 517), (527, 586),
                (603, 633)]),
}



SASUKE_CLOAK = {
    # Every band here starts BELOW its row's printed label.  The labels on this
    # sheet sit only a couple of pixels above the sprites, so a band that began
    # at the row's first pixel cut the label in as artwork - "TAKING DAMAGE"
    # was turning up floating in the sky mid-match.
    # Sheet D, signed "BY: PEDRO DIAMOND": the adult Sasuke in the black
    # cloak.  Every row carries its own label and they use the same wording
    # as the first Sasuke sheet, so nothing here is guessed.
    # The row labels sit at the top of two of these bands, so those start
    # below the text rather than cutting "STANCE" and "JUMP" in as artwork.
    "idle": dict(folder="Idle", label="STANCE", band=(160, 225), loop=True, fps=8,
        align="feet", frames=[(4, 38), (45, 73), (84, 112), (125, 153), (166, 193)]),
    "run": dict(folder="Movement", label="RUN", band=(257, 303), loop=True, fps=14,
        align="feet", frames=[(5, 55), (71, 121), (134, 183), (189, 240),
                              (252, 302), (321, 366)]),
    "dash": dict(folder="Dash", label="DASH", band=(329, 393), loop=False, fps=16,
        align="feet", frames=[(6, 33), (49, 67), (85, 138)]),
    "jump": dict(folder="Jump", label="JUMP", band=(410, 476), loop=False, fps=12,
        align="feet", frames=[(3, 43), (47, 87), (93, 137)]),
    "guard": dict(folder="Combat", label="GUARD", band=(410, 476), loop=False,
        fps=10, align="feet", frames=[(304, 353), (356, 406)]),
    "hurt": dict(folder="Combat", label="TAKING DAMAGE", band=(492, 558),
        loop=False, fps=13, align="feet", frames=[(4, 80), (89, 125)]),
    "hurt_special": dict(folder="Combat", label="TAKING SPECIAL DAMAGE",
        band=(492, 558), loop=False, fps=13, align="feet",
        frames=[(184, 253), (256, 306)]),
    "hurt_heavy": dict(folder="Combat", label="TAKING HEAVY DAMAGE 1",
        band=(594, 657), loop=False, fps=12, align="feet", frames=[(0, 111)]),
    "hurt_heavy2": dict(folder="Combat", label="TAKING HEAVY DAMAGE 2",
        band=(594, 657), loop=False, fps=12, align="feet", frames=[(183, 288)]),
    "hurt_heavy3": dict(folder="Combat", label="TAKING HEAVY DAMAGE 3",
        band=(594, 657), loop=False, fps=12, align="feet", frames=[(342, 447)]),
    # This sheet has no KNOCKED DOWN row of its own; heavy damage 1 is the
    # only sequence that ends on the floor, so it stands in for the fall.
    "knockdown": dict(folder="Combat", label="TAKING HEAVY DAMAGE 1 (floor)",
        band=(594, 657), loop=False, fps=10, align="feet", frames=[(0, 111)]),
    "light1": dict(folder="SwordCombat", label="ATTACK (COMBO) 1",
        band=(685, 749), loop=False, fps=15, align="feet",
        frames=[(8, 97), (113, 194), (224, 302)]),
    "light2": dict(folder="SwordCombat", label="ATTACK (COMBO) 2",
        band=(755, 817), loop=False, fps=15, align="feet",
        frames=[(9, 56), (70, 183), (196, 284)]),
    "light3": dict(folder="SwordCombat", label="ATTACK (COMBO) 3",
        band=(829, 893), loop=False, fps=15, align="feet",
        frames=[(24, 74), (86, 175), (182, 280)]),
    "air_attack": dict(folder="AirCombat", label="ATTACK COMBO (AIR)",
        band=(923, 986), loop=False, fps=14, align="feet",
        frames=[(2, 49), (49, 99), (103, 149)]),
    "strong": dict(folder="SwordCombat", label="STRONG ATTACK", band=(1009, 1073),
        loop=False, fps=13, align="feet",
        frames=[(8, 75), (75, 167), (174, 272)]),
    # The four directional strongs are drawn as throws: the sheet puts the
    # other fighter into the frames, so they are kept exactly as drawn.
    "strong_forward": dict(folder="SwordCombat", label="STRONG ATTACK (FORWARD)",
        band=(1116, 1174), loop=False, fps=12, align="feet",
        frames=[(9, 70), (104, 167), (204, 288), (304, 381), (390, 462)]),
    "strong_up": dict(folder="SwordCombat", label="STRONG ATTACK (UP)",
        band=(1215, 1266), loop=False, fps=12, align="feet",
        frames=[(3, 88), (121, 215), (244, 337)]),
    "strong_down": dict(folder="SwordCombat", label="STRONG ATTACK (DOWN)",
        band=(1291, 1352), loop=False, fps=12, align="feet",
        frames=[(5, 68), (106, 169), (209, 281)]),
    "strong_back": dict(folder="SwordCombat", label="STRONG ATTACK (BACK)",
        band=(1384, 1438), loop=False, fps=12, align="feet",
        frames=[(3, 72), (90, 164), (174, 344)]),
    "katon": dict(folder="SpecialMoves", label="SPECIAL MOVE 1 (WEAK/STRONG): KATON",
        band=(1568, 1632), loop=False, fps=13, align="feet",
        frames=[(5, 55), (64, 114), (130, 179)]),
    "chidori": dict(folder="SpecialMoves",
        label="SPECIAL MOVE 2 (WEAK/STRONG): CHIDORI", band=(1678, 1734),
        loop=False, fps=14, align="feet",
        frames=[(2, 56), (65, 118), (130, 180), (196, 246), (259, 308), (318, 382)]),
    "amaterasu": dict(folder="SpecialMoves",
        label="SPECIAL MOVE 3 (WEAK/STRONG): AMATERASU", band=(1785, 1847),
        loop=False, fps=10, align="feet", frames=[(2, 52)]),
    "amaterasu_fx": dict(folder="Effects",
        label="SPECIAL MOVE 3 - Mangekyou and Rinnegan", band=(1785, 1847),
        loop=False, fps=8, align="center", frames=[(65, 105), (113, 153)]),
    "tsukuyomi": dict(folder="SpecialMoves",
        label="SPECIAL MOVE 5 (WEAK): TSUKUYOMI", band=(1880, 1942),
        loop=False, fps=10, align="feet", frames=[(2, 52)]),
    "tsukuyomi_fx": dict(folder="Effects",
        label="SPECIAL MOVE 5 - Mangekyou and Rinnegan", band=(1880, 1942),
        loop=False, fps=8, align="center", frames=[(65, 105), (112, 152)]),
    "amaterasu_chidori": dict(folder="SpecialMoves",
        label="SPECIAL MOVE 6 (STRONG): AMATERASU.CHIDORI", band=(1977, 2040),
        loop=False, fps=13, align="feet",
        frames=[(9, 40), (46, 75), (79, 129), (129, 171), (178, 274),
                (283, 336), (348, 398), (415, 464), (477, 526), (536, 600)]),
}



SASUKE_ADULT = {
    # Sheet B: the adult Sasuke, two-armed, in the grey tunic.  Its labels
    # name every section - STANCE, RUN, JUMP, GUARD, the damage rows, KNOCKED
    # DOWN, THROW WEAPON, CHAKRA CHARGE, ATTACK, ATTACK (AIR), CHIDORI, and
    # then one label per jutsu.  Where a label covers several rows without
    # naming them (ATTACK, ATTACK (AIR), CHIDORI), the split between them is
    # read off the rows themselves and is flagged to the designer.
    "idle": dict(folder="Idle", label="STANCE", band=(120, 199), loop=True, fps=8,
        align="feet", frames=[(21, 56), (64, 99), (106, 141), (145, 180)]),
    "run": dict(folder="Movement", label="RUN", band=(231, 295), loop=True,
        fps=14, align="feet",
        frames=[(5, 77), (91, 163), (175, 228), (243, 311), (324, 398), (413, 466)]),
    "jump": dict(folder="Jump", label="JUMP", band=(325, 399), loop=False, fps=12,
        align="feet", frames=[(5, 66), (79, 136), (152, 200)]),
    "guard": dict(folder="Combat", label="GUARD", band=(432, 510), loop=False,
        fps=10, align="feet", frames=[(8, 54), (65, 99)]),
    "hurt": dict(folder="Combat", label="TAKING DAMAGE", band=(556, 636),
        loop=False, fps=13, align="feet", frames=[(4, 48), (60, 106)]),
    "hurt_special": dict(folder="Combat", label="TAKING SPECIAL DAMAGE",
        band=(556, 636), loop=False, fps=13, align="feet",
        frames=[(245, 267), (284, 325)]),
    "hurt_heavy": dict(folder="Combat", label="TAKING HEAVY DAMAGE 1",
        band=(672, 751), loop=False, fps=12, align="feet",
        frames=[(3, 69), (86, 144)]),
    "hurt_heavy2": dict(folder="Combat", label="TAKING HEAVY DAMAGE 2",
        band=(672, 751), loop=False, fps=12, align="feet",
        frames=[(230, 271), (293, 343)]),
    "hurt_heavy3": dict(folder="Combat", label="TAKING HEAVY DAMAGE 3",
        band=(672, 751), loop=False, fps=12, align="feet", frames=[(430, 493)]),
    "knockdown": dict(folder="Combat", label="KNOCKED DOWN", band=(797, 858),
        loop=False, fps=11, align="feet",
        frames=[(0, 78), (95, 178), (185, 256), (263, 328), (341, 397), (423, 476)]),
    "throw_weapon": dict(folder="Combat", label="THROW WEAPON", band=(904, 993),
        loop=False, fps=14, align="feet",
        frames=[(11, 54), (75, 126), (146, 197)]),
    "throw_weapon_air": dict(folder="AirCombat", label="THROW WEAPON (AIR)",
        band=(904, 993), loop=False, fps=14, align="feet",
        frames=[(283, 393), (407, 460)]),
    "chakra_charge": dict(folder="Transformations", label="CHAKRA CHARGE",
        band=(1030, 1109), loop=False, fps=8, align="feet", frames=[(16, 47)]),
    "light1": dict(folder="Combat", label="ATTACK 1", band=(1159, 1232),
        loop=False, fps=15, align="feet",
        frames=[(10, 55), (62, 144), (150, 230), (240, 288)]),
    "light2": dict(folder="SwordCombat", label="ATTACK 2", band=(1251, 1321),
        loop=False, fps=15, align="feet",
        frames=[(3, 48), (70, 147), (151, 226), (232, 301), (309, 369)]),
    "light3": dict(folder="Combat", label="ATTACK 3", band=(1340, 1411),
        loop=False, fps=15, align="feet",
        frames=[(5, 36), (46, 122), (134, 199), (210, 243)]),
    "light4": dict(folder="Combat", label="ATTACK 4", band=(1435, 1507),
        loop=False, fps=15, align="feet",
        frames=[(8, 39), (47, 110), (116, 176), (181, 212)]),
    "strong": dict(folder="SwordCombat", label="ATTACK (strong)",
        band=(1530, 1599), loop=False, fps=13, align="feet",
        frames=[(4, 64), (77, 142), (154, 239), (268, 341)]),
    "strong_forward": dict(folder="SwordCombat", label="ATTACK (strong forward)",
        band=(1619, 1688), loop=False, fps=13, align="feet",
        frames=[(3, 63), (76, 135), (147, 257), (274, 364)]),
    "strong_up": dict(folder="SwordCombat", label="ATTACK (strong up)",
        band=(1713, 1809), loop=False, fps=13, align="feet",
        frames=[(3, 63), (67, 157), (177, 231), (243, 294), (305, 378),
                (390, 435), (465, 526), (538, 589)]),
    "strong_down": dict(folder="SwordCombat", label="ATTACK (strong down)",
        band=(1844, 1916), loop=False, fps=13, align="feet",
        frames=[(1, 57), (80, 148), (165, 265), (284, 365), (381, 466),
                (500, 580), (589, 708), (719, 811)]),
    "air_attack": dict(folder="AirCombat", label="ATTACK (AIR) 1",
        band=(2161, 2249), loop=False, fps=14, align="feet",
        frames=[(15, 74), (88, 165), (179, 259), (265, 342)]),
    "strong_air": dict(folder="AirCombat", label="ATTACK (AIR) 2",
        band=(2161, 2249), loop=False, fps=14, align="feet",
        frames=[(437, 507), (526, 626), (641, 740), (753, 839)]),
    "chidori": dict(folder="SpecialMoves", label="CHIDORI", band=(2706, 2790),
        loop=False, fps=15, align="feet",
        frames=[(5, 48), (74, 148), (165, 237), (261, 310), (322, 390),
                (406, 480), (501, 550), (570, 669), (706, 749), (775, 830),
                (846, 913)]),
    "katon": dict(folder="SpecialMoves", label="KATON - GOUKAKYUU NO JUTSU",
        band=(3137, 3216), loop=False, fps=13, align="feet",
        frames=[(24, 55), (68, 99), (112, 179)]),
    "katon_air": dict(folder="SpecialMoves",
        label="KATON - GOUKAKYUU NO JUTSU (AIR)", band=(3137, 3216),
        loop=False, fps=13, align="feet",
        frames=[(305, 339), (355, 389), (402, 436)]),
    "shinra_tensei": dict(folder="SpecialMoves", label="SHINRA TENSEI",
        band=(3260, 3339), loop=False, fps=12, align="feet",
        frames=[(25, 62), (75, 106), (126, 162), (178, 224)]),
    "amaterasu": dict(folder="SpecialMoves",
        label="MANGEKYOU SHARINGAN - AMATERASU", band=(3385, 3457),
        loop=False, fps=10, align="feet", frames=[(28, 71), (86, 137)]),
    "chidori_nagashi": dict(folder="SpecialMoves", label="CHIDORI NAGASHI",
        band=(3490, 3571), loop=False, fps=12, align="feet",
        frames=[(25, 68), (86, 137), (232, 283), (295, 342)]),
    "chidori_eisou": dict(folder="SpecialMoves", label="CHIDORI EISOU",
        band=(3611, 3684), loop=False, fps=13, align="feet",
        frames=[(28, 76), (93, 137), (151, 227), (243, 321)]),
    "banshou_tenin": dict(folder="SpecialMoves", label="BANSHOU TENIN",
        band=(3723, 3796), loop=False, fps=12, align="feet",
        frames=[(25, 69), (80, 153), (161, 205), (219, 263)]),
    "chibaku_tensei": dict(folder="SpecialMoves", label="CHIBAKU TENSEI",
        band=(3832, 3911), loop=False, fps=12, align="feet",
        frames=[(27, 58), (65, 113), (125, 169), (182, 258), (270, 343)]),
    "kuchiyose_nagashi": dict(folder="Summons",
        label="KUCHIYOSE NO JUTSU - CHIDORI NAGASHI", band=(3957, 4012),
        loop=False, fps=11, align="feet", frames=[(23, 70), (80, 136)]),
}


BORUTO = {
    # Sheet C, signed "VAYDRA 18_08_25".  This sheet carries NO row labels -
    # every white row on it belongs to the title banner - so each row here was
    # read by comparing its poses against the labelled sheets (A, B, D and the
    # two originals), not off a printed name.  Two things made that possible:
    # every attack row on this sheet opens with the same small "cape over,
    # weapon up" wind-up frame, and bands 4 and 5 are the same drawing once on
    # the ground and once with the feet off it, which is how the labelled
    # sheets lay out an attack and its air version.  The rows I could not place
    # that way are listed at the bottom of this dict, unassigned.
    #
    # Band 1 holds two idles: frames 0-2 face the camera (a menu pose) and
    # frames 3-5 are the side-on stance.  The side-on three are the idle.
    "idle": dict(folder="Idle", label="(unlabelled) side-on stance",
        band=(237, 321), loop=True, fps=8, align="feet",
        frames=[(221, 267), (267, 326), (327, 378)]),
    "idle_front": dict(folder="Idle", label="(unlabelled) front-facing stance",
        band=(237, 321), loop=True, fps=8, align="feet",
        frames=[(11, 66), (74, 131), (139, 197)]),
    "run": dict(folder="Movement", label="(unlabelled) run cycle",
        band=(333, 402), loop=True, fps=14, align="feet",
        frames=[(5, 77), (83, 155), (164, 236), (245, 317), (323, 395),
                (411, 483)]),
    # No leg cycle and the cape streams straight back: a dash, not a run.
    "dash": dict(folder="Dash", label="(unlabelled) dash, blade trailing",
        band=(1157, 1231), loop=False, fps=16, align="feet",
        frames=[(8, 96), (97, 184), (184, 272), (281, 358)]),
    # Crouch, rise with a swoosh trail, airborne.
    "jump": dict(folder="Jump", label="(unlabelled) crouch, rise, airborne",
        band=(860, 941), loop=False, fps=12, align="feet",
        frames=[(12, 68), (103, 169), (175, 225)]),
    "guard": dict(folder="Combat", label="(unlabelled) blade-across guard",
        band=(771, 838), loop=False, fps=10, align="feet",
        frames=[(8, 92), (94, 178), (178, 262)]),
    "hurt": dict(folder="Combat", label="(unlabelled) recoil",
        band=(406, 484), loop=False, fps=12, align="feet",
        frames=[(9, 57), (57, 106)]),
    "knockdown": dict(folder="Combat", label="(unlabelled) fall, land, get up",
        band=(406, 484), loop=False, fps=10, align="feet",
        frames=[(116, 154), (162, 231), (242, 316), (328, 411), (428, 492),
                (511, 555)]),
    "hurt_air": dict(folder="Combat", label="(unlabelled) airborne tumble",
        band=(2893, 3004), loop=False, fps=12, align="center",
        frames=[(14, 87), (95, 168), (171, 237), (248, 302), (311, 376),
                (382, 458), (486, 552), (553, 618), (627, 682)]),
    # --- attacks -------------------------------------------------------
    "light1": dict(folder="Combat", label="(unlabelled) straight sword thrust",
        band=(502, 573), loop=False, fps=14, align="feet",
        frames=[(5, 76), (81, 206), (214, 334), (352, 466), (476, 589)]),
    "light2": dict(folder="Combat", label="(unlabelled) rising diagonal slash",
        band=(674, 764), loop=False, fps=14, align="feet",
        frames=[(9, 65), (86, 184), (184, 269), (269, 344), (350, 449),
                (449, 505)]),
    "strong": dict(folder="Combat", label="(unlabelled) open-palm strike",
        band=(1812, 1890), loop=False, fps=14, align="feet",
        frames=[(13, 65), (67, 123), (126, 184), (202, 264), (267, 343),
                (345, 421), (426, 502)]),
    "strong_forward": dict(folder="Combat",
        label="(unlabelled) lunging sword thrust", band=(948, 1024),
        loop=False, fps=14, align="feet",
        frames=[(10, 66), (77, 178), (178, 276), (277, 375), (376, 473),
                (474, 572)]),
    "strong_up": dict(folder="Combat",
        label="(unlabelled) rising backhand chakra swipe", band=(2192, 2269),
        loop=False, fps=14, align="feet",
        frames=[(16, 76), (89, 177), (187, 277), (283, 350), (355, 415)]),
    # The same drawing as light1 with the feet off the floor.
    "air_attack": dict(folder="AirCombat",
        label="(unlabelled) airborne sword thrust", band=(592, 670),
        loop=False, fps=14, align="center",
        frames=[(18, 86), (94, 219), (229, 349), (370, 484), (487, 600)]),
    # --- specials ------------------------------------------------------
    "sword_throw": dict(folder="SpecialMoves",
        label="(unlabelled) thrown sword - the blade leaves his hand",
        band=(1610, 1694), loop=False, fps=14, align="feet",
        frames=[(10, 55), (65, 131), (138, 205), (211, 275), (275, 339),
                (342, 403), (417, 464)]),
    "chakra_blade": dict(folder="SpecialMoves",
        label="(unlabelled) chakra blade driven forward", band=(2372, 2447),
        loop=False, fps=14, align="feet",
        frames=[(9, 57), (64, 146), (151, 237), (244, 318), (319, 393),
                (457, 509)]),
    "chakra_bolt": dict(folder="SpecialMoves",
        label="(unlabelled) small chakra blade thrown", band=(1998, 2082),
        loop=False, fps=14, align="feet",
        frames=[(21, 77), (77, 147), (149, 230), (232, 309), (329, 369)]),
    "chakra_lance": dict(folder="SpecialMoves",
        label="(unlabelled) long chakra blade held out", band=(3026, 3116),
        loop=False, fps=14, align="feet",
        frames=[(20, 76), (76, 146), (148, 229), (231, 295), (295, 364),
                (367, 432), (432, 514)]),
    # Raising the Karma-marked hand.  The 20-frame airborne block at y2544-2884
    # looks like the rest of this, but it is four rows of five and I could not
    # tell whether it is one sequence or four separate air animations, so it is
    # NOT joined on here - see the note below.
    "karma": dict(folder="Transformations",
        label="(unlabelled) raising the Karma hand", band=(2092, 2180),
        loop=False, fps=10, align="feet",
        frames=[(5, 57), (57, 115), (118, 176), (195, 249), (250, 305),
                (308, 366)]),
}

# Unassigned on sheet C, and reported to the designer rather than guessed at:
#   y1037-1139  overhead sword raise then two standing poses - reads as an
#               intro or a victory pose, not an attack.
#   y1240-1508  a mixed block of short rows, one of which summons a small toad.
#   y1525-1599  crouching and planting the sword.
#   y1712-1795  a cape-first backflip, no weapon drawn.
#   y1904-1989  twelve frames holding one hand seal - on every labelled sheet
#               this is the CHAKRA CHARGE row, but this game has no meter to
#               charge, so nothing is bound to it.
#   y2285-2361  three frames of a chakra blade held level.
#   y2461-2527  four crouching frames.
#   y2544-2884  the 20-frame airborne block described above.
#   y3013-3021  an 8px fragment, not artwork.
# Boruto has no WALK row either.


SUPERMAN = {
    # Sheet E.  Printed on it: "SuperMan Sprites by Soulfire / Thanks
    # Nightmare, Grim and Mike Renner / Give Credit if used", for the game
    # Nerd Vs The World; the portrait is by Protokitty.  Every row carries its
    # own printed label, so nothing here is guessed - the names in `label` are
    # the sheet's own.
    #
    # Two things about this sheet are unlike the others.  The cape is drawn
    # BOTH onto the body frames and again as loose pieces at the end of each
    # row, for compositing; the body frames already carry a cape, so the loose
    # pieces are left out.  And the ice effect is drawn on a black panel
    # rather than on the green, so it is read from the same file a second time
    # as a glow sheet.
    "idle": dict(folder="Idle", label="Stand", band=(156, 207), loop=True,
        fps=9, align="feet",
        frames=[(16, 47), (55, 92), (96, 135), (137, 175), (184, 220),
                (235, 266), (277, 309)]),
    "walk": dict(folder="Movement", label="Walk", band=(224, 277), loop=True,
        fps=14, align="feet",
        frames=[(7, 61), (68, 119), (127, 174), (180, 228), (236, 289),
                (296, 345), (353, 404), (421, 474)]),
    "dash": dict(folder="Dash", label="Dash", band=(298, 343), loop=False,
        fps=16, align="feet",
        frames=[(19, 71), (78, 132), (135, 180), (186, 224), (226, 263)]),
    "jump": dict(folder="Jump", label="Jump", band=(356, 424), loop=False,
        fps=12, align="feet",
        frames=[(13, 54), (58, 91), (94, 126), (140, 190), (199, 237),
                (249, 284), (298, 331), (345, 384), (391, 431), (437, 478),
                (486, 521)]),
    # The row is "Guard Stand/Crouch and Air" - eleven frames, three guards.
    # Only the standing three are bound to anything.
    "guard": dict(folder="Combat", label="Guard Stand (of Stand/Crouch and Air)",
        band=(436, 489), loop=False, fps=10, align="feet",
        frames=[(14, 53), (57, 96), (102, 141)]),
    "guard_crouch": dict(folder="Combat", label="Guard Crouch",
        band=(436, 489), loop=False, fps=10, align="feet",
        frames=[(145, 185), (195, 238), (244, 287), (289, 333)]),
    "guard_air": dict(folder="Combat", label="Guard Air", band=(436, 489),
        loop=False, fps=10, align="center",
        frames=[(342, 382), (388, 428), (433, 473), (476, 517)]),
    "intro": dict(folder="Idle", label="Intro", band=(508, 577), loop=False,
        fps=10, align="feet",
        frames=[(13, 50), (58, 101), (110, 148), (157, 196), (205, 243),
                (252, 290), (315, 362), (370, 417), (425, 471), (455, 492),
                (499, 530), (536, 568)]),
    "lose": dict(folder="Idle", label="Lose", band=(600, 665), loop=False,
        fps=8, align="feet",
        frames=[(17, 60), (63, 112), (117, 157), (161, 189)]),
    "win": dict(folder="Idle", label="Win", band=(692, 750), loop=False,
        fps=8, align="feet",
        frames=[(12, 63), (74, 110), (131, 167), (176, 213), (221, 254)]),
    "hurt": dict(folder="Combat", label="Damage", band=(796, 850), loop=False,
        fps=12, align="feet",
        frames=[(13, 47), (71, 106), (116, 147)]),
    "knockdown": dict(folder="Combat", label="Damage (fall and get up)",
        band=(796, 850), loop=False, fps=10, align="feet",
        frames=[(161, 208), (220, 261), (279, 329), (344, 388), (394, 428),
                (436, 466)]),
    "dizzy": dict(folder="Combat", label="Dizzy", band=(796, 850), loop=True,
        fps=8, align="feet",
        frames=[(486, 513), (520, 547), (557, 585)]),
    # --- Attack's: seven rows, read left to right down the sheet -----------
    "light1": dict(folder="Combat", label="Attack's row 6", band=(1273, 1334),
        loop=False, fps=14, align="feet",
        frames=[(18, 46), (50, 98), (108, 165), (171, 224), (235, 277),
                (285, 316)]),
    "light2": dict(folder="Combat", label="Attack's row 1", band=(894, 949),
        loop=False, fps=14, align="feet",
        frames=[(10, 59), (72, 135), (138, 198), (205, 272), (285, 334),
                (352, 414), (419, 467), (472, 519)]),
    "light3": dict(folder="Combat", label="Attack's row 4", band=(1123, 1175),
        loop=False, fps=14, align="feet",
        frames=[(25, 58), (67, 117), (121, 185), (196, 253), (264, 312),
                (318, 353)]),
    "strong": dict(folder="Combat", label="Attack's row 3", band=(1051, 1102),
        loop=False, fps=14, align="feet",
        frames=[(18, 62), (74, 115), (132, 211), (224, 278), (288, 333)]),
    "strong_forward": dict(folder="Combat", label="Attack's row 5",
        band=(1207, 1255), loop=False, fps=14, align="feet",
        frames=[(20, 102), (104, 165), (167, 214), (222, 259), (264, 298)]),
    "strong_up": dict(folder="Combat", label="Attack's row 2", band=(955, 1041),
        loop=False, fps=14, align="feet",
        frames=[(17, 56), (63, 100), (108, 152), (170, 227), (242, 287),
                (294, 333), (343, 393), (402, 435), (449, 488), (495, 535),
                (541, 582)]),
    "strong_down": dict(folder="Combat", label="Crouch Attack's row 2",
        band=(1650, 1696), loop=False, fps=14, align="feet",
        frames=[(20, 47), (53, 99), (108, 154), (159, 203)]),
    "crouch_jab": dict(folder="Combat", label="Crouch Attack's row 1",
        band=(1576, 1626), loop=False, fps=14, align="feet",
        frames=[(22, 51), (57, 105), (111, 161), (165, 215)]),
    "air_attack": dict(folder="AirCombat", label="Air Attack's row 1",
        band=(1428, 1471), loop=False, fps=14, align="center",
        frames=[(15, 64), (67, 130), (135, 194), (206, 266), (269, 311),
                (320, 357)]),
    "strong_air": dict(folder="AirCombat", label="Air Attack's row 2",
        band=(1480, 1542), loop=False, fps=14, align="center",
        frames=[(20, 55), (58, 94), (99, 156), (161, 216), (222, 262),
                (285, 321)]),
    "heat_vision": dict(folder="SpecialMoves", label="Attack's row 7",
        band=(1339, 1390), loop=False, fps=14, align="feet",
        frames=[(12, 54), (58, 95), (102, 178), (190, 256), (260, 307),
                (313, 340)]),
    # --- the two supers, both named on the sheet ---------------------------
    # The row's own "Super 2 - Ice Breath" label sits at y1785-1791; the band
    # starts below it so no text is cut in as artwork.
    "ice_breath": dict(folder="SpecialMoves", label="Super 2 - Ice Breath",
        band=(1796, 1860), loop=False, fps=12, align="feet",
        frames=[(8, 37), (43, 77), (92, 134), (140, 184), (196, 242)]),
    # Drawn on a black panel, so it comes off the glow read of the same file.
    "ice_fx": dict(folder="Effects", label="Super 2 - Ice Breath (effect)",
        sheet="superman_glow", band=(1776, 1860), loop=False, fps=14,
        align="center", vcenter=True, downscale=2,
        frames=[(323, 395), (408, 471), (487, 553), (565, 635), (650, 723),
                (732, 808), (815, 893), (899, 975), (981, 1059),
                (1068, 1141)]),
    # Its label sits at y1862-1868, so this band starts below it too.
    "big_rock": dict(folder="SpecialMoves", label="Super 1 - Big Rock",
        band=(1873, 1952), loop=False, fps=12, align="feet",
        frames=[(2, 37), (42, 71), (77, 104), (112, 143), (154, 187),
                (193, 234), (239, 295), (300, 340), (348, 384), (396, 428),
                (437, 467), (472, 500)]),
    "rock_fx": dict(folder="Effects", label="Super 1 - Big Rock (the rock)",
        band=(1873, 1952), loop=False, fps=10, align="center", vcenter=True,
        frames=[(533, 654), (665, 787), (804, 929), (949, 1070)]),
}


CHARACTERS = {"Naruto": NARUTO, "Sasuke": SASUKE, "Itadori": ITADORI,
              "SasukeCloak": SASUKE_CLOAK, "SasukeAdult": SASUKE_ADULT,
              "Boruto": BORUTO, "Superman": SUPERMAN}

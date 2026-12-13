# Project Multiverse — Stage 1: Animation Inventory

Fan-made, unofficial 2D pixel-art anime crossover fighting game.
Not affiliated with, endorsed by, or connected to Naruto, its creators, publishers or studios.

Source sheets (originals, never modified):
- `AssetsSource/SpriteSheets/naruto_sheet_ORIGINAL.png` — 1196 x 6101, RGB, colour key **RGB(0,127,14)** green
- `AssetsSource/SpriteSheets/sasuke_sheet_ORIGINAL.png` — 1178 x 7428, RGBA (alpha fully opaque), colour key **RGB(0,64,128)** blue

Sheet credits as printed on the Naruto sheet: Sennin15, SpectroSasukeHZC, jaanseonsin, juubi, mikeel8888, rbmkyuubi.

All y/x coordinates below are pixel coordinates in the original sheets.
"Frames" = frame clusters found by automatic column segmentation; rows where an effect
overlaps the character are marked and need hand-verification during extraction.

---

## 1. NARUTO — green sheet

| Label (as printed) | y of label | Rows | Frame clusters | Notes |
|---|---|---|---|---|
| MENU ICONS / Créditos | 44 | 1 | 2 portraits | Menu portrait art, not animation |
| COLOR PALETTES | 263 | 1 | 8 | 4 full + 4 small palette swatches |
| INTRODUCTION | 350 | 2 | 8 + 10 | Intro sequence |
| STANCE | 557 | 1 | 2 (+ FX strip 269px) | Idle; strip at right is the chakra/aura FX set |
| RUN | 652 | 1 | 6 (+1 stray px) | Loop |
| WALK | 739 | 1 | 6 | Loop |
| DASH | 839 | 1 | 3 | Ground dash |
| JUMP | 934 | 1 | 6 | **GUARD** label shares this line; guard frames are the right-hand frames of this row |
| TAKING DAMAGE / TAKING SPECIAL DAMAGE | 1030 | 1 | 5 | Two animations on one row |
| TAKING HEAVY DAMAGE 1 / 2 / 3 | 1127 | 1 | 5 | Three animations on one row |
| KNOCKED DOWN | 1222 | 1 | 5 | Knockdown + get-up |
| CHAKRA CHARGE | 1325 | 1 | 1 cluster (245px wide) | Frames touch each other — needs manual split |
| THROW WEAPON | 1433 | 1 | 3 | Kunai/shuriken throw |
| ATTACK COMBO | 1527 | 3 | 7 + 6 + 5 = **18** | Ground light combo; row 2 begins with a 323px FX smear |
| ATTACK COMBO (AIR) | 1860 | 1 | 7 | Includes wide FX frames (168/263px) |
| STRONG ATTACK | 2042 | 1 | 7 | |
| STRONG ATTACK (FORWARD) | 2155 | 1 | 4 | |
| STRONG ATTACK (UP) | 2250 | 1 | 5 | Launcher |
| STRONG ATTACK (DOWN) | 2358 | 1 | 4 | |
| STRONG ATTACK (AIR) | 2483 | 1 | 6 | Last 3 (67px) are the sword/trail FX |
| WINNING POSE + **FX:** | 2582 | 1 | 14 | Win pose frames + FX set on the same line |
| SPECIAL MOVE 1 (WEAK): RASENGAN | 2698 | 3 | 10 + 7 + 5 = **22** | **Two complete versions under one label.** Row 1 x11-322 = a clone shapes the sphere (4); row 1 x358-757 = he charges in holding it (6); row 2 x18-335 = the thrust (4); row 2 x364-537 = front-on, both hands cupped, he forms it alone (3). So: clone version = charge + run + thrust; solo version = front-on charge + the same thrust. Row 3 (5) = blue sphere FX |
| SPECIAL MOVE 2 (STRONG): KAGE BUNSHIN NO JUTSU | 3007 | 3 | 8 + 4 + 5 = **17** | Row 1 y3031-3095 = 8 body frames (stance, hand seal, 3 lunge frames with a chakra burst on the middle one, then 3 strike frames). Row 2 y3159-3201 = 4 frames, each a **mirrored pair** of small puffs drifting apart (verified mirror-identical). Row 3 y3208-3313 = 5 frames of a large billowing cloud. **No clone body frames on this label** - the earlier note was wrong |
| SPECIAL MOVE 3 (STRONG): RISING OODAMA RASENGAN | 3332 | 2 | 8 + 5 = **13** | Row 1 ends with a 314px rising FX; row 2 = sphere FX |
| SPECIAL MOVE 4 (WEAK/STRONG): FUUTON · RASEN SHURIKEN | 3551 | 2 | 10 + 7 = **17** | Includes the yellow powered-up body frames + shuriken FX |
| SPECIAL MOVE 5 (WEAK): KYUUBI TRANSFORMATION (3 TAILS) | 3786 | 2 | 4 + 3 = **7** | Red cloak transformation |
| SPECIAL MOVE 6: KUCHYIOSE NO JUTSU (GAMAKICHI) | 3984 | — | 6 summon frames (y4066-4139) | See FX below |
| **FX:** (summon) | 4030 | 4 | small burst + 4 large Gamakichi illustrations | y4160-4643 (2), y4738-5088 (1), y5151-5496 (1). Large toad + sword artwork, much bigger scale than the fighter sprites |
| Unused | 5538 | 5 | 6 + 3 + 3 + 3 + 2 = **17** | Author marked unused; not to be assigned to gameplay without your go-ahead |

**Naruto has, that Sasuke does not:** CHAKRA CHARGE, THROW WEAPON, STRONG ATTACK (AIR), COLOR PALETTES, menu portrait, summon + Gamakichi artwork.

---

## 2. SASUKE — blue sheet

| Label (as printed) | y of label | Rows | Frame clusters | Notes |
|---|---|---|---|---|
| INTRODUCTION | 3 | 3 | 10 + 8 + 15 = **33** | Includes an illustration and small FX frames |
| STANCE | 257 | 1 | 5 (+ 1 large 99px art) | Idle loop |
| RUN | 361 | 1 | 5 (+2 FX/dash smears) | Loop |
| DASH | 447 | 1 | 3 | |
| JUMP | 541 | 1 | 7 | **GUARD** label shares this line; guard frames are the right-hand frames |
| TAKING DAMAGE / TAKING SPECIAL DAMAGE | 639 | 1 | 6 | Two animations on one row |
| TAKING HEAVY DAMAGE 1 / 2 / 3 | 742 | 1 | 5 | Three animations on one row |
| KNOCKED DOWN | 853 | 1 | 8 | Knockdown + get-up |
| ATTACK COMBO | 944 | 3 | 5 + 6 + 7 = **18** | Ground light combo; a 197px sword-slash FX in row 3 |
| ATTACK COMBO (AIR) | 1258 | 2 | 6 + 6 = **12** | Includes a 204px slash arc |
| STRONG ATTACK | 1487 | 1 | 2 (+ 112px line FX) | Short — verify by hand |
| STRONG ATTACK (FORWARD) | 1606 | 1 | 6 | Wide slash frames |
| STRONG ATTACK (UP) | 1716 | 1 | 6 | Launcher |
| STRONG ATTACK (DOWN) | 1833 | 1 | 5 | |
| STRONG ATTACK (BACK) | 1938 | 1 | 8 | **Sasuke only** |
| WINNING POSE | 2067 | 1 | 7 | |
| SPECIAL MOVE 1 (WEAK/STRONG): KATON | 2192 | 1 | 10 | Fire breath; see also "Katon no jutsu" set below |
| SPECIAL MOVE 2 (WEAK/STRONG): CHIDORI | 2306 | 1 | 7 | Includes a 138px lightning FX frame |
| SPECIAL MOVE 3 (WEAK/STRONG): KIRIN *o chibaku tensei* | 2446 | 1 | 11 | Author offers two options for this slot |
| SPECIAL MOVE 5 (WEAK): TSUKUYOMI OR AMATERASU | 2559 | 1 | 5 | **SPECIAL MOVE 4 is not printed anywhere on the sheet** |
| SPECIAL MOVE 6 (STRONG): *(name left blank)* | 2669 | 1 | 6 | Name blank on the sheet. Row also carries **Sharingan / Mangekyou Sharingan** eye labels + an Akatsuki-cloak sprite |
| UNUSED ATTACK 1 | 2792 | 1 | 5 | |
| UNUSED ATTACK 2 | 2893 | 1 | 3 (+ 297px FX) | |
| UNUSED ATTACK 3 | 2999 | 1 | 5 | |
| MISC | 3111 | 2 | 9 | Mixed poses + small FX |
| amenotejikara ("intercambiar posición con la espada" = swap position with the sword) | 3242 | 3 | 6 + 4 + 4 = **14** | Teleport-swap; rows y3444-3545 are the grey web/branch FX |
| chidori combo | 3573 | 2 | 4 + 6 = **10** | Sword + chidori chain |
| example (diagram) | 3791 | 2 | 1 big diagram + 3 FX | Author's explanation panel, not gameplay frames |
| Shinra tensei with amaterasu | 4193 | 1 | ~2 sprites + large blast FX (y4187-4313) | |
| susano'o: chidori Eisou + Susano'o stages | 4361 | 8 | 4+2+3+3+2+4+4+8 = **30** | Progressive Susano'o ribcage → skeletal arms → full body |
| Katon no jutsu | 5486 | 2 | 11 + 2 large fire FX | Separate from SPECIAL MOVE 1 |
| amaterasu | 5836 | 2 | 14 + 15 = **29** | Black flame sprites + black flame FX |
| Banshou tenin | 6257 | 2 | 5 + 5 = **10** | Pull move + ring FX |
| Susano'o large artwork | 6600 | 3 | 4 + 5 + 4 = **13** | Large purple Susano'o illustrations, far bigger than fighter scale |
| Author note | 7375 | — | text | "soon i will submit the perfect susano'o and new moves" |

**Sasuke has, that Naruto does not:** STRONG ATTACK (BACK), sword combat throughout, amenotejikara, Sharingan / Mangekyou eye assets, Susano'o stages, amaterasu, Banshou tenin, Shinra tensei, three UNUSED ATTACK sets.

---

## 3. Technical findings

1. **Both sheets are clean colour-key, no alpha.** Anti-alias halo against the key colour is
   0.002% (Naruto) and 0.217% (Sasuke) of all pixels. Extraction by exact colour-key removal
   is safe and lossless for almost everything.
2. **Exception — the Susano'o frames (Sasuke y4383-5417 and y6600-7311) were drawn
   semi-transparent *over* the blue background.** Their translucency is baked in. Keying them
   out gives opaque sprites that keep the blended look; the original see-through effect cannot
   be recovered from this sheet. This needs a decision (see questions).
3. **Scale mismatch.** Fighter sprites are roughly 36-80 px wide / 40-90 px tall. The Gamakichi
   artwork (up to 894 px wide) and the large Susano'o artwork (up to 364 px) are at a different,
   much larger scale. They are illustrations/boss-scale assets, not fighter frames.
4. **Several labels share one line** (JUMP+GUARD, TAKING DAMAGE+TAKING SPECIAL DAMAGE,
   TAKING HEAVY DAMAGE 1/2/3, WINNING POSE+FX). The split point between those animations
   has to be set by eye, frame by frame, during extraction.
5. **CHAKRA CHARGE (Naruto, y1347-1415)** is one unbroken 245px cluster — the frames touch,
   so the automatic splitter cannot divide them. Manual split required.


---

## 4. Decisions made while building Stage 2 and 3 (movement + dash)

These use only frames that exist on the sheets. Nothing was drawn or invented.

| Gameplay state | Naruto | Sasuke |
|---|---|---|
| idle | STANCE, 6 frames | STANCE, 4 frames |
| walk | WALK, 6 frames | **no walk exists on the blue sheet** — slow movement falls back to RUN |
| run | RUN, 6 frames | RUN, 6 frames |
| jump rise | JUMP frame 1 | JUMP frames 1-2 |
| jump fall | JUMP frame 2 | JUMP frames 3-4 |
| land | JUMP frames 4 then 3 (crouch, then stand) | JUMP frame 0 (crouch) |
| dash | DASH, 3 frames (start, speed-line FX, end) | DASH, 3 frames |
| guard | GUARD, 1 frame (right-hand frame of the JUMP line) | GUARD, 2 frames |

Open points for the designer:

1. **Sasuke has no walk animation.** Right now his slow movement plays RUN. The
   alternatives are: accept it, drop his walk speed so he only ever runs, or reuse
   four of his idle/step frames. Your call — nothing will be invented.
2. **Double jump** reuses the jump frames, since neither sheet has a second-jump
   animation. Same for **air dash**, which reuses the dash frames.
3. **Sprinting** is currently the same RUN animation at a higher speed, because no
   separate sprint animation exists. Say the word if you would rather drop sprint
   or map it to something else.
4. **Naruto's guard is a single frame**, Sasuke's is two. That is what the sheets have.

---

## 5. Stage 4 — combat system

### Controls (no separate heavy-attack button, as specified)

| Input | Result |
|---|---|
| Attack | light attack; press again to chain the next hit |
| Forward + Attack | STRONG ATTACK (FORWARD) |
| Up + Attack | STRONG ATTACK (UP) — launcher |
| Down + Attack | STRONG ATTACK (DOWN) |
| Back + Attack | STRONG ATTACK (BACK) — Sasuke only, it is the only sheet with it |
| Attack in the air | ATTACK COMBO (AIR) |
| Down + Attack in the air | STRONG ATTACK (AIR) — Naruto only |
| Guard | block |
| Attack while blocking (within 12 frames of a block) | defensive counter |

### Animation mapping

| Gameplay | Naruto | Sasuke |
|---|---|---|
| light combo | ATTACK COMBO, 4 hits across its 4 sheet rows (3+4+5+5 frames) | ATTACK COMBO, **3** sword hits (5+6+8 frames) — the blue sheet has three sequences, not four |
| air attack | ATTACK COMBO (AIR), first row, 7 frames | ATTACK COMBO (AIR), first row, 6 frames |
| strong | STRONG ATTACK, 7 frames with the red chakra FX | STRONG ATTACK, 2 frames |
| strong fwd / up / down | 4 / 5 / 4 frames | 6 / 6 / 5 frames |
| strong back | — (no such animation on the green sheet) | STRONG ATTACK (BACK), 8 frames |
| strong air | STRONG ATTACK (AIR), 6 frames | — |
| hit reaction | TAKING DAMAGE, 2 frames | TAKING DAMAGE, 3 frames |
| heavy reaction | TAKING HEAVY DAMAGE 1, 2 frames | TAKING HEAVY DAMAGE 1, 3 frames |
| guard break | TAKING HEAVY DAMAGE 3, 1 frame | TAKING HEAVY DAMAGE 3, 1 frame |
| knockdown + get-up | KNOCKED DOWN, 6 frames | KNOCKED DOWN, 8 frames |

TAKING SPECIAL DAMAGE and TAKING HEAVY DAMAGE 2 are extracted and loaded but
not yet assigned to a gameplay state; they are reserved for the special moves
in Stages 6 and 7.

### Alignment note

Attack frames are anchored on the character's contact with the floor rather
than on the sprite's bounding box, so a lunging punch extends its arm instead
of sliding the whole body sideways. Air animations keep bounding-box centring.

### Still open for the designer

1. **Sasuke's light combo is 3 hits, not 4.** His third sequence (8 frames) could
   be split into two hits if you want a fourth, but it reads as one continuous
   spin on the sheet, so I left it whole.
2. **Naruto's ATTACK COMBO row 2 holds an extra 6-frame overhead swing with a
   white arc FX** (sheet y1618-1706, frames 5-10) that does not obviously belong
   to the four-hit chain. Not assigned to anything. What is it?
3. **Sasuke's STRONG ATTACK is only 2 frames** on the sheet, so it is a very
   short lunge compared with Naruto's 7-frame version.

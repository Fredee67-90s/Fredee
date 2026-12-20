# Nightfall Protocol

A 2.5D pixel-art tactical action shooter for Android, built in **Godot 4.3+**.

Side-scrolling combat with 360° aiming, independent dual-pistol targeting,
crouch and run-and-gun fire, dodging, reloads, weapon switching, enemy AI
and cinematic combat effects — driven entirely by sprite sheets you supply.

## Running it

1. Open the project folder in Godot 4.3 or newer.
2. Press **F5**. `scenes/Main.tscn` is the main scene.

It runs immediately. Until you add sprite sheets it uses temporary
placeholder geometry and prints an animation readiness report listing every
state it could not find.

## Adding your sprite sheets

```
assets/characters/player/
    animations.json      copy from animations.json.template
    idle.png
    walk.png
    run.png
```

Full field reference, alignment options and the frame-event list are in
**[docs/SPRITE_PIPELINE.md](docs/SPRITE_PIPELINE.md)**.

Nothing about a character is hard-coded. Frame counts are detected and
verified per sheet, never assumed, and a state with no artwork falls back
down a documented chain and is reported by name rather than invented.

Run `tools/sheet_inspector.gd` from the editor (**File > Run**) to see what
a sheet actually contains before you write its manifest entry.

## Layout

| Path | What it is |
|---|---|
| `src/core/sheet_slicer.gd` | cuts sheets into uniform, anchor-aligned frames |
| `src/core/anim_library.gd` | reads the manifest, builds `SpriteFrames` + metadata |
| `src/core/anim_controller.gd` | state resolution, transitions, locks, frame events |
| `src/core/placeholder_art.gd` | temporary geometry so the prototype runs bare |
| `src/player/player.gd` | movement, aiming, shooting, dodge, reload, dual wield |
| `src/player/player_input.gd` | touch and keyboard merged into one input surface |
| `src/enemies/enemy.gd` | patrol / alert / chase / combat / reposition AI |
| `src/weapons/` | weapon table, projectiles |
| `src/ui/` | virtual joysticks, touch buttons, HUD |
| `src/fx/fx.gd` | muzzle flashes, tracers, casings, blood, shake, slow motion |
| `src/world/level.gd` | generated arena, parallax depth planes, waves |
| `tools/sheet_inspector.gd` | editor-side sheet report |

## Controls

See **[docs/CONTROLS.md](docs/CONTROLS.md)**. Press **F1** in game for the
animation debug overlay.

## Android export

Install the Android build template and an SDK via *Editor > Manage Export
Templates*, then *Project > Export > Android*. The project is already set to
landscape, GL Compatibility rendering and nearest-neighbour filtering.

## Art

The placeholder figure is plain generated geometry and is meant to be
replaced. All artwork in a build comes from the sheets you put in
`assets/characters/`.

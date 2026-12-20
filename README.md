# Shinobi Arena

A private, personal 3D ninja action prototype built in **Godot 4.5** (GDScript), Android-first.

This is an original game: its own name, its own arena, a CC0 character and original code. It takes inspiration from
the *feel* of arena ninja games — chakra traversal, wall running, rooftop movement — but contains no assets, art,
characters or files from any commercial game.

## Current state

Milestone 1 (project setup) and Milestone 2 (core movement) are in. See
[`documentation/DEVELOPMENT_STATUS.md`](documentation/DEVELOPMENT_STATUS.md) for exactly what works, what does not,
and what is untested.

## Running it

Open the project folder in Godot 4.5 and press Play. The main scene is
`scenes/environments/training_arena.tscn`.

**Desktop test keys:** WASD move, Space jump, Shift sprint, F1 debug overlay.
**Touch:** left stick to move, right side of the screen to look, buttons bottom-right.

## Layout

```
scenes/      player, environments, ui
scripts/     player, movement, camera, animation, ui, core, environments
assets/      characters (CC0), animations, environments, effects
tools/       arena generator, dev utilities, demo recorder
documentation/
```

## Credits

Character model and animations: **KayKit Adventurers Character Pack** by Kay Lousberg (www.kaylousberg.com), CC0.
See `documentation/ASSET_REGISTER.md`.

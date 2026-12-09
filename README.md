# Fredee — Naruto & Sasuke Movement Prototype

Godot 4.3 arena-movement prototype. Milestone 1 is movement only, plus the
once-per-match Sprint Clash. No combat, abilities or progression.

## Status

| Phase | State |
|---|---|
| 1. Project structure, test arena, asset inspection | Done — **no artwork supplied yet** |
| 2. Naruto movement (idle/walk/run) | Logic done, **animation blocked on art** |
| 3. Sasuke movement (idle/walk/run) | Logic done, **animation blocked on art** |
| 4. Movement polish (8-way, transitions, accel) | Done |
| 5. Two-character testing, collision | Done |
| 6. Sprint Clash detection + once-per-match | Detection + rule **done and tested**; choreography playback blocked on art |
| 7. Testing | 13 automated checks passing |

Everything that does not depend on artwork is implemented and verified. The
characters currently render as an abstract dev stand-in (a capsule with a
facing arrow, labelled `[no sprites]`). That is scaffolding, not a design
choice, and it disappears automatically the moment real frames are assigned.

## Running

```bash
godot --path . # or open project.godot in the Godot 4.3 editor
```

Automated checks:

```bash
godot --headless --path . res://tests/clash_test.tscn
```

## Controls

| | Player 1 | Player 2 |
|---|---|---|
| Move | `W A S D` | Arrow keys |
| Sprint | `Shift` | `Numpad 0` or `/` |

`F1` debug overlay · `F2` hand Player 2 to the test AI · `R` start a new match

The debug overlay shows each fighter's state and speed, the live Sprint Clash
checklist (and exactly which condition is failing), and the
`special_sprint_clash_used` flag.

## Architecture

```
scripts/
  core/        match_state.gd (once-per-match rule), arena.gd, debug_overlay.gd
  movement/    fighter.gd, movement_profile.gd, state machine + states
  animation/   fighter_sprite_set.gd, animation_driver.gd, anim_keys.gd
  input/       keyboard / AI / scripted input sources
  clash/       sprint_clash_detector.gd, clash_choreography.gd, clash_sequence.gd
  fx/          arena_camera.gd, impact_flash.gd, hit_stop.gd
```

Key points:

- **Artwork is data, not code.** Gameplay never names a raw animation string.
  It asks for a logical key (`AnimKeys.RUN`) and each character's
  `FighterSpriteSet` maps it to whatever their sheet is really called. Swapping
  a character's art is one `.tres` edit.
- **Naruto and Sasuke have separate sprite sets and separate movement
  profiles.** Sasuke structurally cannot inherit Naruto's run.
- **Nothing is faked.** A missing animation resolves to `""`, is reported once,
  and the previous frame is held — it is never silently replaced by idle.
- **Angled arena perspective.** Movement is free 8-way on a ground plane whose
  depth axis is foreshortened by `perspective_y_scale`. All clash geometry is
  evaluated in un-squashed arena space so angles are not distorted. Depth is
  resolved by Y-sorting.
- Pixel-art rendering: nearest-neighbour filtering, pixel snapping, no MSAA.

## The Sprint Clash

Automatic only — there is no clash button. All conditions must hold
simultaneously, evaluated in arena space:

1. Both fighters in the `run` state
2. Each heading within `approach_cone_degrees` of the opponent
3. Both at or above `run_speed × clash_speed_fraction`
4. Distance decreasing, by at least `min_closing_speed`
5. Within `trigger_distance`, headings roughly opposed, lateral miss under
   `max_lateral_offset`
6. `special_sprint_clash_used == false`

Verified by automated tests: walking into each other, a stationary opponent,
both running the same way, and running past all correctly do **not** trigger.

**Once per match (strict).** `MatchState.consume_special_sprint_clash()` claims
the flag atomically. It is never cleared when the sequence ends, only by
`MatchState.start_new_match()`.

See `docs/ASSET_WORKFLOW.md` for what artwork is still needed.

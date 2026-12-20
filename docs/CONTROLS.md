# Controls

## Touch (Android)

| Control | Where | Notes |
|---|---|---|
| Move | left stick | dynamic origin; push to the rim to sprint |
| Aim | right stick | 360°, turns the body; push to the rim to also fire |
| Fire | large red button | hold for automatic weapons |
| Reload | RLD | cancels into dodge |
| Swap weapon | SWAP | cycles the carried set |
| Crouch | CRCH | toggle; tightens spread, blocked under low ceilings |
| Dodge | DODGE | i-frames for the length of the clip |
| Dual wield | DUAL | only for dual-capable weapons |
| Sprint | RUN | toggle, next to the left thumb |

Each stick and button tracks its own finger index, so moving, aiming and
firing at the same time all work, and sliding off a button releases it.

## Keyboard (desktop testing)

| Key | Action |
|---|---|
| A / D | move |
| W / S | aim up / down |
| Shift | sprint |
| C | crouch |
| Space | jump |
| Q | dodge |
| R | reload |
| Tab | swap weapon |
| E | toggle dual wield |
| Left mouse | fire |
| F1 | animation debug overlay |

The F1 overlay shows the requested state, the clip actually playing, the
frame index and whether the controller is locked — the quickest way to see
why a sheet is not showing up.

## Dual pistols

With dual wield on, the main hand follows the aim stick and the off hand
independently acquires the nearest *other* target, so the two pistols
genuinely track apart. The off hand is staggered slightly so the pair reads
as two guns rather than one.

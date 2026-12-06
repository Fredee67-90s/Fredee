# Stage plan

Movement only. No combat, jutsu, maps, progression or networking until the foundation is
solid.

Each stage follows the same loop: **build → compile-check → you test in the editor → fix →
next**. Nothing is called done because the code exists.

| Stage | Scope | Status |
|---|---|---|
| 0 | Clean Unity 6 project, architecture, editor tooling | **written, unverified** |
| 1 | Idle, walk, run, Naruto sprint, camera, transitions | **written, unverified** |
| 2 | Jump and double jump | not started |
| 3 | Falling, landing, air control | not started |
| 4 | Directional Body Flicker / dash (8 directions) | not started |
| 5 | Backflip (backward flicker while airborne) | not started |
| 6 | Evasive side-step | not started |
| 7 | Sprint Clash (two local test characters) | not started |
| 8 | Polish, tuning, mobile optimization | not started |

"Written, unverified" means exactly that: the C# compiles in three configurations and the
play-mode tests encode the intended behaviour, but no one has pressed Play. Stage 1 becomes
"done" when `STAGE_1_TEST_PLAN.md` comes back clean.

## Explicitly out of scope for now

Crouching, wall running, wall jumping. Can be revisited later; the module structure leaves
room.

## Already designed for, not yet built

These shaped stage 1 decisions, so they will not require rework:

- **The dash passes through players but not walls.** The `PlayerPhased` layer is created and
  the collision matrix is configured. `ICharacterMotor.SetPhased` and `SweepCapsule` exist.
- **The dash must not consume or refresh the double jump.** Jump state will live in
  `JumpModule`; the dash module will not touch it.
- **The dash must preserve momentum.** `CharacterMovementState` already separates
  `PlanarVelocity` from `VerticalVelocity`, so a dash can replace one and leave the other.
- **Eight dash directions.** `MathUtil.DirectionIndex8` and `SnapTo8` exist and are tested.
- **Sprint Clash must not be triggered by a dash.** Clash detection will be gated on both
  characters being in `Gait.Sprint` and neither being phased.
- **The dash's vanish effect.** `CharacterPresentation.SetVisible` already hides the renderers,
  so the character disappears and reappears with no ghost copies or trails.
- **Animation events for every later stage.** `AnimationEventId` declares the full set now, so
  the presentation contract does not change shape as stages land.

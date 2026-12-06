# Fredee movement architecture

The goal is a movement foundation that combat, jutsu, networking and progression can all be
built on without rewriting. That means the hard constraint is not "does it work today" but
"can the next eight mechanics be added without touching what is already here".

## The shape of it

```
                 ┌──────────────────────────────────────────────┐
                 │        CharacterUpdateDriver (one Update)    │
                 └───────────────┬──────────────────────────────┘
                                 │ Tick(dt), fixed order
                                 ▼
  ┌────────────────────────────────────────────────────────────────────┐
  │                      CharacterLocomotion                           │
  │   orchestration only: no movement rules live here                  │
  │                                                                    │
  │  1. ICharacterInputSource ──► MoveIntent                           │
  │  2. CameraRelativeDirection ──► world heading                      │
  │  3. GaitSelector           ──► Gait                                │
  │  4. FacingModule           ──► FacingYaw                           │
  │  5. GroundMovementModule   ──► PlanarVelocity                      │
  │  6. GravityModule          ──► VerticalVelocity                    │
  │  7. ICharacterMotor.Move   ──► collision, then read reality back   │
  │  8. AnimationSnapshot      ──► ICharacterAnimationDriver           │
  │                                                                    │
  │         all of it reading and writing one CharacterMovementState   │
  └────────────────────────────────────────────────────────────────────┘
```

Every numbered step is a separate class. **No module calls another module.** They communicate
only by reading and writing `CharacterMovementState`. A new mechanic is a new class plus one
line in `CharacterLocomotion.Tick`.

## The four seams

These are the boundaries that make the rest replaceable.

### 1. Input — `ICharacterInputSource`

Produces a `MoveIntent`: a camera-space stick vector, a look delta, and held flags. Nothing
in it knows about keyboards or touchscreens; nothing in it knows about speeds or physics.

Implementations: keyboard/gamepad, on-screen touch, scripted (tests and the clash dummy), and
a router that merges several at once. A network replay or an AI is just another implementation.

Button presses go through `BufferedPress`, so a jump pressed 80 ms before landing still
jumps. Movement calls `ConsumeJump()`, which can only succeed once per press.

### 2. Physics — `ICharacterMotor`

Backed today by Unity's kinematic `CharacterController`. Chosen over a dynamic Rigidbody
because a fighting game needs deterministic, exact control over airborne trajectories, and
over a hand-written motor because that is a week of edge cases before you can see a character
move. Because everything talks through the interface, a custom sweep-and-slide motor can be
dropped in at stage 8 for deterministic netcode without changing any movement code.

Grounding uses our own sphere cast rather than `CharacterController.isGrounded`, which is
unreliable on slopes and over small bumps.

### 3. Presentation — `ICharacterAnimationDriver`

Movement never touches an `Animator`. It hands over an `AnimationSnapshot` and the other side
decides what to do with it. Three implementations ship: the production `Animator` driver, a
procedural proxy driver so movement is watchable before any clip exists, and a null driver for
tests.

`CharacterProportionProfile` holds everything that depends on body size: capsule dimensions,
visual scale, camera pivot height, and the animation reference speeds. **Chibi versus normal
anime proportions is a matter of assigning a different profile.** The gameplay speeds in
`LocomotionConfig` stay the same, so the game plays identically either way.

### 4. Camera — `ICameraYawProvider`

Movement depends on an idea it owns ("what is forward"), not on a camera class. The
third-person rig satisfies it; a lock-on camera or a fixed arena camera could too.

## Decisions worth knowing about

**Velocity follows the body's facing, not the raw stick.** The body turns toward the stick at
a gait-dependent rate, then moves forward along that heading. This is what prevents the
character sliding sideways while its body points elsewhere, which is the single most common
reason a third-person controller feels cheap. A reversal past 130° triggers a brake, so a hard
turn reads as a plant-and-pivot rather than ice skating.

**The animator blend is driven by measured speed, not by the gait enum.** `GaitBlendMath`
maps speed onto a continuous 0..3 axis (0 idle, 1 walk, 2 run, 3 sprint). Accelerating from
walk to run slides the blend through 1 → 2 instead of jumping between two states. This is what
removes animation snapping, and it is why the sprint needs no transition graph at all.

**Playback speed is scaled by `actual ÷ clip-authored speed`.** This is the standard cure for
foot sliding. It is why `CharacterProportionProfile` stores the speed each clip was authored
at, and why `Fredee ▸ Tools ▸ Measure Animation Clip Speeds` exists.

**The sprint has an entry delay and an exit grace period.** Without them a stick wobble makes
the sprint flicker on and off, which is the most common cause of animation popping in this
kind of controller.

**Velocity is reconciled against what the motor actually achieved.** Without this the
character banks up speed while pressed against a wall and shoots away the instant it clears.

**One `Update` for the whole game.** Characters move, then cameras follow. Scattered `Update`
methods are ordered arbitrarily by Unity, which shows up as a frame of camera jitter that is
very hard to diagnose later. It also avoids Unity's per-component native/managed dispatch,
which is free performance on Android.

**All smoothing is framerate-independent** (`MathUtil.ExpSmooth`, half-life based). Plain
`Lerp(a, b, k)` per frame makes movement feel different at 30 fps and 120 fps. There is a test
pinning this.

**Simulation is ticked from `Update`, through a single entry point.** Variable delta time
gives the most responsive feel for a kinematic controller. `CharacterLocomotion.Tick(dt)` is
the only entry point, so a fixed-step accumulator can be put in front of it for deterministic
netcode without touching any module.

## Where the later stages plug in

| Stage | What is added | Where |
|---|---|---|
| 2 | Jump, double jump | `JumpModule` between steps 5 and 6; `JumpConfig` asset |
| 3 | Falling, landing, air control | `AirControlModule`, replaces step 5 while airborne |
| 4 | Body Flicker / dash | `DashModule` overriding steps 5-6; uses `SweepCapsule` for walls and `SetPhased` for passing through characters |
| 5 | Backflip | a direction case inside `DashModule` |
| 6 | Evasive side-step | `SideStepModule`, separate from dash |
| 7 | Sprint Clash | `ClashDetector`, an overlap query gated on both characters being in `Gait.Sprint` and neither phased |
| 8 | Polish, optimization | tuning the config assets; optional custom motor behind `ICharacterMotor` |

The dash's two hard requirements are already designed for: the `PlayerPhased` layer (set up by
`Fredee ▸ Setup`) does not collide with `Player`, which is how a dash passes through
characters while still being stopped by walls — and is also why a dash can never accidentally
trigger Sprint Clash.

## Deliberate non-choices

- **No Cinemachine.** A fighting game wants exact predictable framing, the rig is ~100 lines,
  and it is cheaper on a mid-range phone than a general-purpose package.
- **No `.inputactions` asset.** Direct device polling behind `ICharacterInputSource` is thinner
  and has no asset to break. Mobile ships with on-screen controls, so runtime rebinding is not
  a stage 1 concern. Swapping in an actions-driven source later is one new file.
- **No Rigidbody.** Covered above.
- **Three assemblies, not twelve.** Modularity here comes from interfaces and the state
  object. More assemblies would mean slower iteration for no structural gain; the one boundary
  worth enforcing (editor code cannot leak into the player) is enforced.

# Fredee

A mobile anime PvP fighting game in Unity 6. Currently building the character movement
foundation; nothing else.

Stylized 3D anime characters, Android-first. Body proportions (chibi versus normal anime
human) are still undecided, so the movement system is deliberately independent of them.

## Status

Stage 1 — idle, walk, run and the Naruto arms-back sprint — is **written but not yet
verified**. It has not been run in Unity. See `docs/STAGE_PLAN.md`.

## Start here

| Document | What it is |
|---|---|
| [docs/FIRST_RUN.md](docs/FIRST_RUN.md) | Install Unity, open the project, press Play |
| [docs/STAGE_1_TEST_PLAN.md](docs/STAGE_1_TEST_PLAN.md) | What to check, and how to report it |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | How the movement system is put together and why |
| [docs/ANIMATION_CLIPS.md](docs/ANIMATION_CLIPS.md) | Getting real clips in, replacing the placeholder character |
| [docs/STAGE_PLAN.md](docs/STAGE_PLAN.md) | The eight stages |

## Requirements

- Unity **6000.0.x** (Unity 6 LTS) with Android Build Support
- Pinned to `6000.0.58f1`; any `6000.0.x` will offer a safe in-line upgrade

## Layout

```
Assets/Fredee/
  Scripts/
    Core/             maths, timers, layer masks
    CharacterInput/   input abstraction: keyboard, touch, scripted, router
    Motor/            ICharacterMotor and the CharacterController implementation
    Locomotion/       gait, ground movement, gravity, facing, orchestration
    Presentation/     animation seam, proportion profiles, placeholder proxy rig
    CameraRig/        third-person follow camera
    Debugging/        on-screen movement and frame-time HUD
    Bootstrap/        the single update driver, mobile runtime settings
  Editor/             setup wizard, scene and animator generators, validator
  Tests/Runtime/      play-mode behaviour tests
tools/compilecheck/   compiles the project against Unity API stubs outside the editor
```

## Unity menu

| Menu item | What it does |
|---|---|
| `Fredee ▸ Setup ▸ Run Full Setup` | Layers, collision matrix, project settings, configs, Animator, test arena |
| `Fredee ▸ Open Test Arena` | Opens the movement test scene |
| `Fredee ▸ Validate Project` | Reports anything misconfigured, with the fix |
| `Fredee ▸ Tools ▸ Measure Animation Clip Speeds` | Reads root-motion speed off clips, for foot-slide matching |
| `Fredee ▸ Tools ▸ Add Chibi Test Character To Open Scene` | Side-by-side proportion comparison |

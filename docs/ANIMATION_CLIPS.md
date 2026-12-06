# Animation clips

The movement system works without any clips — the placeholder proxy driver animates
procedurally — so this can happen whenever you like. But real clips are what make it look
like an anime ninja rather than a diagram.

## How clips reach the game

1. Drop clips into `Assets/Fredee/Animations/Locomotion/` (or `Air/`, `Dash/`)
2. Run **Fredee ▸ Setup ▸ Rebuild Animator Controller**
3. Run **Fredee ▸ Tools ▸ Measure Animation Clip Speeds** and copy the walk/run/sprint numbers
   into the proportion profile's reference speeds
4. On the character, replace `ProxyRigAnimationDriver` with `AnimatorAnimationDriver` and
   point it at the model's `Animator`

Matching is by **name, case-insensitive, substring**. A clip called `Mixamo_FastRun_Inplace`
satisfies the `run` slot. If two clips both match a slot, an exact name match wins.

## Stage 1 slots (needed now)

| Slot | Name must contain | Blend position |
|---|---|---|
| Idle | `idle` | 0 |
| Walk | `walk` | 1 |
| Run | `run` | 2 |
| Sprint | `sprint` | 3 |

Careful: `sprint` must not also contain `run`, or it may be picked for the run slot. Name the
files `Idle`, `Walk`, `Run`, `Sprint` and there is no ambiguity.

## Later slots (declared, not yet used)

Stage 2-6 will look for these. Importing them early does no harm.

| Stage | Slots |
|---|---|
| 2 | `jump`, `doublejump` |
| 3 | `fall`, `land`, `hardland` |
| 4 | `dash` (or eight directional variants) |
| 5 | `backflip` |
| 6 | `sidestepleft`, `sidestepright` |
| 7 | `clash` |

## Getting clips from Mixamo

https://www.mixamo.com — free with an Adobe account.

**Search terms that work well:**

| Slot | Mixamo search | Notes |
|---|---|---|
| Idle | "idle" | Pick a grounded, alert one; avoid long fidget loops |
| Walk | "walking" | |
| Run | "running" | |
| Sprint | "fast run" or "sprint" | Mixamo has no arms-back ninja run. See below |
| Jump | "jump" | Prefer one split into up/air/down, or use "jump up" |
| Backflip | "backflip" | |
| Side-step | "left strafe" / "right strafe" | Or "dodge left" |

**Download settings:**

- Format: **FBX for Unity (.fbx)**
- Skin: **Without Skin** for the clips (you only need the animation); **With Skin** once, for
  the character itself
- Frames per Second: 30 or 60, consistent across clips
- Keyframe Reduction: none

**In-place or not?** Download locomotion clips **In Place** (tick the box where offered) and
let the movement system drive position. Our controller owns velocity; a clip with root motion
fights it. In-place clips report `0.00 m/s` from the measure tool, so instead set the
reference speeds by eye: play the game, adjust `runClipSpeed` in the profile until the feet
stop skating at run speed, then repeat for walk and sprint.

**Import settings in Unity**, per clip:

- Rig → Animation Type: **Humanoid**, Avatar Definition: **Copy From Other Avatar** (point at
  your character's avatar)
- Animation → **Loop Time** on for idle/walk/run/sprint; off for jump/land/backflip
- Animation → **Bake Into Pose** for Root Transform Position (Y) and Rotation, for in-place
  locomotion clips

Humanoid is what makes clips retarget across rigs — it is why the same Mixamo clips will work
whether you end up with chibi or normal proportions.

## The arms-back sprint

There is no Mixamo clip for the Naruto run. Three ways to get one, in order of effort:

1. **Buy it.** Search the Unity Asset Store for "ninja run" or "anime locomotion". Several
   packs include it. Cheapest in time by far.
2. **Edit a Mixamo clip in Blender.** Import a fast-run FBX, rotate the shoulder keys so the
   arms trail behind, flatten the elbow bend, add a little forward torso lean. An hour or two
   if you have used Blender.
3. **Keep the proxy pose as reference.** `ProxyRigAnimationDriver` has the pose parameterized
   (`_sprintArmSweepBack`, `_sprintArmFlare`, `_sprintTorsoLean`). Tune those until the
   silhouette is right, then match it when authoring the real clip.

Whichever you choose, tell me the pack or the clip names and I will match the Animator to it.

## Replacing the placeholder character

The proxy exists only so movement is watchable on day one. To swap it out:

1. Drop your rigged model into the scene as a child of the character root
2. Delete the `Visual` child (the primitive figure)
3. Move the model under the root, named `Visual`
4. On `CharacterPresentation`, set **Visual Root** to it
5. Remove `ProxyRigAnimationDriver`, add `AnimatorAnimationDriver`, assign the model's
   `Animator` and the generated controller
6. Set `CharacterPresentation ▸ Animation Driver Behaviour` to the new driver
7. Adjust the proportion profile's capsule height, radius and camera pivot to suit the model

Nothing below the presentation layer changes. That is the point of the seam.

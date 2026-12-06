# Movement Spec — Godot 4

**Scope: movement only.** Walk, run, Naruto run, jump, double jump. Nothing else.

Do not build combat, chakra, abilities, enemies, world, menus, inventory,
networking or art. Do not build wall running, tree climbing or water running —
they appear in the reference images but they are **out of scope**. If it is not
one of the five states below, it does not get written.

Reference images are in `reference/`. Open them. The written descriptions and the
images are both normative — where the text is ambiguous, the images decide.

---

## How this should feel, overall

The reference character is light, fast and committed. There is almost no weight
in the acceleration and a lot of weight in the impacts. The character snaps to
full speed, but every footfall at speed and every landing throws dust.

That contrast is the entire feel. Get it wrong in either direction and it dies:

- Weight in the acceleration (slow ramp-up, momentum, sliding) makes it feel like
  a military shooter. Wrong game.
- No weight in the impacts (no dust, no landing settle) makes it feel like a
  floaty asset-store controller. Also wrong.

**Snappy to start, heavy to land.**

---

## 1. Test environment

- Flat ground plane, 60m x 60m
- Three static boxes at 1m, 2m and 4m — for testing jump clearance
- Default grey material. No textures, no lighting work, no sky.
- Debug label printing: state, horizontal speed, vertical velocity, grounded,
  air jumps remaining

The debug label is required. Tuning movement blind is how this goes wrong.

---

## 2. The five states

### Walk
`reference/walk_and_idle.jpg`, `reference/sheets/walk_to_run_6fps.jpg`

**Pose.** Spine upright. Shoulders level. Arms hang low and swing only slightly.
Short stride, feet stay close to the ground. No forward lean at all.

**Feel.** Unhurried but not heavy. Walking is a precision tool — lining up a jump,
edging along a ledge. It must feel like the character is choosing to go slow, not
like they are wading. If walking feels like a punishment nobody will ever use it.

**Must not.** No exaggerated hip sway. No head bob — it reads as drunk at low speed.

---

### Run
`reference/normal_run.jpg`, `reference/sheets/run_10fps.jpg`

**Pose.** Moderate forward lean, roughly 10–15 degrees. **Arms bent at the elbow,
swinging in opposition to the legs, kept close to the body.** This is an ordinary
athletic run.

**Feel.** Light and quick. Top speed arrives in under a fifth of a second — the
character effectively snaps to speed. There is no ramp. Weight comes from the
footfalls, not from slow acceleration: dust puffs start once at full run speed.

**Must not.** No acceleration curve. No slide when stopping — he plants and stops.
Do not add momentum because it seems more realistic; it is the wrong feel.

---

### Naruto run
`reference/naruto_run.jpg`, `reference/naruto_run_two_angles.jpg`, `reference/sheets/naruto_run_10fps.jpg`

**This is the signature state. Get this one right before anything else.**

**Pose.** Torso pitched forward until it is nearly parallel with the ground. Head
up and leading, looking forward not down. **Both arms straight back behind the
body, stiff, trailing like wings. They do not swing — they are held.** Stride is
long and fully extended, legs reaching far in front and far behind.

Look at `naruto_run_two_angles.jpg`. Both frames show it: the arms are locked
straight back, the body is thrown forward ahead of the feet.

**Feel.** Committed. This is not "run but faster" — it is a different mode with a
different cost. The character has thrown their weight forward and is now chasing
their own centre of gravity. Turning should feel noticeably heavier than in Run:
you commit to a direction and the turn costs you.

**Must not.** The arms must never swing — the moment they swing it is just a fast
run and the whole thing is lost. The lean must be dramatic, not subtle. If a
player cannot tell at a glance which of Run and Naruto run they are in, it is wrong.

---

### Jump
`reference/jump_frames/` — twelve frames at 16fps, takeoff through landing

**Pose.** On takeoff, a dust puff is left on the ground. In the air **the arms
spread wide, close to a T shape, legs apart, body upright.** This is not a tucked
athletic jump — the splayed pose is deliberate and is most of the character.
Landing throws another dust puff.

Walk through `jump_frames/jump_01.jpg` to `jump_12.jpg` in order. That is the
whole arc: stand, launch, arms open, apex, descend, land, settle.

**Feel.** Decisive going up, brief float at the apex, quick coming down. Rise and
fall should be clearly separate beats, not one smooth parabola — the hang at the
top is what makes it feel ninja rather than physics.

Short hops are about a third of a second. Full leaps clear a street — the
character covers real horizontal ground, so jump distance scales with the speed
you carried into it.

**Must not.** Do not make the apex symmetric and short, it kills the float. Do not
tuck the limbs. Do not let the jump start from a crouch wind-up — it starts
immediately on press.

---

### Double jump

**Not visible in the supplied reference footage — specified from direction.**

**Pose.** A full flip in the air — rotating forward through a complete revolution,
then recovering to the normal fall pose before landing. The rotation is fast and
completes well before touchdown so the player is never landing blind.

**Feel.** The flip is the reward for pressing the button. The second jump should
feel like a sharp snap upward rather than a smooth second lift — a kick, not a
lift. It gives less height than the first jump but it is the more satisfying of
the two because of the rotation.

Available once per airborne period. Resets on landing.

**Must not.** Do not let the rotation still be running at landing. Do not make
the second jump as strong as the first. Do not allow a third.

**Confirm with Ferdinand:** front flip or back flip, and whether the direction
can be changed mid-flip.

---

## 3. Starting tuning values

Starting points, not final. Every one goes in an exported variable so it is
tunable in the inspector while the game runs.

| Value | Start at |
|---|---|
| Gravity | 22.0 m/s² |
| Walk speed | 2.5 m/s |
| Run speed | 9.0 m/s |
| Naruto run speed | 14.0 m/s |
| Ground acceleration | 60.0 m/s² |
| Ground deceleration | 45.0 m/s² |
| Air control | 0.35 × ground acceleration |
| Jump height | 2.8 m |
| Double jump height | 2.0 m |
| Model turn speed, Walk/Run | 12 rad/s |
| Model turn speed, Naruto run | 5 rad/s |
| Coyote time | 0.12 s |
| Jump buffer | 0.15 s |

Derive jump velocity from height: `jump_velocity = sqrt(2 * gravity * jump_height)`.
Keeps height meaningful when gravity is tuned.

The two different turn speeds are deliberate — the heavier turn is what makes
Naruto run feel committed.

---

## 4. Implementation notes

- `CharacterBody3D`, movement in `_physics_process`.
- Explicit state machine, single enum, one function per state. Not booleans —
  `is_jumping and not is_falling and is_sprinting` is how this becomes
  unmaintainable by week two.
- **Coyote time and jump buffering are required, not polish.** Touch input has
  worse timing precision than a keyboard, so without them the jump feels broken
  on a phone specifically.
- Movement is camera-relative. The model rotates toward the movement direction
  at `turn_speed`; it never snaps.
- `AnimationTree` state machine, not direct `AnimationPlayer` calls. Blends
  around 0.15s, except into and out of Naruto run at 0.2s.
- Keep the model's visual rotation separate from the physics body's movement
  direction. Doing both on one node breaks as soon as the lean is added.

### Mobile input
- Virtual joystick bottom left. Analog magnitude drives walk vs run — below 0.5
  walks, above 0.5 runs.
- Jump button bottom right. Tap again airborne for the double jump.
- Sprint button above jump, held, for Naruto run.
- Touch targets at least 60px. Register on press, not release.

### Dust and splashes
Not polish. A significant part of why the reference reads as weighty.
`GPUParticles3D`, one-shot, at the feet:

- Each footfall at run speed or above
- Jump takeoff
- Landing — bigger than the footfall puff

Small white-grey puffs. Build these alongside the movement, not after.

---

## 5. Animations — author these in Blender

Claude Code builds these. Script Blender with Python, bake to keyframes, export
glTF 2.0 (`.glb`) and import into Godot.

**If a rigged character already exists, animate that armature. Do not make a new
one.** If there is no rig yet, say so before starting rather than inventing one.

### Global rules
- 24 fps. Bake every curve to keyframes before export — no drivers, no constraints
  surviving into the export.
- **Root motion off.** All clips are in-place. Movement is driven by code; the
  animation only supplies the pose. A clip that travels will fight the controller.
- Loops must be seamless: first and last frame identical, and the interpolation
  across the loop point checked, not assumed.
- Action names must match exactly, because the AnimationTree looks them up by name:
  `idle`, `walk`, `run`, `naruto_run`, `jump_start`, `jump_rise`, `jump_fall`,
  `jump_land`, `double_jump`.

### idle — loop, 96 frames
Standing, weight even. Very small breathing motion in the chest and shoulders.
Almost nothing else. Sword or back attachment stays static.

### walk — loop, 32 frames, two full steps
Standard contact / down / pass / up cycle, twice.
- Spine: about 2° forward. Effectively upright.
- Arms: shoulders relaxed, elbows bent about 15°, swinging roughly ±15°.
- Stride moderate. Feet stay low — no lift-off, one foot always near the ground.

### run — loop, 20 frames, two full steps
- Spine: 10–15° forward.
- Elbows bent about 80°, arms swinging roughly ±40°, kept close to the ribs.
- Clear airborne phase between steps — both feet off the ground at the pass pose.
- Opposition: right arm forward with left leg forward.

### naruto_run — loop, 18 frames, two full steps
**The signature clip. Spend the most time here.**
- Spine pitched 55–70° forward so the torso is close to parallel with the ground.
- Neck counter-rotated so the head stays up and the gaze is forward, not down.
  This is important — head down reads as a stumble, head up reads as intent.
- **Arms extended straight back from the shoulders, elbows nearly straight
  (5–10° bend), held roughly in line with the torso. They do not swing.** Allow
  only a few degrees of secondary motion so they do not look frozen.
- Hands open and flat, trailing.
- Stride long and fully extended, reaching far in front and far behind.
- Long airborne phase — more air time than `run`.

Reference: `reference/naruto_run_two_angles.jpg`, `reference/naruto_run.jpg`.

### jump_start — one-shot, 6 frames
Legs extend and push off. No crouch wind-up — the push begins on frame 1,
because the jump has to fire the instant the button is pressed.

### jump_rise — one-shot, 8 frames
Arms open outward from the sides to wide, close to a T. Legs separate. Body
stays upright. By the last frame the arms are fully open.

### jump_fall — loop, 24 frames
Arms held wide. Very slow drift in the arms and legs so it does not look frozen
on a long fall. Body upright.

### jump_land — one-shot, 10 frames
Absorb: knees bend on contact, torso dips, then returns. Frames 1–4 are the
impact, 5–10 the recovery. This clip is what sells the weight — do not shorten it.

### double_jump — one-shot, 24 frames
- Full 360° forward rotation about the character's local left-right axis.
- Tuck during the rotation — knees toward the chest, arms in.
- **Rotation completes by frame 18.** Frames 19–24 extend back out into the
  `jump_fall` pose so the player never lands mid-spin.
- Faster and snappier than the first jump's rise.

Not present in the reference footage — built from direction. Confirm forward
versus backward rotation with Ferdinand before finalising.

### Export checklist
- One `.glb` containing the armature and all actions as separate NLA strips
- Scale applied, transforms cleared, armature at origin facing -Z
- Verify in Godot that every action imported with the exact names above
- Verify each loop plays seamlessly in Godot, not just in Blender

---

## 6. Camera

`reference/camera_framing.jpg` — top row is a jump, bottom row is standing and
running. Read the framing off those before building.

The camera is half of how the movement feels. It is not a separate task to do
afterwards; build it alongside the controller.

### Framing, read off the reference
- Third person, behind and above, pitched **down about 10–15°**. You see the top
  of the character's head and shoulders, and a lot of ground ahead of them.
- The character sits **low in frame** — feet around 85% down the screen, head
  around 65%. They occupy roughly a fifth of the frame height. The space is in
  front of the character, not behind.
- Horizontally centred, or very slightly off-centre.
- Distance around 4.5m, camera pivot around 1.6m up from the character's origin.

### Follow behaviour — the important part
- **Horizontal follow is tight.** Small lag, about 0.08s. The camera stays behind
  the character through turns without feeling rubbery.
- **Vertical follow is clearly damped, about 0.25s.** On a jump the character
  visibly rises within the frame before the camera catches up, then settles.
  You can see this in the top row of the reference image — frame 1 to frame 2,
  the character climbs in frame.

  This is not a bug to fix. The vertical lag is what makes jumps feel like they
  have height. If the camera locks to the character vertically, every jump feels
  flat.

- The camera does **not** pitch with the character. It stays level through the
  whole jump arc.

### Per-state changes
| State | Distance | FOV |
|---|---|---|
| Idle / Walk | 4.5 m | 70° |
| Run | 4.8 m | 74° |
| Naruto run | 5.4 m | 82° |

Transition over about 0.35s, eased. The FOV widening in Naruto run is doing a lot
of work for the sense of speed — without it, 14 m/s does not read as fast.

### Implementation
- `SpringArm3D` on a pivot node that follows the character, with the camera as
  its child. The spring arm handles obstruction automatically.
- Pivot follows the character position with separate horizontal and vertical
  damping — do not use one smoothing value for both. The split is the point.
- Pitch clamped between -60° and +35°.
- Camera-relative movement: the controller reads the camera's yaw to build the
  movement direction.

**On obstruction:** in the reference footage the camera clips straight through
the character on vertical surfaces — look at the wall sequence. That is a defect
in the reference, not a style choice. Use the spring arm properly and do not
reproduce it.

### Touch input
- Right half of the screen is a drag area for camera look. Must not conflict with
  the jump and sprint buttons — exclude their rects from the drag area.
- Horizontal drag sensitivity higher than vertical, roughly 1.5 to 1.
- Optional gentle auto-align behind the character when moving forward with no
  camera input for about 1.5s. Make it an exported toggle — some players hate it.

---

## 7. Character model

Images in `reference/character/`. Read them before modelling anything.

Build the base body and rig to this. Clothing variants, clan features and the
customisation system are **out of scope** — one character, one outfit, enough to
test movement on.

### Proportions
**About 6 heads tall.** Youthful, teenage build. Slim, narrow shoulders, no
muscle definition. Loose clothing so the silhouette is soft shapes rather than
anatomy.

This is the middle ground — not chibi, not realistic 7.5–8 heads. Getting this
wrong is the fastest way to make it feel like a different game.

### Head
`reference/character/head_front_and_side.jpg`

- **Hair is one solid geometry mass with a jagged spiky silhouette.** Flat black,
  barely any highlight. Not strand cards, not alpha planes — a sculpted chunk
  with spikes cut into the outline. Jagged fringe over the forehead, sideburns
  in front of the ears.
- Eyes almond-shaped, white sclera, dark iris, dark upper lash line. Slightly
  larger than realistic but nowhere near big-anime-eye territory.
- Eyebrows are thin dark arcs, separate geometry from the hair.
- **Nose is minimal.** Front-on it is almost invisible — just a hint. In profile
  there is a proper bridge. The geometry exists; it simply is not shaded from
  the front.
- Mouth is a small simple line.
- Jaw soft and youthful, chin slightly pointed.

### Body and default outfit
`reference/character/body_front_and_side.jpg`

- Loose v-neck short-sleeve shirt, dark olive-brown
- Loose tapered trousers gathered at the calf, mid-brown
- Purple-blue sash tied at the waist
- Off-white shin wraps from calf to ankle
- Open-toe sandals, grey-tan

### Shading — the important part
This is where the look lives. Get the shader right and a mediocre model still
reads correctly; get it wrong and a perfect model looks like a different game.

- **Hard two-tone cel ramp on body and clothing.** A sharp terminator, not a
  gradient. Look at the shirt in the reference — there is a crisp edge between
  lit and shadow, and the shadow boundary follows big blobby shapes rather than
  fine geometry.
- **The shadow side is not black.** Roughly 60–70% the value of the lit side.
  Crushing it to black kills it.
- **The face uses a separate, nearly flat ramp.** Almost no shadow banding on
  the face at all, while the clothing bands hard. This is deliberate and it is
  standard anime-shader practice — a hard terminator across a face produces ugly
  shapes across the nose and eye sockets.
- **No outlines.** There is no ink line anywhere on this character. Do not add
  an inverted-hull or post-process outline — that is a different style (Guilty
  Gear, Genshin) and it will not match.
- Strong ambient fill. Low overall contrast.

### Rig
Standard humanoid skeleton, Godot-compatible. Must support:
- Spine pitch to 55–70° forward for the Naruto run without the shirt collapsing
- Shoulders rotating fully back for the locked-arm pose
- Full 360° body rotation for the double jump

Weight-paint the loose trouser legs and shirt hem so they do not pinch at the
extremes of those poses. Those three are the stress cases — test them before
calling the rig done.

---

## 8. Definition of done

1. All five states transition with no visible animation pops
2. Run and Naruto run are distinguishable at a glance, from behind, in motion
3. Every value in section 3 is tunable in the inspector while running
4. It feels right **on a phone, tested on a phone** — not on desktop with a keyboard
5. Every action in section 5 imported into Godot under the exact expected name
6. Every looping clip loops seamlessly **in Godot**, checked in engine
7. Camera framing matches `reference/camera_framing.jpg` side by side
8. A jump shows the character rising in frame before the camera settles
9. Character silhouette matches `reference/character/idle_front_full.jpg` at a glance
10. Face shades nearly flat while the clothing bands hard
11. A player with no objective and no combat will mess about in the grey training
   ground for ten minutes because moving is enjoyable on its own

Point 11 is the real gate. If it fails, nothing else gets built.

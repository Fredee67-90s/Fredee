# Movement reference

Taken from a gameplay video you supplied (a Naruto-themed Minecraft mod, TikTok
`@lucid_cheese`). Frames were examined directly; this records what was read off them so later
stages stay aimed at the same target. The video itself is not stored here.

## What the reference establishes

**The arms-back sprint is the primary locomotion, not a special move.** The character is in it
almost the entire clip — through the village, across water, through the forest. It is the
default way of getting anywhere. That matters for tuning: the sprint must be comfortable to
hold for minutes, not a burst.

**The sprint pose, precisely.** Arms straight, trailing behind, held **low** — around hip
height rather than shoulder height — and splayed slightly outward rather than pinned flat to
the body. Measured off the frames, roughly **70-80° back** from hanging straight down. Torso
leaned forward hard, around **25-30°**. Head stays level and forward.

This matches the proxy driver's defaults (`_sprintArmSweepBack = 72`, `_sprintArmFlare = 14`,
`_sprintTorsoLean = 26`). No change needed, and these are the numbers to hand to an animator.

**Proportions: normal anime-human, stylized, low-poly.** Head is roughly one sixth of total
height. Clearly not chibi, clearly not realistic, flat-shaded with no texture detail. If this
is the look you are after, `Proportions_NormalAnime` is the profile to build on — though the
system stays proportion-agnostic either way until you decide.

**The camera is closer than a standard third-person rig.** The character fills a substantial
part of a vertical frame, the camera sits just above shoulder height looking slightly down,
and it follows tightly with very little lag. Adjusted the defaults toward this.

**Traversal speed is high.** The character crosses the village in a few seconds. The sprint
reads faster than the 10 m/s default; somewhere in the **12-15 m/s** range looks closer.
Left at 10 for now because that is a feel decision for you to make with the slider in play
mode, not one to copy off a video — see `STAGE_1_TEST_PLAN.md` section C.

**Big committed leaps, with a particle burst at the launch.** Relevant to stage 2: the jump
is not a small hop. There is a visible chakra-style burst at the feet on takeoff, and the
airborne pose keeps the arms back with the legs tucked.

**Water running.** Not in scope, but worth noting the reference treats surfaces as a traversal
layer. Nothing in the current architecture blocks adding a surface type later.

## What this does not settle

The reference is a traversal/exploration game. Yours is a PvP fighter, where committed
high-speed movement has to coexist with reading an opponent and reacting. Expect sprint
acceleration and turn rate to end up tighter than the reference, even if top speed matches.

## Changes made from this

- Camera distance `4.6 → 4.0`, shoulder offset `0.35 → 0.45`, start pitch `14° → 11°`,
  follow half-life `0.055 → 0.045` (tighter, closer, slightly more over-the-shoulder)
- Sprint FOV widening kept, since the reference shows a clear speed read
- Sprint pose values confirmed rather than changed

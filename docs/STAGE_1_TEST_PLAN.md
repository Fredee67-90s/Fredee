# Stage 1 test plan — idle, walk, run, Naruto sprint

I cannot run Unity, so **none of this has been verified**. The code compiles (three
configurations: new Input System, legacy Input Manager, and an Android player build) and the
automated play-mode tests encode the intended behaviour, but nobody has watched the character
move yet.

Work through this with the HUD open (`F1`). For anything that fails, the HUD numbers tell me
which module to look at, so please quote them.

## A. Does it run at all

| # | Check | Pass looks like |
|---|---|---|
| A1 | Press Play | Figure stands on the checkerboard, HUD top-left, no console errors |
| A2 | Test Runner → PlayMode → Run All | All green |
| A3 | `Fredee ▸ Validate Project` | No `FAIL` lines |

## B. Idle

| # | Check | Pass looks like |
|---|---|---|
| B1 | Stand still 10 seconds | HUD `Speed` is `0.00`, `Position` does not change |
| B2 | Watch the figure | A slow breathing bob. Not frozen, not twitching |
| B3 | HUD `Grounded` | `yes`, `slope 0°` |

## C. Walk / run / sprint

Use the **100 m sprint lane** at world z = +20, markers every 10 m.

| # | Check | Pass looks like |
|---|---|---|
| C1 | Gamepad/touch stick at ~40% | HUD `Gait: Walk`, speed under 1.9 |
| C2 | Full stick | `Gait: Run`, speed settles at ~5.6 |
| C3 | Hold Shift while running | `Gait: Sprint` after a brief delay, speed climbs to ~10.0 |
| C4 | Watch the arms in sprint | **Both arms straight and pinned behind.** This is the pose the whole sprint sells — if it looks wrong, say how |
| C5 | Sprint the lane, time it | ~10 s for 100 m. If it is far off, quote the time |
| C6 | Release Shift mid-sprint | Drops smoothly back to run, no jerk |
| C7 | Release the stick at full sprint | Decelerates to a stop in roughly a metre or two, no sliding |

**Keyboard note:** `W` is always full deflection, so keyboard cannot currently walk — it goes
straight to run. If you want a walk modifier key on keyboard, say so and I will add it.

## D. Transitions and animation quality

This is the section that matters most.

| # | Check | Pass looks like |
|---|---|---|
| D1 | Accelerate idle → walk → run → sprint slowly | HUD `Anim blend` slides smoothly 0 → 1 → 2 → 3. **No jumps in the number** |
| D2 | Watch the legs across that range | Stride frequency rises with speed. No sudden cadence changes |
| D3 | Watch the feet on the checkerboard | Feet should not visibly skate. Quote the speed where it looks worst |
| D4 | Run → sprint → run repeatedly | No popping in the arms as they go back and return |
| D5 | Tap Shift for a single frame while running | Sprint must **not** engage. HUD `Sprint req: yes, engaged: no` |
| D6 | Jiggle the stick while sprinting | Sprint holds. `Gait` stays `Sprint` |

## E. Rotation and direction changes

| # | Check | Pass looks like |
|---|---|---|
| E1 | Standing still, flick the stick to a new direction | Body pivots almost instantly, then moves |
| E2 | While running, turn 90° | Smooth arc, body leads, no snap |
| E3 | While sprinting, turn 90° | A noticeably wider arc than E2 — the sprint is committed |
| E4 | While sprinting, reverse 180° | HUD shows `Hard turn: BRAKING`, speed drops, character plants and pivots. **Should not skate through the turn** |
| E5 | Rotate the camera, then push the stick forward | Character moves away from the camera, not along world forward |
| E6 | Circle the camera while running | Heading follows the camera continuously, no stutter |

## F. Camera

| # | Check | Pass looks like |
|---|---|---|
| F1 | Run around | Camera follows tightly, no rubber-banding |
| F2 | Enter sprint | FOV widens and camera pulls back slightly as speed builds |
| F3 | Run into the **camera corridor** at x≈55, z≈10 | Camera pulls in rather than clipping through the walls |
| F4 | Exit the corridor | Camera eases back out — should not snap |

## G. Ground handling

| # | Check | Pass looks like |
|---|---|---|
| G1 | Walk up the **15° and 30° slopes** (x = -50 and -34, z = -30) | Climbs smoothly, no bouncing, HUD `slope` reads the real angle |
| G2 | The **45° slope** | Still climbs (limit is 50°) |
| G3 | The **55° slope** | Refuses to climb. HUD `Grounded: no` on the face of it |
| G4 | Run down a slope | Stays glued. Should not launch off the bottom |
| G5 | The four **stair flights** (x = 20, 30, 40, 50 at z = -30) | 0.15 / 0.25 / 0.35 m climb smoothly; the 0.5 m flight should not |
| G6 | Sprint into the long wall at z = +50 | Stops dead. HUD `Speed` drops to ~0 and does **not** sit high |
| G7 | After G6, back off and run away | Normal acceleration — no sudden burst of stored speed |

## H. Performance

| # | Check | Pass looks like |
|---|---|---|
| H1 | HUD frame readout while sprinting in the editor | Steady. Quote `Avg` and `Worst` ms |
| H2 | Android build, same test | Quote both numbers. Mid-range target is 16.6 ms avg |
| H3 | Turn the HUD off for the real measurement | `OnGUI` itself costs a little on mobile |

## I. Proportions

| # | Check | Pass looks like |
|---|---|---|
| I1 | `Fredee ▸ Tools ▸ Add Chibi Test Character To Open Scene`, then Play | A short, big-headed figure next to the player |
| I2 | Compare silhouettes | This is the chibi-versus-normal decision, visible rather than imagined |
| I3 | Swap the player's `CharacterPresentation ▸ Profile` to `Proportions_Chibi` and Play | Capsule, camera height and visual scale all change together; movement speeds unchanged |

---

## How to report back

For each failure, the most useful thing is:

1. The check number (e.g. `D3`)
2. The HUD numbers at the moment it looked wrong
3. One sentence on what you saw versus expected

"D4 fails — at blend 2.4 the arms snap back instead of easing, Speed 7.8" is something I can
fix directly. "The sprint feels off" is not.

Feel is yours to judge and I will not argue with it. If run speed 5.6 and sprint 10.0 feel
wrong for the game you want, those are two numbers in
`Assets/Fredee/Settings/LocomotionConfig.asset` and you can drag them live while playing — tell
me where they land and I will make those the defaults.

# First run

Start to finish, this is about 15 minutes, most of it Unity installing.

## 1. Install Unity

1. Install **Unity Hub**: https://unity.com/download
2. In Hub → Installs → Install Editor → pick the newest **Unity 6 LTS** (`6000.0.x`).
3. Tick these modules during install:
   - **Android Build Support**
   - **OpenJDK**
   - **Android SDK & NDK Tools**

The project is pinned to `6000.0.58f1`. If you install a different `6000.0.x` patch, Unity
will offer to open the project with yours — accept it. That is a normal, safe upgrade within
the same LTS line. **Do not** open it with Unity 2022 or earlier; a project cannot be
downgraded.

## 2. Get the project

```bash
git clone https://github.com/Fredee67-90s/Fredee.git
cd Fredee
git checkout claude/naruto-pvp-unity-restart-87wfor
```

## 3. Open it

Unity Hub → Add → Add project from disk → pick the `Fredee` folder → open it.

First open takes several minutes: Unity is downloading packages (URP, Input System, Test
Framework) and generating the `Library` folder. **Some console errors during this first import
are normal** — scripts compile before packages finish resolving. Wait for it to settle.

## 4. Run setup

Menu bar → **Fredee ▸ Setup ▸ Run Full Setup**

This creates the layers and collision matrix, the config assets, the Animator Controller, and
the test arena, and configures Android build settings. It is safe to run again at any time and
will never overwrite config values you have tuned.

Read the Console output. Two things it may ask you to do:

- **"Active input handling set to Both. RESTART THE EDITOR."** Do restart. Unity cannot change
  this live.
- **"ACTION NEEDED: no render pipeline asset assigned."** Takes 30 seconds:
  1. In the Project window, right-click `Assets/Fredee/Settings` → Create → Rendering →
     **URP Asset (with Universal Renderer)**
  2. Project Settings → Graphics → set **Default Render Pipeline** to the new asset
  3. Project Settings → Quality → for each quality level, set **Render Pipeline Asset** to it

  Movement works without this and the placeholder materials adapt either way, so it is not
  blocking — but do it before any art work starts.

Then run **Fredee ▸ Validate Project** and confirm there are no `FAIL` lines.

## 5. Press Play

**Fredee ▸ Open Test Arena**, then Play.

You should see a slim dark-blue figure with an orange headband and a trailing scarf, standing
on a grey checkerboard, with a debug readout in the top-left.

### Controls

| Action | Keyboard | Gamepad | Touch |
|---|---|---|---|
| Move | `W A S D` | left stick | left-half virtual stick |
| Walk | partial stick only | partial stick | partial stick |
| Sprint (arms-back) | hold `Shift` | `L3` or `LT` | push stick to the edge, or the sprint button |
| Camera | move the mouse | right stick | drag on the right half |
| Toggle HUD | `F1` | — | three fingers |

Jump, dash and side-step controls are already mapped (`Space`, `F`, `Q`/`E`) but **do nothing
yet** — those are stages 2 to 6.

## 6. What to look at

Work through `STAGE_1_TEST_PLAN.md` and report back. That document is written so your answers
point at specific code.

## 7. Android build (optional at this stage)

1. File → Build Settings → Platform **Android** → Switch Platform
2. The test arena should already be scene 0. If not, run **Fredee ▸ Setup ▸ Rebuild Test Arena**
3. Build And Run with your phone connected and USB debugging on

The arena already includes mobile on-screen controls and a frame-time readout, so an early
device build is worth doing to see the real frame pacing.

## Running the automated tests

Window → General → **Test Runner** → **PlayMode** → Run All.

These prove behaviour: that run speed actually reaches the configured value, that idle does
not drift, that the sprint needs its entry delay, that velocity does not bank up against a
wall. They cannot prove anything about how it *feels* — that is what step 6 is for.

## If something is wrong

| Symptom | Cause |
|---|---|
| Everything is magenta | No render pipeline assigned but URP materials exist. Do step 4's URP steps, then `Fredee ▸ Setup ▸ Rebuild Test Arena`. |
| Character falls through the floor | Layers missing. Run `Fredee ▸ Setup ▸ Fix Layers and Collision Matrix`. |
| Character does not move at all | Console will name the cause. Usually a missing `LocomotionConfig` — run full setup. |
| No input response | Active input handling did not apply. Restart the editor. |
| `Fredee` menu missing | Scripts failed to compile. Check the Console for the first error. |

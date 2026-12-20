# Sprite pipeline

Everything about a character's animation lives in one JSON manifest. No
sprite name, frame count or timing is hard-coded anywhere in the game code,
so supplying a new sheet later never means rebuilding the controller.

```
assets/characters/player/
    animations.json      <- you edit this
    idle.png             <- your sheets
    walk.png
    run.png
```

## 1. Add the sheet

Drop the PNG in the character folder. Godot import settings that matter:

| Setting | Value | Why |
|---|---|---|
| Filter | Off (nearest) | keeps pixel art crisp |
| Mipmaps | Off | avoids blurring when the camera scales |
| Compress Mode | Lossless | VRAM compression makes the sheet unreadable to the slicer |

## 2. Inspect it

Open `tools/sheet_inspector.gd` in the Godot editor, point `SHEETS` at your
file and run it (**File > Run**). It prints the frames it detected, each
frame's pixel box, the silhouette sizes and a ready-made manifest line.

Frame counts are never assumed. The inspector tells you what is actually on
the sheet; if a manifest entry disagrees with it you get a warning naming
both numbers, not a silent mis-slice.

## 3. Write the manifest entry

```json
"walk": {
  "file": "walk.png",
  "frames": 8,
  "fps": 11,
  "loop": true,
  "align": "feet",
  "crop": [0, 90, 1344, 420],
  "background": { "mode": "corner", "tolerance": 30 },
  "events": { "1": "footstep", "5": "footstep" }
}
```

### Field reference

| Field | Default | What it does |
|---|---|---|
| `file` | — | sheet filename, relative to `sprite_dir` |
| `frames` | — | expected count; a mismatch with detection is reported |
| `fps` | 12 | playback rate |
| `loop` | true | `false` makes it a one-shot that locks the controller |
| `layout` | `"auto"` | `auto` scans for gaps between frames; `grid` uses `cols`/`rows` |
| `cols`, `rows` | 1 | grid dimensions when `layout` is `"grid"` |
| `crop` | whole image | `[x, y, w, h]` region to read — use it to cut titles and captions |
| `background` | none | `{"mode": "corner"\|"color"\|"none", "color": "#rrggbb", "tolerance": 0-255, "feather": true}` |
| `align` | `"bottom_center"` | `none`, `center`, `bottom_center`, `feet` |
| `order` | natural | explicit frame order, e.g. `[0,1,2,3,2,1]` for a ping-pong loop |
| `durations` | all 1.0 | per-frame hold multipliers, for holding a key pose |
| `offset` | `[0,0]` | nudge the whole clip in pixels |
| `flip_h` | false | for a sheet drawn facing the other way |
| `events` | none | `{"frame index": "event name"}` |
| `gap` | 2 | empty columns that separate two frames in `auto` layout |
| `min_frame_width` | 6 | ignore detected islands narrower than this |
| `padding` | 2 | transparent border added around every frame |

### Frame events

An event fires once when its frame appears. Built-in handlers:

| Event | Effect |
|---|---|
| `footstep` | dust puff at the feet |
| `muzzle` | muzzle flash at the gun |
| `shell` | ejected casing |
| `reload_done` | ends the reload early, on the frame the magazine seats |

Add your own by extending `_on_frame_event` in `src/player/player.gd`.

## Why alignment matters

A hand-authored sheet almost never has the character at the same offset in
every cell. Played back raw, the character jitters, drifts or pops.

The slicer measures each frame's silhouette, then re-pastes every frame into
one uniform canvas using a stable anchor:

* **`bottom_center`** — centre horizontally, sit on the floor. Good default.
* **`feet`** — floor-aligned, centred on the average X of the lowest ~14% of
  the silhouette. This tracks the feet rather than the swinging torso, which
  is what keeps a walk or run cycle planted. Use it for locomotion.
* **`center`** — bounding-box centre. For air poses and effects.
* **`none`** — keep the cells exactly as cut, for sheets already aligned.

Because every clip ends up on an identically sized canvas, switching between
animations cannot shift the character either.

## State resolution

Gameplay asks for a *state*. The controller walks a chain, most specific
first, and takes the first one that has real artwork:

```
pistol_run_fire  ->  run_fire  ->  pistol_run  ->  run  ->  idle
```

So the moment you add a `pistol_run_fire` sheet it starts being used, with
no code change. Anything still missing is reported once, by name, in the
output panel and as an on-screen notice — never invented, never silently
replaced by a blank.

## Transitions

* Re-requesting the state already playing does not restart it, so holding a
  direction cannot make a loop stutter.
* Two loops swapped mid-stride keep their phase, so walk to run does not
  snap the legs back to frame 0.
* One-shots (reload, dodge, hurt, death) lock the sprite until they finish,
  then hand back to whatever gameplay asked for meanwhile.
* `AnimController.clip_duration()` lets gameplay take its timing *from* the
  artwork: supply a 14-frame reload and the reload takes exactly that long.

## Adding a whole new animation later

1. Drop the sheet in the folder.
2. Run the inspector to get the frame count.
3. Add the manifest entry.
4. If it is a brand-new gameplay state, add its name to the candidate list
   in `Player._update_animation`.

Steps 1–3 need no code at all.

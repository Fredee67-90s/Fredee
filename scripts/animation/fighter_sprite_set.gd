class_name FighterSpriteSet
extends Resource
## Declarative description of ONE character's artwork.
##
## This is the seam between artwork and the movement system. The movement code,
## the state machine and the clash director never name a raw animation string —
## they ask for a LOGICAL KEY (AnimKey.IDLE, AnimKey.RUN, ...) and this resource
## maps it onto whatever animations the supplied SpriteFrames actually contains.
##
## Consequences that matter for this project:
##   * Swapping a character's art = authoring one new .tres. No code changes.
##   * Naruto and Sasuke each get their OWN set, so Sasuke can never silently
##     inherit Naruto's signature run (they are different resources entirely).
##   * Animations that were never supplied resolve to "" instead of falling back
##     to idle, so missing frames are reported rather than faked.

## How many facings the supplied artwork covers.
enum DirectionMode {
	SIDE_ONLY,  ## left/right only (horizontal flip). Most fan sprite sheets.
	FOUR_WAY,   ## up/down/left/right.
	EIGHT_WAY,  ## full 8-way, ideal for an angled arena.
}

@export_group("Identity")
## Human-readable, e.g. "Naruto Uzumaki". Used in logs and the debug overlay.
@export var display_name: String = ""
## Stable id used by the clash director to recognise the special pair.
@export var character_id: String = ""

@export_group("Artwork")
## The sliced sprite sheet. Leave null to fall back to the dev stand-in visual.
@export var sprite_frames: SpriteFrames
@export var direction_mode: DirectionMode = DirectionMode.SIDE_ONLY
## With SIDE_ONLY / FOUR_WAY art, mirror the right-facing frames for left.
@export var flip_h_for_left: bool = true
## Per-character pivot correction, in pixels. Feet should sit on the origin so
## depth sorting and collision line up with the arena floor.
@export var pivot_offset: Vector2 = Vector2.ZERO
@export var scale_multiplier: float = 1.0

@export_group("Animation map")
## logical key (String) -> animation name inside sprite_frames (String).
## For FOUR_WAY / EIGHT_WAY art, add direction-suffixed entries as well, e.g.
##   "run" -> "run_right", "run_up" -> "run_up", "run_upright" -> "run_upright"
## The resolver prefers the suffixed entry and falls back to the base key.
@export var animation_map: Dictionary = {}

@export_group("Provenance")
## Where this art came from and under what terms. Fill this in — it is the only
## record of an asset's licence once it sits in the project folder.
@export_multiline var source_notes: String = ""


## Direction suffixes, indexed by the 8-way bucket the movement code produces.
const DIR_SUFFIX: PackedStringArray = [
	"right", "upright", "up", "upleft", "left", "downleft", "down", "downright",
]


## Resolves a logical key + facing to a concrete animation name in sprite_frames.
## Returns "" when the artwork does not cover it — callers must handle that and
## must NOT silently substitute another animation.
func resolve(logical_key: String, dir_bucket: int = -1) -> String:
	if sprite_frames == null:
		return ""

	# 1. Direction-specific entry, when the art claims directional coverage.
	if dir_bucket >= 0 and direction_mode != DirectionMode.SIDE_ONLY:
		var suffix: String = DIR_SUFFIX[dir_bucket % DIR_SUFFIX.size()]
		var keyed: String = "%s_%s" % [logical_key, suffix]
		if animation_map.has(keyed):
			var mapped_dir: String = str(animation_map[keyed])
			if sprite_frames.has_animation(mapped_dir):
				return mapped_dir

	# 2. Base entry.
	if animation_map.has(logical_key):
		var mapped: String = str(animation_map[logical_key])
		if sprite_frames.has_animation(mapped):
			return mapped

	# 3. Unmapped key that happens to exist verbatim in the sheet.
	if sprite_frames.has_animation(logical_key):
		return logical_key

	return ""


func has(logical_key: String, dir_bucket: int = -1) -> bool:
	return resolve(logical_key, dir_bucket) != ""


## Should the sprite be mirrored for this facing?
func wants_flip(dir_bucket: int) -> bool:
	if not flip_h_for_left:
		return false
	if direction_mode == DirectionMode.EIGHT_WAY:
		return false  # 8-way art supplies real left frames.
	# Buckets 3,4,5 = upleft, left, downleft.
	return dir_bucket >= 3 and dir_bucket <= 5


## Returns the subset of required_keys this artwork cannot satisfy.
## Used by the clash director to refuse to fake a sequence, and by the asset
## report to tell you exactly which frames still need authoring.
func missing_keys(required_keys: Array) -> PackedStringArray:
	var missing := PackedStringArray()
	for key in required_keys:
		if not has(str(key)):
			missing.append(str(key))
	return missing


## Every animation actually present in the supplied sheet.
func available_animations() -> PackedStringArray:
	if sprite_frames == null:
		return PackedStringArray()
	var names: PackedStringArray = sprite_frames.get_animation_names()
	return names


func is_placeholder() -> bool:
	return sprite_frames == null

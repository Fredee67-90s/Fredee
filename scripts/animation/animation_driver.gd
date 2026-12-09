class_name AnimationDriver
extends Node2D
## Owns everything about how a fighter LOOKS, and nothing about how it moves.
##
## Responsibilities:
##   * translate (logical key, facing) into a real animation on AnimatedSprite2D
##   * mirror / pivot / scale per the character's FighterSpriteSet
##   * scale playback speed to actual ground speed so feet don't slide
##   * fall back to an obviously-temporary dev stand-in when no art is assigned
##   * report, loudly and once, which logical keys the artwork is missing
##
## It never substitutes one animation for another. A missing key means the
## sprite keeps its previous frame and the gap is logged.

signal animation_finished(logical_key: String)
signal animation_missing(logical_key: String)

const DEV_PLACEHOLDER := preload("res://scripts/animation/dev_placeholder_visual.gd")

@export var sprite_set: FighterSpriteSet

var _sprite: AnimatedSprite2D
var _placeholder: Node2D
var _current_key: String = ""
var _current_dir: int = -1
var _reported_missing: Dictionary = {}
var _speed_scaling := true


func _ready() -> void:
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "AnimatedSprite2D"
	_sprite.centered = true
	add_child(_sprite)
	_sprite.animation_finished.connect(_on_sprite_animation_finished)
	# Children are ready before parents in Godot, so a parent Fighter has not
	# assigned its sprite set yet. Defer the first apply, otherwise every
	# character reports missing artwork it is about to be given.
	call_deferred("_apply_sprite_set")


func set_sprite_set(value: FighterSpriteSet) -> void:
	sprite_set = value
	_reported_missing.clear()
	_current_key = ""
	if is_inside_tree():
		_apply_sprite_set()


func _apply_sprite_set() -> void:
	var has_art: bool = sprite_set != null and sprite_set.sprite_frames != null
	if has_art:
		_sprite.sprite_frames = sprite_set.sprite_frames
		_sprite.offset = sprite_set.pivot_offset
		_sprite.scale = Vector2.ONE * sprite_set.scale_multiplier
		_sprite.visible = true
		_destroy_placeholder()
	else:
		_sprite.visible = false
		_ensure_placeholder()


# --- Dev stand-in -----------------------------------------------------------
# Not a character and not a stylistic choice: an abstract marker so movement
# can be tuned and verified before artwork exists. It disappears the instant a
# FighterSpriteSet with real SpriteFrames is assigned.

func _ensure_placeholder() -> void:
	if _placeholder != null:
		return
	_placeholder = DEV_PLACEHOLDER.new()
	_placeholder.name = "DevPlaceholderVisual"
	if sprite_set != null:
		_placeholder.tint = _placeholder_tint()
		_placeholder.label_text = sprite_set.display_name
	add_child(_placeholder)
	push_warning(
		"[AnimationDriver] %s has no SpriteFrames assigned — drawing the dev stand-in. "
		% _describe()
		+ "Assign artwork in the character's FighterSpriteSet (.tres) to replace it."
	)


func _placeholder_tint() -> Color:
	# Distinct, neutral dev colours per slot so the two bodies are tellable
	# apart while tuning movement. Nothing to do with final character design.
	match sprite_set.character_id:
		"naruto":
			return Color(0.95, 0.62, 0.18)
		"sasuke":
			return Color(0.38, 0.55, 0.85)
		_:
			return Color(0.75, 0.75, 0.78)


func _destroy_placeholder() -> void:
	if _placeholder != null:
		_placeholder.queue_free()
		_placeholder = null


# --- Playback ---------------------------------------------------------------

## Request a logical animation. Safe to call every frame; restarts only on change.
## Returns true when real artwork is playing for this key.
func play(logical_key: String, dir_bucket: int, loop_restart: bool = false) -> bool:
	if _placeholder != null:
		_placeholder.set_pose(logical_key, dir_bucket)
		return false

	if sprite_set == null:
		return false

	var anim_name: String = sprite_set.resolve(logical_key, dir_bucket)
	if anim_name.is_empty():
		_report_missing(logical_key)
		return false

	var dir_changed: bool = dir_bucket != _current_dir
	_sprite.flip_h = sprite_set.wants_flip(dir_bucket)

	if logical_key != _current_key or loop_restart or (dir_changed and _sprite.animation != anim_name):
		_sprite.animation = anim_name
		_sprite.frame = 0
		_sprite.play()

	_current_key = logical_key
	_current_dir = dir_bucket
	return true


## Ties playback rate to real ground speed so a run never reads as a fast walk
## and a slow walk never reads as skating.
func set_speed_scale(current_speed: float, nominal_speed: float) -> void:
	if not _speed_scaling or nominal_speed <= 0.0:
		return
	var ratio: float = clampf(current_speed / nominal_speed, 0.55, 1.6)
	if _placeholder != null:
		_placeholder.speed_ratio = ratio
		return
	_sprite.speed_scale = ratio


func reset_speed_scale() -> void:
	if _placeholder != null:
		_placeholder.speed_ratio = 1.0
	elif _sprite != null:
		_sprite.speed_scale = 1.0


func pause() -> void:
	if _sprite != null:
		_sprite.pause()


func resume() -> void:
	if _sprite != null:
		_sprite.play()


func current_key() -> String:
	return _current_key


func has_art_for(logical_key: String) -> bool:
	return sprite_set != null and sprite_set.has(logical_key)


## Keys from `required` that the artwork cannot supply.
func missing_from(required: Array) -> PackedStringArray:
	if sprite_set == null:
		return PackedStringArray(required)
	return sprite_set.missing_keys(required)


func _report_missing(logical_key: String) -> void:
	if _reported_missing.has(logical_key):
		return
	_reported_missing[logical_key] = true
	animation_missing.emit(logical_key)
	push_warning("[AnimationDriver] %s is missing animation '%s' — holding previous frame (not substituting)."
		% [_describe(), logical_key])


func _on_sprite_animation_finished() -> void:
	animation_finished.emit(_current_key)


func _describe() -> String:
	if sprite_set != null and not sprite_set.display_name.is_empty():
		return sprite_set.display_name
	return str(get_parent().name) if get_parent() != null else "fighter"

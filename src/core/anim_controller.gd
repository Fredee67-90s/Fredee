class_name AnimController
extends Node
##
## The animation brain. Everything else in the game asks for a *state*
## ("run", "reload", "dodge") and this decides which clip actually plays,
## how it blends out of the previous one, and when it hands control back.
##
## Design rules it enforces:
##   - a one-shot clip (reload, dodge, hurt) locks the controller until it
##     finishes or is explicitly cancelled,
##   - re-requesting the state already playing never restarts it, so a loop
##     cannot stutter when input is held,
##   - switching between two loops of the same length keeps the phase, so a
##     walk -> run transition does not snap the legs back to frame 0,
##   - every clip is drawn from one uniform, anchored canvas, so the
##     character never jumps, shakes or slides between frames,
##   - a state with no artwork falls back down a chain and is logged once,
##     never silently invented.
##

signal state_changed(from: String, to: String)
signal frame_event(event_name: String, frame: int)
signal oneshot_finished(state: String)
signal substitution_used(requested: String, used: String)

@export var sprite_path: NodePath
@export var manifest: String = ""
@export var autostart_state: String = "idle"
@export var verbose: bool = true

var library: AnimLibrary = null
var sprite: AnimatedSprite2D = null

var current_state: String = ""      ## what gameplay asked for
var current_clip: String = ""       ## what is actually on screen
var locked: bool = false            ## a one-shot is running
var speed_scale: float = 1.0 : set = _set_speed_scale

var _reported: Dictionary = {}
var _queued_state: String = ""
var _last_frame: int = -1


func _ready() -> void:
	if sprite == null and not sprite_path.is_empty():
		sprite = get_node_or_null(sprite_path) as AnimatedSprite2D
	if sprite == null:
		sprite = _find_sprite(get_parent())
	if manifest != "":
		load_manifest(manifest)


func _find_sprite(from: Node) -> AnimatedSprite2D:
	if from == null:
		return null
	for c in from.get_children():
		if c is AnimatedSprite2D:
			return c
	return null


## Load (or hot-reload) a manifest. Safe to call at runtime: the current
## state is re-resolved against the new library afterwards.
func load_manifest(path: String) -> void:
	manifest = path
	library = AnimLibrary.load_from(path)
	_apply_library()


## Use an already-built library (shared between several characters).
func use_library(lib: AnimLibrary) -> void:
	library = lib
	_apply_library()


func _apply_library() -> void:
	if library == null or sprite == null:
		return
	if verbose:
		print(library.report())
	# An empty SpriteFrames would make AnimatedSprite2D complain about an
	# unnamed animation. Leave the sprite untouched until there is artwork;
	# the caller substitutes placeholder frames in that case.
	if library.frames == null or library.frames.get_animation_names().is_empty():
		return
	sprite.sprite_frames = library.frames
	sprite.centered = true
	if not sprite.frame_changed.is_connected(_on_frame_changed):
		sprite.frame_changed.connect(_on_frame_changed)
	if not sprite.animation_finished.is_connected(_on_animation_finished):
		sprite.animation_finished.connect(_on_animation_finished)
	_reported.clear()
	var want := current_state if current_state != "" else autostart_state
	current_state = ""
	current_clip = ""
	locked = false
	play(want, true)


## True when this state has real artwork behind it (no substitution).
func has_state(state: String) -> bool:
	return library != null and library.has_anim(state)


## What the gameplay layer calls every frame. Ignored while a one-shot owns
## the sprite, unless `force` is set.
func play(state: String, force: bool = false) -> bool:
	if library == null or sprite == null:
		return false
	if locked and not force:
		_queued_state = state
		return false
	if state == current_state and not force:
		return true

	var clip := library.resolve(state)
	if clip == "":
		return false
	if clip != state:
		_report_substitution(state, clip)

	var prev_state := current_state
	var prev_clip := current_clip
	current_state = state
	_queued_state = ""

	if clip == prev_clip:
		# Same artwork, different gameplay state (e.g. walk -> walk_aim
		# both falling back to "walk"). Leave the playhead alone.
		state_changed.emit(prev_state, current_state)
		return true

	# Phase-preserving handover between two loops of equal length, so legs
	# do not snap back to frame 0 when walk becomes run.
	var keep_phase := false
	var phase := 0.0
	if prev_clip != "" and library.frames.has_animation(prev_clip):
		var a := library.frames.get_frame_count(prev_clip)
		var b := library.frames.get_frame_count(clip)
		if a > 0 and b > 0 and library.frames.get_animation_loop(prev_clip) \
				and library.frames.get_animation_loop(clip):
			phase = float(sprite.frame) / float(a)
			keep_phase = true

	current_clip = clip
	locked = not library.frames.get_animation_loop(clip)
	_last_frame = -1

	sprite.play(clip)
	if keep_phase:
		var n := library.frames.get_frame_count(clip)
		sprite.frame = clampi(int(phase * n), 0, maxi(0, n - 1))

	var m := library.anim_meta(clip)
	sprite.offset = m.get("offset", Vector2.ZERO)
	if m.get("flip_h", false):
		sprite.flip_h = not sprite.flip_h

	state_changed.emit(prev_state, current_state)
	return true


## Play a one-shot and lock until it ends (reload, dodge, hurt, execute).
func play_oneshot(state: String) -> bool:
	return play(state, true)


## Drop a one-shot lock early - e.g. cancelling a reload with a dodge.
func cancel_lock() -> void:
	locked = false


func is_playing_state(state: String) -> bool:
	return current_state == state


func current_frame() -> int:
	return sprite.frame if sprite else 0


func frame_count() -> int:
	if library == null or current_clip == "":
		return 0
	return library.frames.get_frame_count(current_clip)


## Length of a clip in seconds at the current speed scale, so gameplay can
## match a dodge's i-frames or a reload's timer to the artwork.
func clip_duration(state: String) -> float:
	if library == null:
		return 0.0
	var clip := library.resolve(state)
	if clip == "" or not library.frames.has_animation(clip):
		return 0.0
	var fps := library.frames.get_animation_speed(clip)
	if fps <= 0.0:
		return 0.0
	var total := 0.0
	for i in library.frames.get_frame_count(clip):
		total += library.frames.get_frame_duration(clip, i)
	return total / fps / maxf(0.01, speed_scale)


func set_facing(dir: int) -> void:
	if sprite and dir != 0:
		sprite.flip_h = dir < 0


func facing() -> int:
	return -1 if (sprite and sprite.flip_h) else 1


## Everything the gameplay layer could not find artwork for.
func missing_states() -> PackedStringArray:
	return library.missing if library else PackedStringArray()


func _set_speed_scale(v: float) -> void:
	speed_scale = maxf(0.0, v)
	if sprite:
		sprite.speed_scale = speed_scale


func _on_frame_changed() -> void:
	if sprite == null or library == null:
		return
	var f := sprite.frame
	if f == _last_frame:
		return
	_last_frame = f
	var events: Dictionary = library.anim_meta(current_clip).get("events", {})
	if events.has(f):
		frame_event.emit(String(events[f]), f)


func _on_animation_finished() -> void:
	if library == null or current_clip == "":
		return
	if library.frames.get_animation_loop(current_clip):
		return
	var finished := current_state
	locked = false
	oneshot_finished.emit(finished)
	if _queued_state != "" and _queued_state != finished:
		var q := _queued_state
		_queued_state = ""
		play(q)


func _report_substitution(requested: String, used: String) -> void:
	if _reported.has(requested):
		return
	_reported[requested] = true
	substitution_used.emit(requested, used)
	if verbose:
		push_warning("[AnimController] no artwork for \"%s\" - temporarily playing \"%s\". Supply a \"%s\" sheet and add it to %s."
			% [requested, used, requested, manifest])

class_name Fighter
extends CharacterBody2D
## Data-driven fighter body.  All animation names and tuning come from the
## character's own character.json, so two fighters never share a moveset by
## accident and a third can be added without touching this script.

signal state_changed(new_state: String)

enum S { IDLE, WALK, RUN, JUMP, FALL, LAND, DASH, AIR_DASH, GUARD }

const STATE_ANIM := {
	S.IDLE: "idle", S.WALK: "walk", S.RUN: "run",
	S.JUMP: "jump_rise", S.FALL: "jump_fall", S.LAND: "land",
	S.DASH: "dash", S.AIR_DASH: "air_dash", S.GUARD: "guard",
}

@export var character_name: String = "Naruto"
@export var input_prefix: String = "p1"
@export var start_facing: int = 1
## MOVEMENT: always turn the way you move.  OPPONENT: always square up to the
## other fighter.  HYBRID: turn the way you move, and square up once you stop.
@export_enum("MOVEMENT", "OPPONENT", "HYBRID") var facing_mode: int = 2

var lib: CharacterLibrary
var state: int = S.IDLE
var facing: int = 1
var opponent: Fighter = null

# tuning (filled from character.json)
var walk_speed := 90.0
var run_speed := 190.0
var accel := 1400.0
var decel := 2000.0
var air_accel := 700.0
var gravity := 1500.0
var max_fall := 620.0
var jump_velocity := -470.0
var double_jump_velocity := -420.0
var max_air_jumps := 1
var dash_speed := 420.0
var dash_time := 0.18
var air_dash_speed := 400.0
var air_dash_time := 0.16
var max_air_dashes := 1
var run_hold := 0.18          ## seconds of held direction before walking becomes running

var _sprite: AnimatedSprite2D
var _air_jumps := 0
var _air_dashes := 0
var _timer := 0.0
var _hold_time := 0.0
var _dash_dir := 1
var _was_on_floor := true
var _current_anim := ""


func _ready() -> void:
	_sprite = $Sprite
	facing = start_facing
	lib = CharacterLibrary.load_character(character_name)
	if lib.sprite_frames:
		_sprite.sprite_frames = lib.sprite_frames
	_load_tuning()
	_set_state(S.IDLE, true)


func _load_tuning() -> void:
	walk_speed = lib.move_cfg("walk_speed", walk_speed)
	run_speed = lib.move_cfg("run_speed", run_speed)
	accel = lib.move_cfg("accel", accel)
	decel = lib.move_cfg("decel", decel)
	air_accel = lib.move_cfg("air_accel", air_accel)
	gravity = lib.move_cfg("gravity", gravity)
	max_fall = lib.move_cfg("max_fall", max_fall)
	jump_velocity = lib.move_cfg("jump_velocity", jump_velocity)
	double_jump_velocity = lib.move_cfg("double_jump_velocity", double_jump_velocity)
	max_air_jumps = int(lib.move_cfg("max_air_jumps", max_air_jumps))
	dash_speed = lib.move_cfg("dash_speed", dash_speed)
	dash_time = lib.move_cfg("dash_time", dash_time)
	air_dash_speed = lib.move_cfg("air_dash_speed", air_dash_speed)
	air_dash_time = lib.move_cfg("air_dash_time", air_dash_time)
	max_air_dashes = int(lib.move_cfg("max_air_dashes", max_air_dashes))
	run_hold = lib.move_cfg("run_hold", run_hold)


# --------------------------------------------------------------------- input
func _axis() -> float:
	return Input.get_axis("%s_left" % input_prefix, "%s_right" % input_prefix)

func _pressed(action: String) -> bool:
	return Input.is_action_just_pressed("%s_%s" % [input_prefix, action])

func _held(action: String) -> bool:
	return Input.is_action_pressed("%s_%s" % [input_prefix, action])


# ------------------------------------------------------------------- physics
func _physics_process(delta: float) -> void:
	_update_facing()

	match state:
		S.DASH, S.AIR_DASH:
			_tick_dash(delta)
		S.LAND:
			_tick_land(delta)
		S.GUARD:
			_tick_guard(delta)
		_:
			_tick_free(delta)

	if state != S.DASH:
		velocity.y = minf(velocity.y + gravity * delta, max_fall)
	move_and_slide()

	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor:
		_land()
	elif not on_floor and _was_on_floor and state in [S.IDLE, S.WALK, S.RUN]:
		_set_state(S.FALL)
	_was_on_floor = on_floor


func _tick_free(delta: float) -> void:
	var dir := _axis()
	var on_floor := is_on_floor()

	if _pressed("guard") and on_floor:
		_set_state(S.GUARD)
		velocity.x = 0.0
		return

	if _pressed("dash"):
		_start_dash(dir)
		return

	if _pressed("jump"):
		if on_floor:
			velocity.y = jump_velocity
			_air_jumps = 0
			_air_dashes = 0
			_set_state(S.JUMP)
		elif _air_jumps < max_air_jumps:
			_air_jumps += 1
			velocity.y = double_jump_velocity
			_set_state(S.JUMP, true)
		return

	# horizontal movement with acceleration / deceleration
	if is_zero_approx(dir):
		_hold_time = 0.0
		velocity.x = move_toward(velocity.x, 0.0, decel * delta)
	else:
		_hold_time += delta
		var target := walk_speed if _hold_time < run_hold else run_speed
		var a := accel if on_floor else air_accel
		velocity.x = move_toward(velocity.x, dir * target, a * delta)

	if not on_floor:
		_set_state(S.JUMP if velocity.y < 0.0 else S.FALL)
	elif is_zero_approx(dir) and absf(velocity.x) < 8.0:
		_set_state(S.IDLE)
	elif _hold_time >= run_hold and lib.has_state("run"):
		_set_state(S.RUN)
	else:
		_set_state(S.WALK if lib.has_state("walk") else S.RUN)


func _start_dash(dir: float) -> void:
	_dash_dir = int(signf(dir)) if not is_zero_approx(dir) else facing
	if is_on_floor():
		_timer = dash_time
		velocity.x = _dash_dir * dash_speed
		velocity.y = 0.0
		_set_state(S.DASH, true)
	elif _air_dashes < max_air_dashes:
		_air_dashes += 1
		_timer = air_dash_time
		velocity.x = _dash_dir * air_dash_speed
		velocity.y = 0.0
		_set_state(S.AIR_DASH, true)


func _tick_dash(delta: float) -> void:
	_timer -= delta
	velocity.x = _dash_dir * (dash_speed if state == S.DASH else air_dash_speed)
	if state == S.DASH:
		velocity.y = 0.0
	if _timer <= 0.0:
		velocity.x *= 0.35
		_set_state(S.IDLE if is_on_floor() else S.FALL)


func _tick_land(delta: float) -> void:
	_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, decel * delta)
	if _timer <= 0.0:
		_set_state(S.IDLE)


func _tick_guard(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, decel * delta)
	if not _held("guard"):
		_set_state(S.IDLE)


func _land() -> void:
	_air_jumps = 0
	_air_dashes = 0
	_hold_time = 0.0
	if lib.has_state("land"):
		_timer = lib.move_cfg("land_recovery", 0.10)
		_set_state(S.LAND, true)
	else:
		_set_state(S.IDLE)


# ------------------------------------------------------------------- visuals
func _update_facing() -> void:
	var want := facing
	var dir := _axis()

	match facing_mode:
		0:  # MOVEMENT - the sprite always turns the way the fighter travels
			if not is_zero_approx(dir):
				want = int(signf(dir))
			elif state in [S.DASH, S.AIR_DASH]:
				want = _dash_dir
		1:  # OPPONENT - classic fighting-game squaring up
			if opponent != null:
				want = 1 if opponent.global_position.x >= global_position.x else -1
		_:  # HYBRID - turn while moving, square up when standing
			if state in [S.DASH, S.AIR_DASH]:
				want = _dash_dir
			elif not is_zero_approx(dir):
				want = int(signf(dir))
			elif state in [S.IDLE, S.GUARD, S.LAND] and opponent != null:
				want = 1 if opponent.global_position.x >= global_position.x else -1

	facing = want
	_sprite.flip_h = facing < 0


func _set_state(new_state: int, restart := false) -> void:
	if state == new_state and not restart:
		return
	state = new_state
	var anim: String = STATE_ANIM[new_state]
	if not lib.has_state(anim):
		anim = _fallback_for(new_state)
	if anim == "":
		return
	if anim != _current_anim or restart:
		_current_anim = anim
		_sprite.play(anim)
		_apply_offset(anim)
	state_changed.emit(anim)


func _fallback_for(new_state: int) -> String:
	## Only ever falls back onto an animation the character really has.
	match new_state:
		S.WALK: return "run" if lib.has_state("run") else "idle"
		S.RUN: return "walk" if lib.has_state("walk") else "idle"
		S.JUMP, S.FALL: return "jump" if lib.has_state("jump") else "idle"
		S.LAND: return "idle"
		S.AIR_DASH: return "dash" if lib.has_state("dash") else "jump"
		_: return "idle"


func _apply_offset(anim: String) -> void:
	## Feet sit on this node's origin, whatever canvas the animation uses.
	var tex := lib.sprite_frames.get_frame_texture(anim, 0)
	if tex == null:
		return
	var size := tex.get_size()
	var below_floor: int = lib.ground_offsets.get(anim, 2)
	_sprite.centered = false
	_sprite.offset = Vector2(-size.x * 0.5, -(size.y - below_floor))


func state_name() -> String:
	return _current_anim

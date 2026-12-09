class_name Fighter
extends CharacterBody2D
## One playable body. Owns movement physics and delegates everything else:
## intent to an InputSource, appearance to an AnimationDriver, behaviour to a
## FighterStateMachine. Nothing in here knows that Naruto or Sasuke exist.
##
## Arena perspective: this is a 3/4 angled arena, not a platformer. Movement is
## free 8-way on a ground plane whose vertical axis is foreshortened by
## perspective_y_scale, so walking "into" the screen covers less screen distance
## than walking across it. Depth is resolved by Y-sorting the parent node.

signal state_changed(previous: String, current: String)
signal clash_lock_changed(locked: bool)

@export var sprite_set: FighterSpriteSet
@export var movement_profile: MovementProfile
## Screen-space foreshortening of the depth axis. Set by the arena so every
## fighter shares one perspective. 1.0 = top-down, lower = more angled.
@export var perspective_y_scale: float = 0.62

@onready var animation_driver: AnimationDriver = $AnimationDriver
@onready var state_machine: FighterStateMachine = $StateMachine

var input_source: InputSource
## All attached sources; the first ENABLED one wins, so a fighter can carry both
## a keyboard source and an AI source and switch between them at runtime.
var input_sources: Array[InputSource] = []
## Raw intent this frame, already perspective-corrected.
var move_input: Vector2 = Vector2.ZERO
var wants_sprint: bool = false
## Continuous facing angle (radians, screen space), smoothed.
var facing_angle: float = 0.0
## Movement is suspended while a scripted sequence (the clash) drives the body.
var clash_locked: bool = false
var knockback_velocity: Vector2 = Vector2.ZERO

var _previous_distance_cache: float = 0.0


func _ready() -> void:
	add_to_group("fighters")
	if movement_profile == null:
		movement_profile = MovementProfile.new()
		push_warning("[Fighter] %s has no MovementProfile — using defaults." % name)
	animation_driver.sprite_set = sprite_set
	animation_driver.set_sprite_set(sprite_set)
	input_source = _find_input_source()
	state_machine.setup(self)
	# Face inward by default so the two fighters start looking at each other.
	facing_angle = 0.0


func _find_input_source() -> InputSource:
	input_sources.clear()
	for child in get_children():
		if child is InputSource:
			input_sources.append(child)
	if input_sources.is_empty():
		var fallback := InputSource.new()
		add_child(fallback)
		input_sources.append(fallback)
	return _active_input_source()


func _active_input_source() -> InputSource:
	for src in input_sources:
		if src.get("enabled") == true:
			return src
	return input_sources[0] if not input_sources.is_empty() else null


## Swap control between the attached sources, e.g. keyboard <-> AI for testing.
func set_input_mode(use_ai: bool) -> void:
	for src in input_sources:
		if src is AIInputSource:
			src.enabled = use_ai
		elif src is KeyboardInputSource:
			src.enabled = not use_ai
	input_source = _active_input_source()


func _physics_process(delta: float) -> void:
	_gather_input()
	state_machine.physics_update(delta)
	move_and_slide()


func _gather_input() -> void:
	if clash_locked or input_source == null:
		move_input = Vector2.ZERO
		wants_sprint = false
		return
	input_source = _active_input_source()
	if input_source == null:
		move_input = Vector2.ZERO
		wants_sprint = false
		return
	var raw := input_source.get_move_vector()
	if raw.length() > 1.0:
		raw = raw.normalized()
	move_input = raw
	wants_sprint = input_source.is_sprinting()


# --- Movement helpers used by the states ------------------------------------

## Converts intent into a screen-space target velocity, applying the arena's
## depth foreshortening so diagonal movement looks correct in perspective.
func target_velocity_for(speed: float) -> Vector2:
	if move_input == Vector2.ZERO:
		return Vector2.ZERO
	var dir := move_input.normalized()
	return Vector2(dir.x * speed, dir.y * speed * perspective_y_scale)


func apply_movement(delta: float, speed: float, acceleration: float) -> void:
	var target := target_velocity_for(speed)
	var accel := acceleration
	if target != Vector2.ZERO and velocity.dot(target) < 0.0:
		# Reversing: brake harder so the turn is legible instead of a long arc.
		accel = movement_profile.turn_deceleration
	velocity = velocity.move_toward(target, accel * delta)


func apply_braking(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, movement_profile.deceleration * delta)


## Smoothly rotates visual facing toward movement. Never snaps, so turning does
## not pop, and never updates while stationary so the fighter holds its facing.
func update_facing(delta: float) -> void:
	if move_input == Vector2.ZERO:
		return
	# Undo perspective so facing is computed in arena space, not squashed space.
	var arena_dir := Vector2(move_input.x, move_input.y)
	var desired := arena_dir.angle()
	facing_angle = _rotate_toward_angle(
		facing_angle, desired, movement_profile.facing_turn_rate * delta
	)


func _rotate_toward_angle(from: float, to: float, max_step: float) -> float:
	var diff := wrapf(to - from, -PI, PI)
	if absf(diff) <= max_step:
		return to
	return from + signf(diff) * max_step


## Current facing as one of 8 buckets, matching FighterSpriteSet.DIR_SUFFIX
## (0 = right, 2 = up, 4 = left, 6 = down).
func facing_bucket() -> int:
	var normalized := wrapf(facing_angle, 0.0, TAU)
	# Screen Y grows downward; negate so bucket 2 is visually "up".
	var a := wrapf(-normalized, 0.0, TAU)
	return int(round(a / (TAU / 8.0))) % 8


## Ground speed with perspective removed, so a fighter moving vertically is not
## wrongly judged "slow" by the clash detector.
func arena_speed() -> float:
	return arena_velocity().length()


func arena_velocity() -> Vector2:
	var y_scale: float = maxf(perspective_y_scale, 0.001)
	return Vector2(velocity.x, velocity.y / y_scale)


func arena_position() -> Vector2:
	var y_scale: float = maxf(perspective_y_scale, 0.001)
	return Vector2(global_position.x, global_position.y / y_scale)


func is_running() -> bool:
	return state_machine.current_state_name() == "run"


func is_moving() -> bool:
	return velocity.length() > movement_profile.idle_speed_threshold


# --- Scripted-sequence control (used by ClashSequence) ----------------------

func set_clash_locked(locked: bool) -> void:
	clash_locked = locked
	if locked:
		move_input = Vector2.ZERO
		wants_sprint = false
		velocity = Vector2.ZERO
	clash_lock_changed.emit(locked)


## Turn to face a world point immediately — used to square the fighters up at
## the moment of contact.
func face_point(point: Vector2) -> void:
	var delta_pos := point - global_position
	var y_scale: float = maxf(perspective_y_scale, 0.001)
	facing_angle = Vector2(delta_pos.x, delta_pos.y / y_scale).angle()


func play_animation(logical_key: String, restart: bool = false) -> bool:
	return animation_driver.play(logical_key, facing_bucket(), restart)


func launch_knockback(direction: Vector2, speed_override: float = -1.0) -> void:
	var speed: float = movement_profile.knockback_speed if speed_override < 0.0 else speed_override
	var dir := direction.normalized()
	knockback_velocity = Vector2(dir.x * speed, dir.y * speed * perspective_y_scale)
	state_machine.transition_to("knockback")


func describe_state() -> String:
	return state_machine.current_state_name()

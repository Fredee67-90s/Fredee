class_name MovementController
extends Node
## Ground and air locomotion for a ninja.
##
## Owns the velocity of the CharacterBody3D it is attached to. Reads intent from
## a PlayerInput node and the camera basis, never from Input directly, so the
## same controller can later be driven by a network peer.
##
## Speed ladder is tuned to the stride length actually baked into the KayKit
## animation clips (walk 0.78 m/s, run 3.33 m/s measured by forward kinematics),
## so the feet do not slide. See documentation/ASSET_REGISTER.md.

signal state_changed(new_state: int)
signal jumped(jump_index: int)   ## 0 = ground jump, 1 = double jump
signal landed(fall_speed: float)

enum State { IDLE, WALK, RUN, JUMP, FALL, LAND }

## --- Speed ladder (metres / second) --------------------------------------
## Two tiers, matching the reference: the tutorial's control bar never shows a
## sprint button, so speed comes from stick pressure alone. Both values sit on
## the clips' natural stride speeds and the blend space interpolates between
## them, so every speed in this range is stride-matched and the feet stay put.
@export var walk_speed: float = 1.78
@export var run_speed: float = 7.59

## --- Acceleration --------------------------------------------------------
@export var ground_acceleration: float = 22.0
@export var ground_deceleration: float = 26.0
## Air control is deliberately generous: Shinobi Striker lets you steer freely
## through a jump, which is what makes rooftop traversal readable.
@export var air_acceleration: float = 14.0
@export var air_deceleration: float = 6.0

## --- Jump ----------------------------------------------------------------
## Scaled with the character: a 1.74 m ninja needs more than the chibi rig did.
@export var gravity: float = 24.0
## Peak height = v^2 / (2g). 10.5 m/s at g=22 gives a ~2.5 m jump, ~0.95 s hang.
@export var jump_velocity: float = 12.0
@export var double_jump_velocity: float = 10.4
@export var max_fall_speed: float = 32.0
## Keeps a jump available for a moment after walking off a ledge.
@export var coyote_time: float = 0.12
## Cuts the jump short when the button is released early, for variable height.
@export var jump_cut_multiplier: float = 0.45

## --- Turning -------------------------------------------------------------
## Radians per second the visual root turns toward the movement direction.
@export var turn_speed: float = 14.0
## Below this speed the character keeps its current facing instead of snapping.
@export var turn_speed_threshold: float = 0.15

var state: State = State.IDLE:
	set(value):
		if state != value:
			state = value
			state_changed.emit(state)

## Horizontal speed this frame, in m/s. Read by the animator.
var planar_speed: float = 0.0
## True while the ninja still has its mid-air jump.
var can_double_jump: bool = false
var jumps_used: int = 0

var _body: CharacterBody3D
var _input: PlayerInput
var _visual_root: Node3D
var _camera_basis_provider: Node3D

var _coyote_timer: float = 0.0
var _was_on_floor: bool = true
var _peak_fall_speed: float = 0.0
## Set on take-off, cleared on release, used for variable jump height.
var _jump_held: bool = false

## Facing the visual root is turning toward, in radians (Y rotation).
var _target_yaw: float = 0.0


func setup(body: CharacterBody3D, input: PlayerInput, visual_root: Node3D, camera_basis_provider: Node3D) -> void:
	_body = body
	_input = input
	_visual_root = visual_root
	_camera_basis_provider = camera_basis_provider
	_target_yaw = visual_root.rotation.y


func physics_tick(delta: float) -> void:
	if _body == null or _input == null:
		return

	var on_floor := _body.is_on_floor()

	_update_coyote(on_floor, delta)
	var wish_dir := _wish_direction()
	_apply_jump(on_floor)
	_apply_horizontal(wish_dir, delta, on_floor)
	_apply_gravity(delta, on_floor)

	_body.move_and_slide()

	planar_speed = Vector2(_body.velocity.x, _body.velocity.z).length()
	_update_facing(wish_dir, delta)
	_update_state(on_floor)
	_detect_landing(on_floor)

	_was_on_floor = on_floor


## Converts the stick into a world-space direction on the camera's horizontal plane.
func _wish_direction() -> Vector3:
	var axis := _input.move_axis
	if axis.length() < 0.01:
		return Vector3.ZERO

	var cam_basis := _camera_basis_provider.global_transform.basis if _camera_basis_provider else Basis.IDENTITY
	var forward := -cam_basis.z
	var right := cam_basis.x
	forward.y = 0.0
	right.y = 0.0
	# Degenerate only if the camera looks straight down, which the pitch clamp prevents.
	if forward.length_squared() < 0.0001:
		forward = Vector3.FORWARD
	if right.length_squared() < 0.0001:
		right = Vector3.RIGHT
	forward = forward.normalized()
	right = right.normalized()

	var dir := right * axis.x + forward * axis.y
	return dir.limit_length(1.0)


func _update_coyote(on_floor: bool, delta: float) -> void:
	if on_floor:
		_coyote_timer = coyote_time
		jumps_used = 0
		can_double_jump = true
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)


func _apply_jump(on_floor: bool) -> void:
	# Variable jump height: releasing the button while still rising cuts the
	# arc, so a tap is a short hop and a hold is the full 2.5 m ninja jump.
	if _jump_held and not _input.jump_held and _body.velocity.y > 0.0:
		_body.velocity.y *= jump_cut_multiplier
		_jump_held = false

	if not _input.consume_jump():
		return

	var grounded_enough := on_floor or _coyote_timer > 0.0
	if grounded_enough and jumps_used == 0:
		_body.velocity.y = jump_velocity
		jumps_used = 1
		_coyote_timer = 0.0
		_jump_held = true
		jumped.emit(0)
	elif can_double_jump and jumps_used < 2:
		_body.velocity.y = double_jump_velocity
		jumps_used = 2
		can_double_jump = false
		_jump_held = true
		jumped.emit(1)


func _target_speed() -> float:
	var axis_len := _input.move_magnitude()
	if axis_len < 0.01:
		return 0.0
	# Partial stick deflection walks, full deflection runs.
	if axis_len < 0.6:
		return lerpf(0.0, walk_speed, inverse_lerp(0.0, 0.6, axis_len))
	return lerpf(walk_speed, run_speed, inverse_lerp(0.6, 1.0, axis_len))


func _apply_horizontal(wish_dir: Vector3, delta: float, on_floor: bool) -> void:
	var target := wish_dir * _target_speed()
	var current := Vector3(_body.velocity.x, 0.0, _body.velocity.z)

	var accel: float
	if wish_dir.length() > 0.01:
		accel = ground_acceleration if on_floor else air_acceleration
	else:
		accel = ground_deceleration if on_floor else air_deceleration

	var next := current.move_toward(target, accel * delta)
	_body.velocity.x = next.x
	_body.velocity.z = next.z


func _apply_gravity(delta: float, on_floor: bool) -> void:
	if on_floor and _body.velocity.y <= 0.0:
		# Small downward bias keeps the body glued to slopes and stops the
		# one-frame "hover" that makes landings look floaty.
		_body.velocity.y = -2.0
		return
	_body.velocity.y = maxf(_body.velocity.y - gravity * delta, -max_fall_speed)
	_peak_fall_speed = minf(_peak_fall_speed, _body.velocity.y)


func _update_facing(wish_dir: Vector3, delta: float) -> void:
	if _visual_root == null:
		return
	if wish_dir.length() > 0.01 and planar_speed > turn_speed_threshold:
		_target_yaw = atan2(wish_dir.x, wish_dir.z)
	var current := _visual_root.rotation.y
	_visual_root.rotation.y = rotate_toward(current, _target_yaw, turn_speed * delta)


func _update_state(on_floor: bool) -> void:
	if not on_floor:
		state = State.JUMP if _body.velocity.y > 0.5 else State.FALL
		return
	if state == State.LAND:
		return
	if planar_speed < 0.12:
		state = State.IDLE
	elif planar_speed > walk_speed * 1.15:
		state = State.RUN
	else:
		state = State.WALK


func _detect_landing(on_floor: bool) -> void:
	if not on_floor:
		return
	if not _was_on_floor:
		landed.emit(absf(_peak_fall_speed))
		_jump_held = false
	_peak_fall_speed = 0.0

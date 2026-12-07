extends CharacterBody3D
class_name PlayerController

## Movement controller for the Fredee vertical slice.
##
## Scope is movement only: walk, run, naruto run, jump, double jump.
## Everything in section 3 of docs/movement_spec.md is an exported value so it
## can be tuned in the inspector while the game is running.
##
## Design rules this file follows, from section 4 of the spec:
##   * explicit state machine, single enum, one function per state
##   * movement is camera-relative
##   * the model's visual yaw lives on a separate node from the physics body
##   * coyote time and jump buffering are required, not polish

# ---------------------------------------------------------------------------
# State
# ---------------------------------------------------------------------------

enum State {
	IDLE,
	WALK,
	RUN,
	NARUTO_RUN,
	JUMP,
	DOUBLE_JUMP,
}

const STATE_NAMES := {
	State.IDLE: "IDLE",
	State.WALK: "WALK",
	State.RUN: "RUN",
	State.NARUTO_RUN: "NARUTO_RUN",
	State.JUMP: "JUMP",
	State.DOUBLE_JUMP: "DOUBLE_JUMP",
}

# ---------------------------------------------------------------------------
# Tuning — section 3. Every one of these is live-editable while running.
# ---------------------------------------------------------------------------

@export_group("Gravity")
## Downward acceleration while rising. Spec start: 22.0 m/s².
@export var gravity: float = 22.0
## Gravity multiplier while descending. Above 1.0 makes the fall quicker than
## the rise, which is half of "rise and fall are clearly separate beats".
@export var fall_gravity_scale: float = 1.35
## Gravity multiplier near the top of the arc. Below 1.0 buys the apex float.
@export var apex_gravity_scale: float = 0.55
## |vertical velocity| under which the apex float applies.
@export var apex_hang_threshold: float = 2.2
## Terminal speed, so a long drop does not become uncontrollable.
@export var max_fall_speed: float = 40.0

@export_group("Speeds")
## Spec start: 2.5 m/s.
@export var walk_speed: float = 2.5
## Spec start: 9.0 m/s.
@export var run_speed: float = 9.0
## Spec start: 14.0 m/s.
@export var naruto_run_speed: float = 14.0

@export_group("Acceleration")
## Spec start: 60.0 m/s². run_speed / this = 0.15s to top speed, which is the
## "under a fifth of a second" the spec asks for. There is deliberately no
## acceleration curve — this is a straight ramp, not an ease.
@export var ground_acceleration: float = 60.0
## Spec start: 45.0 m/s². He plants and stops; this is not a friction slide.
@export var ground_deceleration: float = 45.0
## Spec start: 0.35. Multiplies both ground accel and ground decel in the air.
@export var air_control_factor: float = 0.35

@export_group("Jump")
## Spec start: 2.8 m. Velocity is derived, not entered, so height stays
## meaningful when gravity is tuned.
@export var jump_height: float = 2.8
## Spec start: 2.0 m. Deliberately lower than the first jump.
@export var double_jump_height: float = 2.0
## Releasing jump early scales the remaining rise by this. 0.35 gives roughly
## the one-third-of-a-second short hop the spec asks for.
@export_range(0.0, 1.0) var jump_cut_multiplier: float = 0.35
## Spec start: 0.12 s.
@export var coyote_time: float = 0.12
## Spec start: 0.15 s.
@export var jump_buffer_time: float = 0.15
## How long the full flip takes, wall-clock. The double_jump clip is authored
## at 24 frames and time-scaled to fit this, so the 360° is finished at
## 0.75 × this value and the player never lands mid-spin.
@export var double_jump_flip_duration: float = 0.5
## Air jumps granted per airborne period. The spec says one. Do not allow a third.
@export var max_air_jumps: int = 1
## Shortest time the jump cut will not touch, in seconds.
##
## Variable jump height works by multiplying upward velocity by
## jump_cut_multiplier the moment the button comes up. With no floor on it, a
## one-frame tap was cut almost immediately: 0.28s of air and a 26cm hop. That
## is short enough that a quick tap-tap puts the second press on the ground, so
## it starts a new jump and the double jump looks broken. Holding the cut off
## for the first fraction of a second guarantees a hop worth having, and with
## it a window the second press can land in.
@export var min_jump_time: float = 0.10
## A floor contact tilted more than this is treated as a corner, not ground.
@export var ledge_normal_tolerance: float = 25.0
@export var ledge_nudge_speed: float = 2.5

@export_group("Turning")
## Spec start: 12 rad/s. Visual yaw of the model in walk and run.
@export var turn_speed_ground: float = 12.0
## Spec start: 5 rad/s. The heavier turn is what makes naruto run feel committed.
@export var turn_speed_naruto: float = 5.0
## Visual yaw while airborne.
@export var turn_speed_air: float = 8.0
## Naruto run also rate-limits the *movement* direction, not just the model.
## This is the "you commit to a direction and the turn costs you" half.
@export var naruto_direction_turn_speed: float = 5.0
## Speed retained when fighting a 180° turn in naruto run. 1.0 disables the cost.
@export_range(0.0, 1.0) var naruto_turn_speed_cost: float = 0.45

@export_group("Input")
## Analog magnitude at or below this walks; above it runs. Spec: 0.5.
@export_range(0.0, 1.0) var walk_run_threshold: float = 0.5
## Stick magnitude under this reads as no input at all.
@export_range(0.0, 1.0) var input_deadzone: float = 0.15

@export_group("Dust")
## Footfall puffs start at or above this speed. Spec: "at run speed or above".
@export var dust_min_speed: float = 8.5
## Fallback stride length, used only if the animation tree cannot report phase.
@export var footfall_fallback_stride: float = 1.9

@export_group("Animation")
## Landing holds the jump_land clip for at least this long before blending back
## to locomotion. The clip's impact beat is frames 1–4 (0.167s at 24fps), so
## this must not drop below that — the spec says do not shorten the landing.
@export var land_anim_hold: float = 0.2

@export_group("Wiring")
@export var model_pivot_path: NodePath = ^"ModelPivot"
@export var animation_tree_path: NodePath = ^"AnimationTree"
@export var dust_path: NodePath = ^"Dust"
@export var camera_rig_path: NodePath

# ---------------------------------------------------------------------------
# Runtime
# ---------------------------------------------------------------------------

var state: State = State.IDLE

var _model_pivot: Node3D
var _anim: PlayerAnimator
var _dust: PlayerDust
var _camera_rig: Node3D

## Horizontal direction the character is actually committed to, in world space.
## Kept separate from the raw input so naruto run can rate-limit it.
var _move_dir: Vector3 = Vector3.FORWARD
var _facing_yaw: float = 0.0

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _air_jumps_remaining: int = 1
var _time_since_jump: float = 0.0
var _flip_timer: float = 0.0
var _land_timer: float = 0.0
var _jump_released: bool = true
var _was_on_floor: bool = true
var _distance_since_footfall: float = 0.0
var _last_anim_phase: float = 0.0

## Set by the mobile controls. Length is the analog magnitude.
var touch_move: Vector2 = Vector2.ZERO
var touch_naruto_held: bool = false
var _touch_jump_buffered: bool = false


func _ready() -> void:
	_model_pivot = get_node_or_null(model_pivot_path) as Node3D
	_anim = get_node_or_null(animation_tree_path) as PlayerAnimator
	_dust = get_node_or_null(dust_path) as PlayerDust
	if camera_rig_path != NodePath():
		_camera_rig = get_node_or_null(camera_rig_path) as Node3D
	if _model_pivot:
		_facing_yaw = _model_pivot.rotation.y
	_air_jumps_remaining = max_air_jumps


func _physics_process(delta: float) -> void:
	_tick_timers(delta)
	var input := _read_input()

	match state:
		State.IDLE:
			_state_idle(delta, input)
		State.WALK:
			_state_walk(delta, input)
		State.RUN:
			_state_run(delta, input)
		State.NARUTO_RUN:
			_state_naruto_run(delta, input)
		State.JUMP:
			_state_jump(delta, input)
		State.DOUBLE_JUMP:
			_state_double_jump(delta, input)

	move_and_slide()
	_post_move(delta)
	_update_model_yaw(delta)
	if _anim:
		_anim.update(self, delta)


# ---------------------------------------------------------------------------
# Input
# ---------------------------------------------------------------------------

## Camera-relative movement intent plus the two modal buttons.
class MoveInput:
	var dir: Vector3 = Vector3.ZERO   ## unit world direction, or zero
	var magnitude: float = 0.0        ## 0..1 analog magnitude
	var wants_naruto: bool = false
	var jump_pressed: bool = false
	var jump_held: bool = false


func _read_input() -> MoveInput:
	var out := MoveInput.new()

	var stick := touch_move
	if stick.length() < input_deadzone:
		var kb := Input.get_vector(
			&"move_left", &"move_right", &"move_forward", &"move_back"
		)
		if kb.length() > input_deadzone:
			# A keyboard is binary, so it always reads as full magnitude. The
			# walk modifier is what a stick gets for free from its magnitude.
			stick = kb.normalized() * (0.4 if Input.is_action_pressed(&"walk_modifier") else 1.0)

	out.magnitude = clampf(stick.length(), 0.0, 1.0)
	if out.magnitude > input_deadzone:
		out.dir = _camera_relative(stick)
	else:
		out.magnitude = 0.0

	out.wants_naruto = touch_naruto_held or Input.is_action_pressed(&"naruto_run")
	out.jump_pressed = _touch_jump_buffered or Input.is_action_just_pressed(&"jump")
	out.jump_held = Input.is_action_pressed(&"jump") or _touch_jump_held()
	_touch_jump_buffered = false

	if out.jump_pressed:
		_jump_buffer_timer = jump_buffer_time
		_jump_released = false
	if not out.jump_held:
		_jump_released = true

	return out


## Turns a 2D stick vector into a world direction on the camera's yaw plane.
func _camera_relative(stick: Vector2) -> Vector3:
	var basis_yaw := 0.0
	if _camera_rig and _camera_rig.has_method(&"get_yaw"):
		basis_yaw = _camera_rig.call(&"get_yaw")
	elif _camera_rig:
		basis_yaw = _camera_rig.global_rotation.y

	var forward := Vector3(sin(basis_yaw), 0.0, cos(basis_yaw)) * -1.0
	var right := Vector3(cos(basis_yaw), 0.0, -sin(basis_yaw))
	var dir := right * stick.x + forward * -stick.y
	dir.y = 0.0
	return dir.normalized() if dir.length() > 0.0001 else Vector3.ZERO


var _touch_jump_down: bool = false
func _touch_jump_held() -> bool:
	return _touch_jump_down


## Called by the mobile jump button. Register on press, not release.
func touch_jump_pressed() -> void:
	_touch_jump_buffered = true
	_touch_jump_down = true


func touch_jump_released() -> void:
	_touch_jump_down = false


# ---------------------------------------------------------------------------
# States — one function each, per section 4.
# ---------------------------------------------------------------------------

func _state_idle(delta: float, input: MoveInput) -> void:
	_apply_ground_gravity()
	_decelerate(delta, ground_deceleration)
	if _try_leave_ground(input):
		return
	if input.magnitude > 0.0:
		state = State.NARUTO_RUN if input.wants_naruto else (
			State.WALK if input.magnitude <= walk_run_threshold else State.RUN
		)


func _state_walk(delta: float, input: MoveInput) -> void:
	_apply_ground_gravity()
	if _try_leave_ground(input):
		return
	if input.magnitude == 0.0:
		state = State.IDLE
		_decelerate(delta, ground_deceleration)
		return
	if input.wants_naruto:
		state = State.NARUTO_RUN
		return
	if input.magnitude > walk_run_threshold:
		state = State.RUN
		return
	_move_dir = input.dir
	_accelerate_to(delta, input.dir * walk_speed, ground_acceleration)


func _state_run(delta: float, input: MoveInput) -> void:
	_apply_ground_gravity()
	if _try_leave_ground(input):
		return
	if input.magnitude == 0.0:
		state = State.IDLE
		_decelerate(delta, ground_deceleration)
		return
	if input.wants_naruto:
		state = State.NARUTO_RUN
		return
	if input.magnitude <= walk_run_threshold:
		state = State.WALK
		return
	_move_dir = input.dir
	_accelerate_to(delta, input.dir * run_speed, ground_acceleration)


## The signature state. Different mode, different cost: the movement direction
## itself is rate-limited and fighting the turn takes speed off you.
func _state_naruto_run(delta: float, input: MoveInput) -> void:
	_apply_ground_gravity()
	if _try_leave_ground(input):
		return
	if not input.wants_naruto or input.magnitude == 0.0:
		state = State.IDLE if input.magnitude == 0.0 else (
			State.WALK if input.magnitude <= walk_run_threshold else State.RUN
		)
		if input.magnitude == 0.0:
			_decelerate(delta, ground_deceleration)
		return

	var turn_cost := _steer_committed(delta, input.dir, naruto_direction_turn_speed)
	_move_dir = _move_dir.normalized()
	_accelerate_to(delta, _move_dir * naruto_run_speed * turn_cost, ground_acceleration)


## Covers the whole airborne period of the first jump: rise, apex, fall.
func _state_jump(delta: float, input: MoveInput) -> void:
	_apply_air_gravity(delta, input)
	_air_move(delta, input)
	if input.jump_pressed and _air_jumps_remaining > 0:
		_do_double_jump()
		return
	_land_if_grounded(input)


## The flip. Direction is locked for its duration — confirmed with Ferdinand as
## a front flip with no mid-flip steering.
func _state_double_jump(delta: float, input: MoveInput) -> void:
	_flip_timer = maxf(_flip_timer - delta, 0.0)
	_apply_air_gravity(delta, input)
	# No air control while committed to the flip; momentum carries.
	if _flip_timer <= 0.0:
		state = State.JUMP
	_land_if_grounded(input)


# ---------------------------------------------------------------------------
# Shared movement helpers
# ---------------------------------------------------------------------------

func _accelerate_to(delta: float, target: Vector3, accel: float) -> void:
	var h := Vector3(velocity.x, 0.0, velocity.z)
	h = h.move_toward(target, accel * delta)
	velocity.x = h.x
	velocity.z = h.z


func _decelerate(delta: float, decel: float) -> void:
	_accelerate_to(delta, Vector3.ZERO, decel)


## Rotates _move_dir toward `wanted` at `rate` rad/s and returns a 0..1 speed
## multiplier that dips while the turn is being fought.
func _steer_committed(delta: float, wanted: Vector3, rate: float) -> float:
	if wanted.length() < 0.0001:
		return 1.0
	if _move_dir.length() < 0.0001:
		_move_dir = wanted
		return 1.0
	var angle := _move_dir.signed_angle_to(wanted, Vector3.UP)
	var step := clampf(angle, -rate * delta, rate * delta)
	_move_dir = _move_dir.rotated(Vector3.UP, step)
	var error := absf(_move_dir.signed_angle_to(wanted, Vector3.UP)) / PI
	return lerpf(1.0, naruto_turn_speed_cost, error)


func _air_move(delta: float, input: MoveInput) -> void:
	var accel := ground_acceleration * air_control_factor
	if input.magnitude > 0.0:
		_move_dir = input.dir
		var speed := _speed_for_air(input)
		_accelerate_to(delta, input.dir * speed, accel)
	else:
		_decelerate(delta, ground_deceleration * air_control_factor)


## Air speed cap follows whatever mode the player is asking for, so a naruto
## run launch keeps its distance and a walk-speed launch does not gain any.
func _speed_for_air(input: MoveInput) -> float:
	var carried := Vector3(velocity.x, 0.0, velocity.z).length()
	var wanted := naruto_run_speed if input.wants_naruto else (
		walk_speed if input.magnitude <= walk_run_threshold else run_speed
	)
	return maxf(wanted, carried)


func _apply_ground_gravity() -> void:
	if not is_on_floor():
		return
	# Small downward bias keeps is_on_floor stable on slopes and seams.
	velocity.y = -2.0


func _apply_air_gravity(delta: float, input: MoveInput) -> void:
	_time_since_jump += delta
	var g := gravity
	if absf(velocity.y) < apex_hang_threshold:
		g *= apex_gravity_scale
	elif velocity.y < 0.0:
		g *= fall_gravity_scale

	# Variable jump height: letting go early cuts the remaining rise.
	if velocity.y > 0.0 and _jump_released and _time_since_jump >= min_jump_time:
		velocity.y *= jump_cut_multiplier
		_jump_released = false

	velocity.y = maxf(velocity.y - g * delta, -max_fall_speed)


# ---------------------------------------------------------------------------
# Transitions in and out of the air
# ---------------------------------------------------------------------------

## Returns true if this frame took the character off the ground, either by
## jumping or by walking off an edge.
func _try_leave_ground(input: MoveInput) -> bool:
	if _jump_buffer_timer > 0.0 and (is_on_floor() or _coyote_timer > 0.0):
		_do_jump()
		return true
	if not is_on_floor() and _coyote_timer <= 0.0:
		state = State.JUMP
		return true
	return false


func _do_jump() -> void:
	velocity.y = sqrt(2.0 * gravity * jump_height)
	_time_since_jump = 0.0
	_jump_buffer_timer = 0.0
	_coyote_timer = 0.0
	_air_jumps_remaining = max_air_jumps
	_jump_released = false
	state = State.JUMP
	if _anim:
		_anim.on_jump_start()
	if _dust:
		_dust.puff_takeoff()


func _do_double_jump() -> void:
	velocity.y = sqrt(2.0 * gravity * double_jump_height)
	_time_since_jump = 0.0
	_air_jumps_remaining -= 1
	_jump_buffer_timer = 0.0
	_jump_released = false
	_flip_timer = double_jump_flip_duration
	state = State.DOUBLE_JUMP
	if _anim:
		_anim.on_double_jump(double_jump_flip_duration)


func _land_if_grounded(input: MoveInput) -> void:
	if not is_on_floor():
		return
	_air_jumps_remaining = max_air_jumps
	_flip_timer = 0.0
	_land_timer = land_anim_hold
	if _anim:
		_anim.on_land()
	if _dust:
		_dust.puff_landing()
	state = State.IDLE if input.magnitude == 0.0 else (
		State.NARUTO_RUN if input.wants_naruto else (
			State.WALK if input.magnitude <= walk_run_threshold else State.RUN
		)
	)


# ---------------------------------------------------------------------------
# Per-frame bookkeeping
# ---------------------------------------------------------------------------

func _tick_timers(delta: float) -> void:
	_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)
	_land_timer = maxf(_land_timer - delta, 0.0)
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)


func _post_move(delta: float) -> void:
	# Landing can also happen inside move_and_slide, not only inside a state.
	if is_on_floor() and not _was_on_floor and is_airborne_state():
		_land_if_grounded(_read_input())
	_was_on_floor = is_on_floor()
	_resolve_ledge()
	_emit_footfall_dust(delta)


## Stop the capsule perching on the lip of a box.
##
## A capsule's rounded bottom resting against a 90-degree corner is a stable
## balance, and the contact normal comes back at about 45 degrees, which is
## inside floor_max_angle, so the character is reported as standing. Landing
## between 0.15m and 0.20m short of a 2m box left him at y=1.91 to 1.95 —
## neither on top of it nor fallen off it, and stuck there indefinitely.
##
## Rather than widen floor_max_angle, which would let him stand on things he
## should slide off, a contact that is clearly not flat ground gets a small
## horizontal push along the normal. Within a few frames he is either properly
## on the box or properly off it. Both are fine; perching is not.
func _resolve_ledge() -> void:
	if not is_on_floor():
		return
	var normal := get_floor_normal()
	if rad_to_deg(normal.angle_to(Vector3.UP)) < ledge_normal_tolerance:
		return
	var push := Vector3(normal.x, 0.0, normal.z)
	if push.length() < 0.001:
		return
	push = push.normalized() * ledge_nudge_speed
	velocity.x += push.x
	velocity.z += push.z


func _update_model_yaw(delta: float) -> void:
	if not _model_pivot:
		return
	var face := _move_dir
	var h := Vector3(velocity.x, 0.0, velocity.z)
	if h.length() > 0.2:
		face = h.normalized()
	if face.length() < 0.0001:
		return
	# The model never snaps; it turns toward the direction at turn_speed.
	var wanted := atan2(-face.x, -face.z)
	var rate := turn_speed_ground
	if state == State.NARUTO_RUN:
		rate = turn_speed_naruto
	elif is_airborne_state():
		rate = turn_speed_air
	_facing_yaw = rotate_toward(_facing_yaw, wanted, rate * delta)
	_model_pivot.rotation.y = _facing_yaw


## Footfall puffs ride the locomotion clip's own phase so the dust lands under
## a foot rather than on a timer. Falls back to distance if phase is unavailable.
func _emit_footfall_dust(delta: float) -> void:
	if not _dust or not is_on_floor() or is_airborne_state():
		_distance_since_footfall = 0.0
		return
	var speed := Vector3(velocity.x, 0.0, velocity.z).length()
	if speed < dust_min_speed:
		_distance_since_footfall = 0.0
		return

	var phase := _anim.get_locomotion_phase() if _anim else -1.0
	if phase >= 0.0:
		# Contacts are authored at phase 0.0 and 0.5 in run and naruto_run.
		if _crossed(_last_anim_phase, phase, 0.0) or _crossed(_last_anim_phase, phase, 0.5):
			_dust.puff_footfall()
		_last_anim_phase = phase
	else:
		_distance_since_footfall += speed * delta
		if _distance_since_footfall >= footfall_fallback_stride:
			_distance_since_footfall = 0.0
			_dust.puff_footfall()


static func _crossed(previous: float, current: float, mark: float) -> bool:
	if is_equal_approx(previous, current):
		return false
	if current < previous:  # wrapped past 1.0
		return mark >= previous or mark < current
	return mark > previous and mark <= current


# ---------------------------------------------------------------------------
# Queries used by the camera, the animator and the debug label
# ---------------------------------------------------------------------------

func is_airborne_state() -> bool:
	return state == State.JUMP or state == State.DOUBLE_JUMP


func is_landing() -> bool:
	return _land_timer > 0.0


func horizontal_speed() -> float:
	return Vector3(velocity.x, 0.0, velocity.z).length()


func air_jumps_remaining() -> int:
	return _air_jumps_remaining


func state_name() -> String:
	return STATE_NAMES[state]

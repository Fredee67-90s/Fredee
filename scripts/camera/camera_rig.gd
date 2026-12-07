extends Node3D
class_name CameraRig

## Third-person rig, built alongside the controller because the camera is half
## of how the movement feels.
##
## The thing that matters most here is that horizontal and vertical follow are
## damped separately (section 6). One smoothing value for both is the bug.
## The vertical lag is deliberate: on a jump the character visibly climbs in
## frame before the camera catches up. That is not a defect to fix.

@export_group("Target")
@export var target_path: NodePath
## Pivot height above the character's origin. Spec: 1.6 m.
@export var pivot_height: float = 1.6

@export_group("Follow damping")
## Horizontal follow is tight. Spec: about 0.08 s.
@export var horizontal_lag: float = 0.08
## Vertical follow is clearly damped. Spec: about 0.25 s. Do not match this to
## the horizontal value — the split is the point.
@export var vertical_lag: float = 0.25

@export_group("Framing")
## Resting pitch, degrees. Negative looks down. Spec: down about 10–15°.
@export_range(-60.0, 35.0) var default_pitch_degrees: float = -12.0
@export var pitch_min_degrees: float = -60.0
@export var pitch_max_degrees: float = 35.0

@export_group("Per-state distance and FOV")
@export var idle_distance: float = 4.5
@export var idle_fov: float = 70.0
@export var run_distance: float = 4.6
@export var run_fov: float = 72.0
## The FOV widening in naruto run is doing a lot of work for the sense of speed.
@export var naruto_distance: float = 4.9
@export var naruto_fov: float = 75.0

@export_group("Keeping the character in frame")
## Where the feet should sit, as a fraction down the screen, once the camera
## has settled. The reference puts them at about 0.85 and the character at
## roughly a fifth of frame height.
##
## This has to be held per state, not set once. Pulling back and widening for
## speed makes the character both smaller and higher up: at 5.4m and 82 FOV
## the feet sat at 69% and he was an eighth of the frame, which is the middle
## of the screen, not the bottom. The raise below compensates.
@export var target_feet_fraction: float = 0.85
@export var idle_frame_raise: float = 0.95
@export var run_frame_raise: float = 1.52
@export var naruto_frame_raise: float = 2.02
## Hard limits. The vertical lag is deliberate and the character is meant to
## climb and drop in frame during a jump, but never off the edge of it.
@export var max_feet_fraction: float = 0.94
@export var min_head_fraction: float = 0.04
@export var target_height: float = 1.77
## How far the save is allowed to move the camera, in metres.
@export var frame_fix_limit: float = 3.0
## Roughly how long the eased distance/FOV change takes. Spec: about 0.35 s.
@export var state_blend_time: float = 0.35

@export_group("Look input")
@export var mouse_sensitivity: float = 0.0022
## Horizontal drag sensitivity is higher than vertical, roughly 1.5 to 1.
@export var touch_sensitivity_h: float = 0.006
@export var touch_sensitivity_v: float = 0.004
## Some players hate auto-align, so it is a toggle.
@export var auto_align_enabled: bool = true
## Idle time before auto-align starts nudging the camera behind the character.
@export var auto_align_delay: float = 1.5
@export var auto_align_speed: float = 1.6

@onready var _spring: SpringArm3D = $SpringArm3D
@onready var _camera: Camera3D = $SpringArm3D/Camera3D

var _target: Node3D
var _yaw: float = 0.0
var _pitch: float = 0.0
var _focus: Vector3
var _raise: float = 0.95
var _frame_fix: float = 0.0
var _distance: float = 4.5
var _fov: float = 70.0
var _idle_since_input: float = 0.0
var _look_delta: Vector2 = Vector2.ZERO


func _ready() -> void:
	_target = get_node_or_null(target_path) as Node3D
	_pitch = deg_to_rad(default_pitch_degrees)
	_distance = idle_distance
	_fov = idle_fov
	if _target:
		_focus = _target.global_position + Vector3.UP * (pivot_height + idle_frame_raise)
		global_position = _focus
		if _spring:
			_spring.add_excluded_object(_target.get_rid())
	set_as_top_level(true)


func get_yaw() -> float:
	return _yaw


func get_camera() -> Camera3D:
	return _camera


## Fed by the touch drag area and by the mouse.
func add_look(delta_pixels: Vector2) -> void:
	_look_delta += delta_pixels
	_idle_since_input = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		_yaw -= motion.relative.x * mouse_sensitivity
		_pitch -= motion.relative.y * mouse_sensitivity
		_idle_since_input = 0.0


func _physics_process(delta: float) -> void:
	if _target == null:
		return

	_apply_look(delta)
	_apply_state_framing(delta)
	_follow(delta)

	rotation = Vector3(_pitch, _yaw, 0.0)
	if _spring:
		_spring.spring_length = _distance
	if _camera:
		_camera.fov = _fov
	_keep_in_frame(delta)


func _apply_look(delta: float) -> void:
	if _look_delta != Vector2.ZERO:
		_yaw -= _look_delta.x * touch_sensitivity_h
		_pitch -= _look_delta.y * touch_sensitivity_v
		_look_delta = Vector2.ZERO
	else:
		_idle_since_input += delta

	_pitch = clampf(_pitch, deg_to_rad(pitch_min_degrees), deg_to_rad(pitch_max_degrees))
	_auto_align(delta)


## Gentle nudge back behind the character when moving forward with no camera
## input. Optional on purpose.
func _auto_align(delta: float) -> void:
	if not auto_align_enabled or _idle_since_input < auto_align_delay:
		return
	var player := _target as PlayerController
	if player == null or player.horizontal_speed() < 1.0:
		return
	var travel := Vector3(player.velocity.x, 0.0, player.velocity.z).normalized()
	var wanted := atan2(-travel.x, -travel.z)
	_yaw = rotate_toward(_yaw, wanted, auto_align_speed * delta)


## The split-damping follow. Horizontal is tight, vertical lags.
func _follow(delta: float) -> void:
	var wanted := _target.global_position + Vector3.UP * (pivot_height + _raise)

	var h_alpha := _smoothing(horizontal_lag, delta)
	var v_alpha := _smoothing(vertical_lag, delta)

	_focus.x = lerpf(_focus.x, wanted.x, h_alpha)
	_focus.z = lerpf(_focus.z, wanted.z, h_alpha)
	_focus.y = lerpf(_focus.y, wanted.y, v_alpha)

	global_position = _focus


func _apply_state_framing(delta: float) -> void:
	var player := _target as PlayerController
	var want_distance := idle_distance
	var want_fov := idle_fov
	var want_raise := idle_frame_raise
	if player:
		match player.state:
			PlayerController.State.RUN:
				want_distance = run_distance
				want_fov = run_fov
				want_raise = run_frame_raise
			PlayerController.State.NARUTO_RUN:
				want_distance = naruto_distance
				want_fov = naruto_fov
				want_raise = naruto_frame_raise
			PlayerController.State.JUMP, PlayerController.State.DOUBLE_JUMP:
				# Hold whatever framing the launch was made at, so the jump arc
				# is not fighting a FOV change as well.
				want_distance = _distance
				want_fov = _fov
				want_raise = _raise

	# Three time constants lands within a couple of percent of the target in
	# state_blend_time, which is the "about 0.35s, eased" the spec asks for.
	var alpha := _smoothing(state_blend_time / 3.0, delta)
	_distance = lerpf(_distance, want_distance, alpha)
	_fov = lerpf(_fov, want_fov, alpha)
	_raise = lerpf(_raise, want_raise, alpha)


## Last line of defence on framing: whatever the vertical lag is doing, the
## character does not leave the screen.
##
## The lag is the point of the rig and must not be damped away — the character
## is supposed to climb in frame on the way up and drop on the way down. But
## landing on a 2m box after a full jump moves him nearly three metres in
## under a second, and a 0.25s lag turns that into feet below the bottom edge.
## So the lag runs free inside a band and is simply not allowed outside it.
##
## The correction is a bounded offset that is re-derived every frame, not
## something added into the follow. Folded into _focus it feeds back into its
## own measurement a frame later and walks the camera off to infinity, which
## is exactly what the first version did.
func _keep_in_frame(delta: float) -> void:
	if _camera == null or _target == null:
		return
	var view_h := float(_camera.get_viewport().get_visible_rect().size.y)
	if view_h < 1.0:
		return
	var feet := _camera.unproject_position(_target.global_position).y / view_h
	var head := _camera.unproject_position(
		_target.global_position + Vector3.UP * target_height).y / view_h
	# World height spanned by the whole frame at the character's distance.
	var metres_per_frame := 2.0 * _distance * tan(deg_to_rad(_fov) * 0.5)
	var want := _frame_fix
	if feet > max_feet_fraction:
		want = _frame_fix - (feet - max_feet_fraction) * metres_per_frame
	elif head < min_head_fraction:
		want = _frame_fix + (min_head_fraction - head) * metres_per_frame
	else:
		want = 0.0   # inside the band: hand the frame back to the damping
	want = clampf(want, -frame_fix_limit, frame_fix_limit)
	# Snap in hard, ease out gently, so a save is invisible rather than a jolt.
	var tau := 0.04 if absf(want) > absf(_frame_fix) else 0.18
	_frame_fix = lerpf(_frame_fix, want, _smoothing(tau, delta))
	global_position = _focus + Vector3.UP * _frame_fix


## Frame-rate independent exponential smoothing. `tau` is the time constant,
## i.e. the lag figures quoted in the spec.
static func _smoothing(tau: float, delta: float) -> float:
	if tau <= 0.0001:
		return 1.0
	return 1.0 - exp(-delta / tau)

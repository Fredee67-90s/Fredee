class_name ThirdPersonCamera
extends Node3D
## Third-person follow camera on a SpringArm3D.
##
## The pivot is a sibling of the ninja's visual root, not a child, so the camera
## never inherits the character's turning. It follows the body position with a
## short smoothing lag, which keeps jumps and landings readable instead of jolting.

## Degrees per 100 pixels of drag, before the user's sensitivity multiplier.
@export var look_speed: float = 24.0
@export var min_pitch: float = -62.0
@export var max_pitch: float = 42.0

@export var default_distance: float = 4.0
@export var run_distance: float = 4.5
@export var default_fov: float = 72.0
@export var run_fov: float = 80.0
## How fast distance and FOV ease toward their targets.
@export var zoom_smoothing: float = 5.0

## Height of the pivot above the body origin (roughly chest height).
@export var pivot_height: float = 1.25
## Position smoothing. Higher = tighter follow. 0 disables smoothing.
@export var follow_smoothing: float = 18.0

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D

var _yaw: float = 0.0
var _pitch: float = -12.0
var _target: Node3D
var _input: PlayerInput
var _target_distance: float
var _target_fov: float


func _ready() -> void:
	_target_distance = default_distance
	_target_fov = default_fov
	if spring_arm:
		spring_arm.spring_length = default_distance
		# Keep the arm out of the character's own collision shape.
		spring_arm.margin = 0.3
	if camera:
		camera.fov = default_fov
		camera.current = true


func setup(target: Node3D, input: PlayerInput) -> void:
	_target = target
	_input = input
	if _target:
		global_position = _target.global_position + Vector3.UP * pivot_height


## Driven from the player's _process so look stays frame-rate independent and
## responsive, while the body itself moves on the physics tick.
func update_camera(delta: float) -> void:
	if _input == null:
		return

	_apply_look(delta)
	_apply_zoom(delta)
	_follow_target(delta)


func _apply_look(_delta: float) -> void:
	var look := _input.consume_look()
	if look.length_squared() < 0.000001:
		return

	var sens_x: float = GameSettings.camera_sensitivity_x
	var sens_y: float = GameSettings.camera_sensitivity_y
	var inv: float = -1.0 if GameSettings.invert_camera_y else 1.0

	_yaw -= look.x * look_speed * 0.01 * sens_x
	_pitch -= look.y * look_speed * 0.01 * sens_y * inv
	_pitch = clampf(_pitch, min_pitch, max_pitch)
	_yaw = wrapf(_yaw, -180.0, 180.0)

	rotation_degrees = Vector3(_pitch, _yaw, 0.0)


## A small pull-back and FOV widen at full speed. Sells pace far better than
## raising the actual metres per second, which the reference keeps restrained.
func set_running(running: bool) -> void:
	_target_distance = run_distance if running else default_distance
	_target_fov = run_fov if running else default_fov


func _apply_zoom(delta: float) -> void:
	if spring_arm:
		spring_arm.spring_length = lerpf(spring_arm.spring_length, _target_distance, 1.0 - exp(-zoom_smoothing * delta))
	if camera:
		camera.fov = lerpf(camera.fov, _target_fov, 1.0 - exp(-zoom_smoothing * delta))


func _follow_target(delta: float) -> void:
	if _target == null:
		return
	var want := _target.global_position + Vector3.UP * pivot_height
	if follow_smoothing <= 0.0:
		global_position = want
		return
	# Exponential smoothing: frame-rate independent, no overshoot.
	var t := 1.0 - exp(-follow_smoothing * delta)
	global_position = global_position.lerp(want, t)


## World-space yaw of the camera, used by movement to build the wish direction.
func get_yaw() -> float:
	return deg_to_rad(_yaw)

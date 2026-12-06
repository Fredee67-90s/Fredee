extends CanvasLayer
class_name MobileControls

## Virtual joystick bottom left, jump bottom right, sprint above jump.
## The layout is built in mobile_controls.tscn; this only wires it up.

@export var player_path: NodePath
@export var camera_rig_path: NodePath
## Touch UI is pointless on a desktop with a keyboard, but the spec's whole
## point is that this is tested on a phone, so it is on by default and the
## emulated-touch-from-mouse project setting lets it be driven here too.
@export var always_visible: bool = true

@onready var _joystick: VirtualJoystick = $Joystick
@onready var _jump: TouchButton = $JumpButton
@onready var _sprint: TouchButton = $SprintButton
@onready var _drag: CameraDragArea = $CameraDragArea

var _player: PlayerController
var _rig: CameraRig


func _ready() -> void:
	_player = get_node_or_null(player_path) as PlayerController
	_rig = get_node_or_null(camera_rig_path) as CameraRig

	_joystick.moved.connect(_on_joystick_moved)
	_jump.pressed_down.connect(_on_jump_pressed)
	_jump.released.connect(_on_jump_released)
	_sprint.pressed_down.connect(_on_sprint_changed.bind(true))
	_sprint.released.connect(_on_sprint_changed.bind(false))
	_drag.dragged.connect(_on_drag)

	visible = always_visible or DisplayServer.is_touchscreen_available()


func _on_joystick_moved(value: Vector2) -> void:
	if _player:
		_player.touch_move = value


func _on_jump_pressed() -> void:
	if _player:
		_player.touch_jump_pressed()


func _on_jump_released() -> void:
	if _player:
		_player.touch_jump_released()


func _on_sprint_changed(held: bool) -> void:
	if _player:
		_player.touch_naruto_held = held


func _on_drag(delta_pixels: Vector2) -> void:
	if _rig:
		_rig.add_look(delta_pixels)

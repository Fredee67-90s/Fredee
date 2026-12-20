extends Node
##
## Autoload: global config, input map bootstrap and the gameplay event bus.
##

signal enemy_died(enemy: Node2D)
signal player_died()
signal ammo_changed(carried: int, in_mag: int, reserve: int)
signal weapon_changed(name: String, index: int)
signal health_changed(current: float, maximum: float)
signal notice(text: String)

const PLAYER_MANIFEST := "res://assets/characters/player/animations.json"
const ENEMY_MANIFEST := "res://assets/characters/enemy/animations.json"

## Physics layer bits (1-indexed in the editor, 0-indexed here).
const L_WORLD := 1 << 0
const L_PLAYER := 1 << 1
const L_ENEMY := 1 << 2
const L_PBULLET := 1 << 3
const L_EBULLET := 1 << 4

var pixel_scale: float = 3.0          ## how big one art pixel is on screen
var touch_controls: bool = true
var aim_assist: bool = true
var show_debug: bool = false

var _default_time_scale: float = 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	touch_controls = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	_bootstrap_input()


## Keyboard/gamepad bindings for desktop testing. Touch input is handled by
## the on-screen controls, which do not go through the InputMap at all.
func _bootstrap_input() -> void:
	var binds := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"aim_up": [KEY_W, KEY_UP],
		"aim_down": [KEY_S, KEY_DOWN],
		"jump": [KEY_SPACE],
		"crouch": [KEY_C],
		"sprint": [KEY_SHIFT],
		"dodge": [KEY_Q],
		"reload": [KEY_R],
		"swap_weapon": [KEY_TAB],
		"dual_mode": [KEY_E],
		"debug_toggle": [KEY_F1],
	}
	for action in binds:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in binds[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)

	if not InputMap.has_action("fire"):
		InputMap.add_action("fire")
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("fire", mb)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_toggle"):
		show_debug = not show_debug
		notice.emit("debug %s" % ("on" if show_debug else "off"))


## Short bullet-time burst, used on a clean multi-kill or a perfect dodge.
func slow_motion(scale: float, seconds: float) -> void:
	Engine.time_scale = clampf(scale, 0.05, 1.0)
	var t := get_tree().create_timer(seconds * scale, true, false, true)
	await t.timeout
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: Engine.time_scale = v,
		Engine.time_scale, _default_time_scale, 0.18)


## Freeze-frame on impact. Measured in real seconds, not scaled ones.
func hit_stop(seconds: float = 0.05) -> void:
	var previous := Engine.time_scale
	Engine.time_scale = 0.0
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = previous

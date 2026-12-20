class_name ShinobiHUD
extends CanvasLayer
## Android control surface and readouts.
##
## Child order matters: the camera swipe region is added first so it sits
## underneath, and the stick and buttons are added after it. Godot delivers GUI
## input to the topmost control under each finger, so the buttons win their own
## area while the swipe region still gets everything else — which is what lets
## you move, turn and jump at the same time.
##
## Everything is laid out from anchors so it adapts to any phone aspect ratio,
## and the right-hand cluster has room for the combat buttons of Milestone 6.

@onready var camera_area: CameraTouchArea = $CameraArea
@onready var joystick: VirtualJoystick = $Joystick
@onready var jump_button: TouchButton = $Buttons/JumpButton
@onready var sprint_button: TouchButton = $Buttons/SprintButton
@onready var dash_button: TouchButton = $Buttons/DashButton
@onready var chakra_jump_button: TouchButton = $Buttons/ChakraJumpButton
@onready var chakra_bar: ProgressBar = $Readouts/ChakraBar
@onready var toast: Label = $Readouts/Toast
@onready var debug_label: Label = $Readouts/DebugLabel

var _player: Player
var _input: PlayerInput
var _toast_timer: float = 0.0


func bind_player(player: Player) -> void:
	_player = player
	_input = player.player_input

	joystick.axis_changed.connect(_on_axis_changed)
	camera_area.look_delta.connect(_on_look_delta)

	jump_button.pressed_down.connect(_on_jump_pressed)
	jump_button.released.connect(_on_jump_released)
	# Run is a toggle, mirroring the reference's stick-click rather than a held
	# sprint: the game it is modelled on has no sprint button at all.
	sprint_button.pressed_down.connect(_on_run_toggled)

	# Chakra dash and chakra jump land in Milestone 3. The buttons are here so
	# the layout and simultaneous touch are proven now, but they are shown
	# locked rather than wired to nothing.
	dash_button.locked = true
	chakra_jump_button.locked = true
	dash_button.locked_pressed.connect(_on_locked_pressed)
	chakra_jump_button.locked_pressed.connect(_on_locked_pressed)

	player.chakra_changed.connect(_on_chakra_changed)
	_on_chakra_changed(player.chakra.current, player.chakra.max_chakra)


func _on_axis_changed(axis: Vector2) -> void:
	if _input:
		_input.touch_move_axis = axis


func _on_look_delta(delta: Vector2) -> void:
	if _input:
		_input.look_delta += delta


func _on_jump_pressed() -> void:
	if _input:
		_input.touch_jump_held = true
		_input.press_jump()


func _on_jump_released() -> void:
	if _input:
		_input.touch_jump_held = false


func _on_run_toggled() -> void:
	if _input == null:
		return
	_input.toggle_run()
	sprint_button.latched = _input.run_toggle
	show_toast("Run: on" if _input.run_toggle else "Run: off", 0.9)


func _on_chakra_changed(current: float, maximum: float) -> void:
	if chakra_bar:
		chakra_bar.max_value = maximum
		chakra_bar.value = current


func _on_locked_pressed(label_text: String) -> void:
	show_toast("%s arrives in Milestone 3" % _ability_name(label_text))


func _ability_name(label_text: String) -> String:
	match label_text:
		"DASH":
			return "Chakra Dash"
		"RISE":
			return "Chakra Jump"
	return label_text


func show_toast(text: String, duration: float = 2.0) -> void:
	if toast == null:
		return
	toast.text = text
	toast.modulate.a = 1.0
	_toast_timer = duration


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.5 and toast:
			toast.modulate.a = clampf(_toast_timer / 0.5, 0.0, 1.0)

	if debug_label:
		debug_label.visible = GameSettings.show_debug_overlay
		if debug_label.visible and _player:
			var d := _player.get_debug_state()
			debug_label.text = "FPS %d\nstate %s\nspeed %.2f m/s\nvel.y %.2f\nfloor %s\njumps %d\nchakra %.0f" % [
				Engine.get_frames_per_second(), d.state, d.speed, d.vel_y,
				"yes" if d.on_floor else "no", d.jumps_used, d.chakra,
			]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
		GameSettings.show_debug_overlay = not GameSettings.show_debug_overlay
		GameSettings.save_settings()

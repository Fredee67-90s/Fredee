class_name HUD
extends CanvasLayer
##
## Mobile control layout and combat readouts.
##
## Layout is built in code so it scales to any aspect ratio and so the
## button set can change without touching a scene file. Left half of the
## screen moves, right half aims; every button tracks its own finger, so
## moving, aiming and firing at once all work.
##

const MARGIN := 26.0

var input: PlayerInput
var player: Player

var move_stick: VirtualJoystick
var aim_stick: VirtualJoystick
var btn_fire: TouchButton
var btn_reload: TouchButton
var btn_swap: TouchButton
var btn_crouch: TouchButton
var btn_dodge: TouchButton
var btn_sprint: TouchButton
var btn_dual: TouchButton
var btn_jump: TouchButton

var _health_bar: ProgressBar
var _ammo_label: Label
var _weapon_label: Label
var _notice_label: Label
var _debug_label: Label
var _notice_tween: Tween


func setup(p: Player, i: PlayerInput) -> void:
	player = p
	input = i


func _ready() -> void:
	layer = 10
	_build_readouts()
	_build_controls()
	Game.ammo_changed.connect(_on_ammo)
	Game.weapon_changed.connect(_on_weapon)
	Game.health_changed.connect(_on_health)
	Game.notice.connect(show_notice)


func _process(_delta: float) -> void:
	if input == null:
		return
	input.touch_move = move_stick.vector.x * (1.0 if move_stick.strength > 0.0 else 0.0)
	input.touch_aim = aim_stick.vector
	input.touch_aim_strength = aim_stick.strength
	input.touch_fire = btn_fire.held
	input.touch_sprint = btn_sprint.toggled_on or move_stick.strength > 0.88
	input.touch_crouch = btn_crouch.toggled_on

	if Game.show_debug and player != null:
		_debug_label.visible = true
		_debug_label.text = "state: %s\nclip: %s\nframe: %d/%d\nlocked: %s\nvel: %.0f, %.0f\nfacing: %d  dual: %s" % [
			player.anim.current_state, player.anim.current_clip,
			player.anim.current_frame(), player.anim.frame_count(),
			str(player.anim.locked), player.velocity.x, player.velocity.y,
			player.facing, str(player.dual_mode)]
	else:
		_debug_label.visible = false


# --------------------------------------------------------------------------

func _build_readouts() -> void:
	var top := MarginContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.add_theme_constant_override("margin_left", int(MARGIN))
	top.add_theme_constant_override("margin_top", int(MARGIN * 0.7))
	top.add_theme_constant_override("margin_right", int(MARGIN))
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(row)

	_health_bar = ProgressBar.new()
	_health_bar.custom_minimum_size = Vector2(260, 16)
	_health_bar.max_value = 100
	_health_bar.value = 100
	_health_bar.show_percentage = false
	_health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bg.set_corner_radius_all(3)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color("#d94f3d")
	fg.set_corner_radius_all(3)
	_health_bar.add_theme_stylebox_override("background", bg)
	_health_bar.add_theme_stylebox_override("fill", fg)
	row.add_child(_health_bar)

	_weapon_label = _make_label("", 18, Color("#e8c15a"))
	row.add_child(_weapon_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)

	_ammo_label = _make_label("", 24, Color.WHITE)
	row.add_child(_ammo_label)

	_notice_label = _make_label("", 20, Color("#e8c15a"))
	_notice_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_notice_label.position = Vector2(0, 86)
	_notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice_label.modulate.a = 0.0
	_notice_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_notice_label)

	_debug_label = _make_label("", 14, Color(0.7, 1.0, 0.8))
	_debug_label.position = Vector2(MARGIN, 120)
	_debug_label.visible = false
	add_child(_debug_label)


func _make_label(text: String, fsize: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 5)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_controls() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- left: movement ---
	move_stick = VirtualJoystick.new()
	move_stick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	move_stick.position = Vector2(MARGIN, -250)
	move_stick.size = Vector2(230, 230)
	move_stick.label = "MOVE"
	root.add_child(move_stick)

	# --- right: aiming ---
	aim_stick = VirtualJoystick.new()
	aim_stick.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	aim_stick.position = Vector2(-470, -250)
	aim_stick.size = Vector2(230, 230)
	aim_stick.accent = Color("#d94f3d")
	aim_stick.label = "AIM"
	root.add_child(aim_stick)

	# --- action cluster, bottom right ---
	btn_fire = _button(root, Vector2(-150, -190), 62, "FIRE", Color("#d94f3d"))
	btn_reload = _button(root, Vector2(-250, -112), 40, "RLD", Color("#e8c15a"))
	btn_swap = _button(root, Vector2(-250, -288), 40, "SWAP", Color("#8ab4e8"))
	btn_dodge = _button(root, Vector2(-82, -300), 44, "DODGE", Color("#9ae88a"))
	btn_crouch = _button(root, Vector2(-82, -112), 42, "CRCH", Color("#b79ae8"))
	btn_crouch.toggle_mode = true
	btn_dual = _button(root, Vector2(-160, -368), 38, "DUAL", Color("#e8c15a"))
	btn_jump = _button(root, Vector2(-330, -200), 42, "JUMP", Color("#8ae8d6"))

	# Sprint sits by the movement stick, where the left thumb already is.
	btn_sprint = _button(root, Vector2(272, -150), 40, "RUN", Color("#9ae88a"))
	btn_sprint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	btn_sprint.position = Vector2(272, -150)
	btn_sprint.toggle_mode = true

	btn_reload.pressed.connect(func() -> void: input.touch_reload = true)
	btn_swap.pressed.connect(func() -> void: input.touch_swap = true)
	btn_dodge.pressed.connect(func() -> void: input.touch_dodge = true)
	btn_dual.pressed.connect(func() -> void: input.touch_dual = true)
	btn_jump.pressed.connect(func() -> void: input.touch_jump = true)

	if not Game.touch_controls:
		for n in [move_stick, aim_stick, btn_fire, btn_reload, btn_swap,
				btn_crouch, btn_dodge, btn_sprint, btn_dual, btn_jump]:
			(n as Control).modulate.a = 0.35


func _button(parent: Control, pos: Vector2, radius: float, text: String, col: Color) -> TouchButton:
	var b := TouchButton.new()
	b.radius = radius
	b.label = text
	b.active_color = col
	b.font_size = 15 if radius >= 44 else 13
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.size = Vector2.ONE * radius * 2.0
	b.position = pos
	parent.add_child(b)
	return b


# --------------------------------------------------------------------------

func _on_ammo(in_mag: int, mag_size: int, reserve: int) -> void:
	_ammo_label.text = "%d / %d    %d" % [in_mag, mag_size, reserve]
	_ammo_label.add_theme_color_override("font_color",
		Color("#d94f3d") if in_mag <= maxi(1, mag_size / 5) else Color.WHITE)


func _on_weapon(name: String, _index: int) -> void:
	_weapon_label.text = name.to_upper()


func _on_health(current: float, maximum: float) -> void:
	_health_bar.max_value = maximum
	var tw := create_tween()
	tw.tween_property(_health_bar, "value", current, 0.18)


func show_notice(text: String) -> void:
	_notice_label.text = text.to_upper()
	if _notice_tween and _notice_tween.is_valid():
		_notice_tween.kill()
	_notice_label.modulate.a = 1.0
	_notice_tween = create_tween()
	_notice_tween.tween_interval(1.1)
	_notice_tween.tween_property(_notice_label, "modulate:a", 0.0, 0.5)

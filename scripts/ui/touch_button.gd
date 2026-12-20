class_name TouchButton
extends Control
## A round on-screen action button with its own touch index.
##
## Multi-touch safe: it only reacts to the finger that started on it, so jump,
## sprint and the stick can all be held at once. Drawn in code, so new combat
## buttons can be added in Milestone 6 by instancing this with a new label.

signal pressed_down
signal released
## Emitted instead of pressed_down when the button is locked, so a tap gives the
## player clear feedback rather than silently doing nothing.
signal locked_pressed(label_text: String)

@export var label_text: String = "A"
@export var radius: float = 54.0
@export var accent: Color = Color(0.25, 0.62, 0.95)
@export var idle_alpha: float = 0.38
@export var active_alpha: float = 0.8
## A locked button is visibly dimmed and reports taps as locked_pressed.
@export var locked: bool = false:
	set(value):
		locked = value
		queue_redraw()

## Toggle buttons stay lit while their state is on.
var latched: bool = false:
	set(value):
		latched = value
		queue_redraw()

var _touch_index: int = -1
var _alpha: float
var _press_scale: float = 1.0
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_alpha = idle_alpha
	_font = ThemeDB.fallback_font


func is_held() -> bool:
	return _touch_index != -1 and not locked


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			# Round hit test: the Control is square, the button is not.
			if event.position.distance_to(size * 0.5) > radius * 1.12:
				return
			_touch_index = event.index
			if locked:
				locked_pressed.emit(label_text)
			else:
				pressed_down.emit()
			queue_redraw()
			accept_event()
		elif not event.pressed and event.index == _touch_index:
			_touch_index = -1
			if not locked:
				released.emit()
			queue_redraw()
			accept_event()


func _process(delta: float) -> void:
	var want_alpha := active_alpha if (_touch_index != -1 or latched) else idle_alpha
	var want_scale := 0.9 if _touch_index != -1 else 1.0
	var t := 1.0 - exp(-16.0 * delta)
	var na := lerpf(_alpha, want_alpha, t)
	var ns := lerpf(_press_scale, want_scale, t)
	if not is_equal_approx(na, _alpha) or not is_equal_approx(ns, _press_scale):
		_alpha = na
		_press_scale = ns
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := radius * _press_scale
	var tint := accent
	if locked:
		tint = Color(0.55, 0.55, 0.6)

	var core := Color(0.05, 0.07, 0.12, _alpha * 0.7)
	if latched and not locked:
		core = Color(tint.r * 0.35, tint.g * 0.35, tint.b * 0.35, _alpha * 0.85)
	draw_circle(c, r, core)
	draw_arc(c, r, 0.0, TAU, 40, Color(tint.r, tint.g, tint.b, _alpha + 0.2), 3.0, true)

	if _font == null:
		return
	var font_size := int(r * 0.52)
	var text_col := Color(1, 1, 1, (_alpha + 0.35) if not locked else _alpha)
	var text_size := _font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	draw_string(_font, c + Vector2(-text_size.x * 0.5, text_size.y * 0.32),
			label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_col)

extends Control
class_name TouchButton

## A held touch button. Registers on press, never on release. Minimum touch
## target is 60 px, enforced in _ready so a later layout change cannot quietly
## shrink it below the spec.

signal pressed_down()
signal released()

@export var label: String = ""
@export var min_touch_px: float = 60.0
@export var idle_color: Color = Color(1, 1, 1, 0.16)
@export var held_color: Color = Color(1, 1, 1, 0.38)
@export var text_color: Color = Color(1, 1, 1, 0.72)

var held: bool = false

var _touch_index: int = -1


func _ready() -> void:
	custom_minimum_size = custom_minimum_size.max(Vector2(min_touch_px, min_touch_px))
	size = size.max(Vector2(min_touch_px, min_touch_px))
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _touch_index == -1:
			_touch_index = touch.index
			held = true
			pressed_down.emit()
			queue_redraw()
			accept_event()
		elif not touch.pressed and touch.index == _touch_index:
			_release()
			accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_release()


func _release() -> void:
	if _touch_index == -1:
		return
	_touch_index = -1
	held = false
	released.emit()
	queue_redraw()


func _draw() -> void:
	var centre := size * 0.5
	var r: float = minf(size.x, size.y) * 0.5
	draw_circle(centre, r, held_color if held else idle_color)
	if label != "":
		var font := ThemeDB.fallback_font
		var font_size := 18
		var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		draw_string(font, centre - Vector2(text_size.x * 0.5, -text_size.y * 0.3),
			label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_color)

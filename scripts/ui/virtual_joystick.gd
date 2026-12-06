extends Control
class_name VirtualJoystick

## Bottom-left stick. Analog magnitude is what picks walk from run: at or below
## walk_run_threshold the controller walks, above it runs. That split is the
## reason the stick is analog rather than a d-pad.

signal moved(value: Vector2)

## Radius in pixels at which the stick reads 1.0.
@export var radius: float = 90.0
## Dead radius, in pixels.
@export var dead_radius: float = 10.0
@export var base_color: Color = Color(1, 1, 1, 0.14)
@export var knob_color: Color = Color(1, 1, 1, 0.42)
@export var ring_color: Color = Color(1, 1, 1, 0.30)
## Walk/run split, drawn as a ring so the player can see where it is.
@export var threshold: float = 0.5

var value: Vector2 = Vector2.ZERO

var _touch_index: int = -1
var _knob: Vector2 = Vector2.ZERO


func _ready() -> void:
	custom_minimum_size = Vector2(radius * 2.0, radius * 2.0)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _touch_index == -1:
			# Register on press, not release.
			_touch_index = touch.index
			_set_from_point(touch.position)
			accept_event()
		elif not touch.pressed and touch.index == _touch_index:
			_release()
			accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			_set_from_point(drag.position)
			accept_event()


func _notification(what: int) -> void:
	# A touch that leaves the control still belongs to the stick, but if the
	# control is hidden mid-drag the stick must not stay stuck on.
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_release()


func _set_from_point(local_point: Vector2) -> void:
	var centre := size * 0.5
	var offset := local_point - centre
	if offset.length() < dead_radius:
		offset = Vector2.ZERO
	_knob = offset.limit_length(radius)
	value = _knob / radius
	moved.emit(value)
	queue_redraw()


func _release() -> void:
	_touch_index = -1
	_knob = Vector2.ZERO
	value = Vector2.ZERO
	moved.emit(value)
	queue_redraw()


func _draw() -> void:
	var centre := size * 0.5
	draw_circle(centre, radius, base_color)
	draw_arc(centre, radius * threshold, 0.0, TAU, 48, ring_color, 2.0, true)
	draw_circle(centre + _knob, radius * 0.38, knob_color)

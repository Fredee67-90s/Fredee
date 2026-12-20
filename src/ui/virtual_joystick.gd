class_name VirtualJoystick
extends Control
##
## Touch stick with per-finger tracking.
##
## Each stick claims the first touch that lands in its zone and keeps that
## finger index until release, which is what lets the player move and aim at
## the same time without the sticks stealing each other's input.
##

signal moved(vector: Vector2, strength: float)
signal released()
signal pushed_full()        ## fired once when the stick is pushed to the rim

@export var radius: float = 86.0
@export var deadzone: float = 0.16
@export var dynamic_origin: bool = true   ## stick re-centres where the finger lands
@export var base_color: Color = Color(1, 1, 1, 0.10)
@export var knob_color: Color = Color(1, 1, 1, 0.34)
@export var accent: Color = Color("#e8c15a")
@export var label: String = ""

var vector: Vector2 = Vector2.ZERO
var strength: float = 0.0
var active: bool = false

var _finger: int = -1
var _origin: Vector2 = Vector2.ZERO
var _knob: Vector2 = Vector2.ZERO
var _was_full: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_origin = size * 0.5
	_knob = _origin
	set_process_input(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and not active:
		_origin = size * 0.5
		_knob = _origin
		queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		var local := t.position - global_position
		if t.pressed:
			if _finger == -1 and Rect2(Vector2.ZERO, size).has_point(local):
				_finger = t.index
				active = true
				if dynamic_origin:
					_origin = local
				_update(local)
				accept_event()
		elif t.index == _finger:
			_release()
			accept_event()

	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _finger:
			_update(d.position - global_position)
			accept_event()


func _update(local: Vector2) -> void:
	var delta := local - _origin
	var dist := delta.length()
	var clamped := delta.limit_length(radius)
	_knob = _origin + clamped

	strength = clampf(dist / radius, 0.0, 1.0)
	if strength < deadzone:
		vector = Vector2.ZERO
		strength = 0.0
	else:
		vector = delta.normalized()
		strength = clampf((strength - deadzone) / (1.0 - deadzone), 0.0, 1.0)

	if strength > 0.92 and not _was_full:
		_was_full = true
		pushed_full.emit()
	elif strength < 0.8:
		_was_full = false

	moved.emit(vector, strength)
	queue_redraw()


func _release() -> void:
	_finger = -1
	active = false
	vector = Vector2.ZERO
	strength = 0.0
	_was_full = false
	_origin = size * 0.5
	_knob = _origin
	released.emit()
	moved.emit(Vector2.ZERO, 0.0)
	queue_redraw()


func _draw() -> void:
	var a := 1.0 if active else 0.55
	draw_circle(_origin, radius, Color(base_color.r, base_color.g, base_color.b, base_color.a * a))
	draw_arc(_origin, radius, 0, TAU, 48,
		Color(accent.r, accent.g, accent.b, 0.22 * a), 2.0, true)
	var kc := knob_color
	if strength > 0.9:
		kc = accent
	draw_circle(_knob, radius * 0.38, Color(kc.r, kc.g, kc.b, kc.a * a))
	draw_arc(_knob, radius * 0.38, 0, TAU, 32, Color(0, 0, 0, 0.35 * a), 2.0, true)
	if vector != Vector2.ZERO:
		draw_line(_origin, _origin + vector * radius * 0.9,
			Color(accent.r, accent.g, accent.b, 0.45), 2.0)

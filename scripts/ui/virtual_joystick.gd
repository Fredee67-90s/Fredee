class_name VirtualJoystick
extends Control
## Left-hand movement stick.
##
## Tracks its own touch index, so holding the stick while another finger drags
## the camera or hits a button works — nothing here steals a different finger's
## events. Drawn in code so it stays crisp on any screen density.

signal axis_changed(axis: Vector2)

@export var base_radius: float = 96.0
@export var knob_radius: float = 40.0
## Travel beyond the base before the input clamps, as a fraction of base_radius.
@export var max_travel: float = 1.0
## Idle transparency. Rises while in use so it is unobtrusive but readable.
@export var idle_alpha: float = 0.28
@export var active_alpha: float = 0.6
## How fast the knob springs back when released.
@export var return_speed: float = 18.0

var _touch_index: int = -1
var _centre: Vector2
var _knob: Vector2
var _axis: Vector2 = Vector2.ZERO
var _alpha: float


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_alpha = idle_alpha
	_centre = size * 0.5
	_knob = _centre
	resized.connect(func():
		if _touch_index == -1:
			_centre = size * 0.5
			_knob = _centre
	)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
			# A dynamic stick jumps to the finger, which feels far better on a
			# phone than hunting for a fixed circle.
			if GameSettings.dynamic_joystick:
				_centre = event.position
			_update_knob(event.position)
			accept_event()
		elif not event.pressed and event.index == _touch_index:
			_release()
			accept_event()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_update_knob(event.position)
		accept_event()


func _release() -> void:
	_touch_index = -1
	_axis = Vector2.ZERO
	if GameSettings.dynamic_joystick:
		_centre = size * 0.5
	axis_changed.emit(_axis)
	queue_redraw()


func _update_knob(pos: Vector2) -> void:
	var offset := pos - _centre
	var limit := base_radius * max_travel
	if offset.length() > limit:
		offset = offset.normalized() * limit
	_knob = _centre + offset

	var raw := offset / limit
	var dead: float = GameSettings.joystick_dead_zone
	var mag := raw.length()
	if mag < dead:
		_axis = Vector2.ZERO
	else:
		# Rescale past the dead zone so the stick still reaches full tilt.
		var scaled := (mag - dead) / (1.0 - dead)
		# Screen Y grows downward; movement forward is -Y on screen.
		_axis = Vector2(raw.normalized().x, -raw.normalized().y) * clampf(scaled, 0.0, 1.0)

	axis_changed.emit(_axis)
	queue_redraw()


func _process(delta: float) -> void:
	var want_alpha := active_alpha if _touch_index != -1 else idle_alpha
	var t := 1.0 - exp(-10.0 * delta)
	var new_alpha := lerpf(_alpha, want_alpha, t)

	var needs_redraw := not is_equal_approx(new_alpha, _alpha)
	_alpha = new_alpha

	if _touch_index == -1 and _knob.distance_to(_centre) > 0.5:
		_knob = _knob.lerp(_centre, 1.0 - exp(-return_speed * delta))
		needs_redraw = true

	if needs_redraw:
		queue_redraw()


func _draw() -> void:
	var ring := Color(1, 1, 1, _alpha)
	var fill := Color(0.08, 0.10, 0.16, _alpha * 0.55)
	draw_circle(_centre, base_radius, fill)
	draw_arc(_centre, base_radius, 0.0, TAU, 48, ring, 2.5, true)
	# Knob: solid core plus a brighter edge so it reads against any background.
	draw_circle(_knob, knob_radius, Color(0.95, 0.97, 1.0, _alpha * 0.85))
	draw_arc(_knob, knob_radius, 0.0, TAU, 32, Color(0.2, 0.6, 0.95, _alpha + 0.2), 2.0, true)


func get_axis() -> Vector2:
	return _axis

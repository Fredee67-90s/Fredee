class_name FightCamera
extends Camera2D
## Side-view fighting-game camera: keeps both fighters framed, never rotates,
## never moves for its own sake, and stops at the stage edges.

@export var fighters: Array[NodePath] = []
@export var stage_left := 0.0
@export var stage_right := 1600.0
@export var ground_y := 300.0
@export var min_zoom := 0.9
@export var max_zoom := 2.0
@export var margin := 72.0
@export var follow_speed := 7.0
@export var vertical_lift := 40.0

var _targets: Array[Node2D] = []
var _shake := 0.0
var _shake_power := 0.0


func _ready() -> void:
	for p in fighters:
		var n := get_node_or_null(p)
		if n is Node2D:
			_targets.append(n)
	make_current()


func view_bounds() -> Vector2:
	## x = left edge, y = right edge of what the camera currently shows.
	var half := float(get_viewport_rect().size.x) / (zoom.x * 2.0)
	return Vector2(global_position.x - half, global_position.x + half)


func shake(power: float, time: float) -> void:
	_shake_power = maxf(_shake_power, power)
	_shake = maxf(_shake, time)


func kick(dir: Vector2, power: float) -> void:
	## A sharp directional shove, not a tremble: the camera snaps one way and
	## springs back.  Used by the rapid clash so each exchange reads as a
	## distinct impact rather than a rumble.
	_kick = dir.normalized() * power
	_kick_life = 1.0


var _kick := Vector2.ZERO
var _kick_life := 0.0


func _process(delta: float) -> void:
	if _targets.is_empty():
		return

	var min_x := INF
	var max_x := -INF
	var min_y := INF
	for t in _targets:
		min_x = minf(min_x, t.global_position.x)
		max_x = maxf(max_x, t.global_position.x)
		min_y = minf(min_y, t.global_position.y)

	var span := (max_x - min_x) + margin * 2.0
	var view_w := float(get_viewport_rect().size.x)
	var want_zoom := clampf(view_w / maxf(span, 1.0), min_zoom, max_zoom)

	var centre_x := (min_x + max_x) * 0.5
	var air_lift := clampf((ground_y - min_y) / 160.0, 0.0, 1.0) * vertical_lift
	var centre_y := ground_y - 60.0 - air_lift

	var half_w := view_w / (want_zoom * 2.0)
	centre_x = clampf(centre_x, stage_left + half_w, maxf(stage_left + half_w, stage_right - half_w))

	var target := Vector2(centre_x, centre_y)
	global_position = global_position.lerp(target, clampf(follow_speed * delta, 0.0, 1.0))
	zoom = zoom.lerp(Vector2(want_zoom, want_zoom), clampf(follow_speed * delta, 0.0, 1.0))

	var off := Vector2.ZERO
	if _shake > 0.0:
		_shake -= delta
		var amp := _shake_power * (_shake / 0.25)
		off += Vector2(randf_range(-amp, amp), randf_range(-amp, amp))
		if _shake <= 0.0:
			_shake_power = 0.0
	if _kick_life > 0.0:
		_kick_life = maxf(0.0, _kick_life - delta * 9.0)
		# snap out, spring back
		off += _kick * sin(_kick_life * PI) * _kick_life
	offset = off

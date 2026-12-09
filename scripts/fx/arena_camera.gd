class_name ArenaCamera
extends Camera2D
## Frames both fighters and adds impact shake.
##
## Pixel-art stability matters here: the camera is smoothed in float space but
## its final position is snapped to whole pixels, otherwise the whole scene
## shimmers as it drifts across sub-pixel offsets.

@export var targets: Array[NodePath] = []
@export var follow_lag: float = 6.0
@export var padding: Vector2 = Vector2(90.0, 70.0)
@export var min_zoom: float = 1.0
@export var max_zoom: float = 2.0
@export var zoom_lag: float = 3.5
@export var shake_decay: float = 9.0

var _targets: Array[Node2D] = []
var _shake_strength: float = 0.0
var _base_position: Vector2 = Vector2.ZERO
## While > 0 the camera abandons auto-framing and pushes in on a fixed point,
## matching the hard close-in the reference footage uses at contact.
var _focus_weight: float = 0.0
var _focus_point: Vector2 = Vector2.ZERO
var _focus_zoom: float = 1.0


func _ready() -> void:
	for path in targets:
		var n := get_node_or_null(path) as Node2D
		if n != null:
			_targets.append(n)
	if not _targets.is_empty():
		_base_position = _midpoint()
		global_position = _base_position
	make_current()


func add_target(node: Node2D) -> void:
	if node != null and not _targets.has(node):
		_targets.append(node)


func shake(strength: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)


## Push in on the clash. weight 0..1, zoom_level in camera zoom units.
func focus_on(point: Vector2, zoom_level: float = 1.8, weight: float = 1.0) -> void:
	_focus_point = point
	_focus_zoom = zoom_level
	_focus_weight = clampf(weight, 0.0, 1.0)


func release_focus() -> void:
	_focus_weight = 0.0


func _process(delta: float) -> void:
	if _targets.is_empty():
		return

	var aim: Vector2 = _midpoint()
	var lag: float = follow_lag
	if _focus_weight > 0.0:
		aim = aim.lerp(_focus_point, _focus_weight)
		lag = follow_lag * 2.0
	_base_position = _base_position.lerp(aim, clampf(lag * delta, 0.0, 1.0))

	# Keep both fighters framed; pull back as they separate.
	var span := _span() + padding * 2.0
	var vp := get_viewport_rect().size
	var needed: float = maxf(span.x / maxf(vp.x, 1.0), span.y / maxf(vp.y, 1.0))
	var desired_zoom: float = clampf(1.0 / maxf(needed, 0.001), min_zoom, max_zoom)
	var zoom_rate: float = zoom_lag
	if _focus_weight > 0.0:
		desired_zoom = lerpf(desired_zoom, _focus_zoom, _focus_weight)
		zoom_rate = zoom_lag * 2.5
	zoom = zoom.lerp(Vector2.ONE * desired_zoom, clampf(zoom_rate * delta, 0.0, 1.0))

	var offset_shake := Vector2.ZERO
	if _shake_strength > 0.01:
		offset_shake = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength) * 0.6
		)
		_shake_strength = move_toward(_shake_strength, 0.0, shake_decay * delta)
	else:
		_shake_strength = 0.0

	global_position = (_base_position + offset_shake).round()


func _midpoint() -> Vector2:
	var sum := Vector2.ZERO
	for t in _targets:
		sum += t.global_position
	return sum / float(_targets.size())


func _span() -> Vector2:
	if _targets.size() < 2:
		return Vector2.ZERO
	var min_p := _targets[0].global_position
	var max_p := min_p
	for t in _targets:
		min_p = min_p.min(t.global_position)
		max_p = max_p.max(t.global_position)
	return (max_p - min_p).abs()

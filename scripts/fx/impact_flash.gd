extends Node2D
## Generic impact burst: an expanding shockwave ring plus radial speed lines.
## Procedural geometry, deliberately character-agnostic — it reads as force,
## and is reusable for any future fighter.

@export var lifetime: float = 0.26
@export var max_radius: float = 44.0
@export var ring_colour: Color = Color(1.0, 0.97, 0.85, 1.0)
@export var line_count: int = 9
## Flattened vertically to sit correctly on the angled arena floor plane.
@export var perspective_y_scale: float = 0.62

var _elapsed: float = 0.0
var _angles: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	z_index = 50
	for i in range(line_count):
		_angles.append(randf() * TAU)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= lifetime:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = clampf(_elapsed / lifetime, 0.0, 1.0)
	var radius: float = ease(t, 0.35) * max_radius
	var alpha: float = 1.0 - t

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, perspective_y_scale))

	var col := ring_colour
	col.a = alpha
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, col, maxf(3.0 * (1.0 - t), 0.8), true)

	var inner := ring_colour
	inner.a = alpha * 0.55
	draw_arc(Vector2.ZERO, radius * 0.55, 0.0, TAU, 24, inner, maxf(2.0 * (1.0 - t), 0.6), true)

	for angle in _angles:
		var dir := Vector2(cos(angle), sin(angle))
		var line_col := ring_colour
		line_col.a = alpha * 0.8
		draw_line(dir * radius * 0.7, dir * (radius * 1.25), line_col, maxf(2.0 * (1.0 - t), 0.5), true)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

extends Node2D
## The shockwave where two sprinting fighters meet.  Pure geometry drawn in
## code - an expanding ring, a column of light up the contact line, and a few
## streaks thrown outward.  Nothing here touches the character sprites.

var life := 0.0
var max_life := 0.45
var _streaks: Array[Vector2] = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in 10:
		var a := rng.randf_range(0.0, TAU)
		_streaks.append(Vector2(cos(a), sin(a) * 0.55) * rng.randf_range(0.7, 1.0))


func _process(delta: float) -> void:
	life += delta
	if life >= max_life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := life / max_life
	var fade := 1.0 - t

	# column of light along the line of contact, tallest at the moment of impact
	var col_h := 150.0 * (0.45 + 0.55 * fade)
	var col_w := maxf(1.0, 9.0 * fade * fade)
	draw_rect(Rect2(-col_w * 0.5, -col_h, col_w, col_h * 1.25),
		Color(1.0, 1.0, 1.0, fade * 0.85))
	draw_rect(Rect2(-col_w * 1.6, -col_h * 0.8, col_w * 3.2, col_h),
		Color(0.75, 0.9, 1.0, fade * 0.25))

	# ring pushing out along the ground
	var r := 18.0 + 120.0 * ease(t, 0.35)
	var pts := PackedVector2Array()
	for i in 33:
		var a := TAU * float(i) / 32.0
		pts.append(Vector2(cos(a) * r, sin(a) * r * 0.34))
	draw_polyline(pts, Color(1.0, 1.0, 1.0, fade * 0.7), maxf(1.0, 3.0 * fade), true)

	# streaks thrown off the impact
	for d in _streaks:
		var inner := d * r * 0.55
		var outer := d * r * (0.85 + 0.3 * t)
		draw_line(inner, outer, Color(0.9, 0.96, 1.0, fade * 0.8), maxf(1.0, 2.5 * fade))

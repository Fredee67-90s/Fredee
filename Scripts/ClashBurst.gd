extends Node2D
## The shockwave where two sprinting fighters meet.  Pure geometry drawn in
## code - an expanding ring, a column of light up the contact line, and a few
## streaks thrown outward.  Nothing here touches the character sprites.

var life := 0.0
var max_life := 0.45
var hold := 0.0            ## how long the fighters stay locked
var _streaks: Array[Vector2] = []


func setup(hold_time: float) -> void:
	## The burst outlives the impact so the locked fighters are not left
	## standing in a bare frame for the whole hold.
	hold = hold_time
	max_life = 0.45 + hold_time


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
	# The impact itself plays out over the first 0.45s; whatever hold follows
	# is carried by a slow glow and a drifting shimmer, not a frozen flash.
	var impact := minf(life / 0.45, 1.0)
	var t := impact
	var fade := 1.0 - impact
	if hold > 0.0 and life > 0.45:
		var h := (life - 0.45) / hold
		_draw_strain(1.0 - clampf(h, 0.0, 1.0))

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


func _draw_strain(amount: float) -> void:
	## A low glow and a few rising motes while the two are locked together.
	if amount <= 0.0:
		return
	var pulse := 0.55 + 0.45 * sin(life * 14.0)
	draw_circle(Vector2.ZERO, 26.0 * amount * (0.9 + 0.2 * pulse),
		Color(0.85, 0.95, 1.0, 0.16 * amount * pulse))
	var col_h := 64.0 * amount
	draw_rect(Rect2(-1.5, -col_h, 3.0, col_h * 1.2),
		Color(1.0, 1.0, 1.0, 0.35 * amount * pulse))
	for i in _streaks.size():
		var d: Vector2 = _streaks[i]
		var rise := fmod(life * 52.0 + float(i) * 13.0, 70.0)
		var a := amount * (1.0 - rise / 70.0) * 0.6
		draw_circle(Vector2(d.x * 26.0, -rise), 1.6, Color(0.95, 0.99, 1.0, a))

extends Node2D
## The mark where two rapid attacks intercept each other.  Deliberately
## unlike the sprint clash burst: no ring, no column, no lingering glow -
## just a pair of crossed streaks and a hard flash, over in a few frames,
## because one of these fires on every beat of an exchange.

var life := 0.0
var max_life := 0.14
var power := 1.0
var angle := 0.0


func setup(strength: float, beat: int) -> void:
	power = strength
	max_life = 0.10 + 0.05 * strength
	# Each exchange crosses at a different angle, so a run of them reads as
	# a flurry rather than the same picture stamped over and over.
	angle = float(beat) * 0.7 + 0.35


func _process(delta: float) -> void:
	life += delta
	if life >= max_life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := life / max_life
	var fade := 1.0 - t
	var r := (14.0 + 20.0 * power) * (0.6 + 0.5 * t)
	var col := Color(1.0, 0.98, 0.88, fade)
	var edge := Color(0.65, 0.85, 1.0, fade * 0.7)

	# two crossed streaks: the two attacks meeting
	for i in 2:
		var a := angle + (PI * 0.5) * float(i)
		var d := Vector2(cos(a), sin(a) * 0.8)
		draw_line(-d * r, d * r, col, maxf(1.0, 3.0 * fade))
		draw_line(-d * r * 1.25, d * r * 1.25, edge, maxf(1.0, 1.5 * fade))

	# a hard flash at the point of contact, gone almost at once
	var flash := fade * fade
	draw_circle(Vector2.ZERO, r * 0.3 * flash, Color(1, 1, 1, flash))

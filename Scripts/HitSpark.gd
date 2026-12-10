class_name HitSpark
extends Node2D
## A short impact mark drawn at the point of contact.  Deliberately small:
## it marks where the hit landed without recolouring the character.

var life := 0.0
var max_life := 0.13
var power := 1.0
var blocked := false
var _rays: Array[Vector2] = []


func setup(strength: float, was_blocked: bool) -> void:
	power = strength
	blocked = was_blocked
	max_life = 0.10 + 0.05 * strength
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in (4 if was_blocked else 6):
		var a := rng.randf_range(0.0, TAU)
		_rays.append(Vector2(cos(a), sin(a) * 0.7))


func _process(delta: float) -> void:
	life += delta
	if life >= max_life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := life / max_life
	var fade := 1.0 - t
	var col := Color(0.55, 0.78, 1.0, fade) if blocked else Color(1.0, 0.92, 0.62, fade)
	var r := (5.0 + 16.0 * power) * (0.35 + t * 0.9)
	for d in _rays:
		var inner := d * r * 0.35
		var outer := d * r
		draw_line(inner, outer, col, maxf(1.0, 2.0 * fade))
	draw_circle(Vector2.ZERO, r * 0.3 * fade, Color(col.r, col.g, col.b, fade * 0.65))

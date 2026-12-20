extends Node
##
## Autoload: cinematic combat effects. Muzzle flashes, tracers, shell
## casings, impact sparks, blood puffs, screen shake and damage numbers.
##
## Everything is drawn with primitives so it costs nothing to ship and does
## not depend on any art being present.
##

var _camera: Camera2D = null
var _shake_amount: float = 0.0
var _shake_decay: float = 7.0
var _noise_t: float = 0.0
var _layer: Node2D = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func bind(camera: Camera2D, fx_layer: Node2D) -> void:
	_camera = camera
	_layer = fx_layer


func _process(delta: float) -> void:
	if _camera == null:
		return
	if _shake_amount > 0.001:
		_noise_t += delta * 40.0
		var off := Vector2(
			sin(_noise_t * 1.7) + sin(_noise_t * 3.1) * 0.5,
			cos(_noise_t * 2.3) + cos(_noise_t * 4.7) * 0.5)
		_camera.offset = off * _shake_amount
		_shake_amount = move_toward(_shake_amount, 0.0, _shake_decay * delta * _shake_amount + 0.05)
	elif _camera.offset != Vector2.ZERO:
		_camera.offset = _camera.offset.lerp(Vector2.ZERO, 0.4)


func shake(amount: float) -> void:
	_shake_amount = maxf(_shake_amount, amount)


func _spawn(node: Node2D, at: Vector2) -> void:
	var parent: Node = _layer if _layer != null else get_tree().current_scene
	if parent == null:
		node.queue_free()
		return
	parent.add_child(node)
	node.global_position = at


func muzzle_flash(at: Vector2, angle: float, scale: float = 1.0) -> void:
	var f := _Flash.new()
	f.rotation = angle
	f.flash_scale = scale
	_spawn(f, at)
	shake(1.6 * scale)


func tracer(from: Vector2, to: Vector2, color: Color = Color(1.0, 0.92, 0.65)) -> void:
	var t := _Tracer.new()
	t.a = from
	t.b = to
	t.tint = color
	_spawn(t, Vector2.ZERO)


func shell(at: Vector2, dir: int) -> void:
	var s := _Shell.new()
	s.vel = Vector2(-dir * randf_range(40, 90), randf_range(-230, -170))
	s.spin = randf_range(-14, 14)
	_spawn(s, at)


func impact(at: Vector2, normal: Vector2 = Vector2.UP, color: Color = Color(0.95, 0.85, 0.6)) -> void:
	var b := _Burst.new()
	b.setup(10, color, normal, 150.0, 0.28)
	_spawn(b, at)
	shake(0.9)


func blood(at: Vector2, dir: Vector2) -> void:
	var b := _Burst.new()
	b.setup(16, Color(0.62, 0.08, 0.1), dir, 240.0, 0.45)
	_spawn(b, at)


func dust(at: Vector2, dir: Vector2 = Vector2.UP) -> void:
	var b := _Burst.new()
	b.setup(7, Color(0.72, 0.70, 0.66, 0.65), dir, 70.0, 0.4)
	_spawn(b, at)


func damage_number(at: Vector2, amount: float, crit: bool = false) -> void:
	var l := Label.new()
	l.text = str(int(round(amount)))
	l.z_index = 200
	l.add_theme_font_size_override("font_size", 20 if crit else 15)
	l.add_theme_color_override("font_color", Color(1, 0.84, 0.3) if crit else Color(1, 1, 1))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 4)
	var holder := Node2D.new()
	holder.add_child(l)
	l.position = Vector2(-10, -10)
	_spawn(holder, at + Vector2(randf_range(-6, 6), -14))
	var tw := holder.create_tween()
	tw.set_parallel(true)
	tw.tween_property(holder, "position:y", holder.position.y - 26.0, 0.55) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.55).set_delay(0.18)
	tw.chain().tween_callback(holder.queue_free)


# --------------------------------------------------------------------------
# primitive effect nodes
# --------------------------------------------------------------------------

class _Flash extends Node2D:
	var life := 0.055
	var flash_scale := 1.0
	func _ready() -> void:
		z_index = 120
	func _process(delta: float) -> void:
		life -= delta
		if life <= 0.0:
			queue_free()
		queue_redraw()
	func _draw() -> void:
		var s := flash_scale * clampf(life / 0.055, 0.0, 1.0)
		if s <= 0.0:
			return
		draw_circle(Vector2.ZERO, 7.0 * s, Color(1, 0.95, 0.75, 0.95))
		var pts := PackedVector2Array([
			Vector2(0, -5 * s), Vector2(26 * s, 0), Vector2(0, 5 * s)])
		draw_colored_polygon(pts, Color(1, 0.86, 0.45, 0.9))
		draw_circle(Vector2(14 * s, 0), 3.5 * s, Color(1, 1, 0.9, 0.8))


class _Tracer extends Node2D:
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var tint := Color(1, 0.92, 0.65)
	var life := 0.07
	func _ready() -> void:
		z_index = 115
	func _process(delta: float) -> void:
		life -= delta
		if life <= 0.0:
			queue_free()
		queue_redraw()
	func _draw() -> void:
		var t := clampf(life / 0.07, 0.0, 1.0)
		draw_line(a, b, Color(tint.r, tint.g, tint.b, 0.85 * t), maxf(1.0, 2.5 * t))


class _Shell extends Node2D:
	var vel := Vector2.ZERO
	var spin := 8.0
	var life := 1.1
	func _ready() -> void:
		z_index = 60
	func _process(delta: float) -> void:
		life -= delta
		if life <= 0.0:
			queue_free()
			return
		vel.y += 980.0 * delta
		position += vel * delta
		rotation += spin * delta
		queue_redraw()
	func _draw() -> void:
		var a := clampf(life, 0.0, 1.0)
		draw_rect(Rect2(-2.5, -1.0, 5, 2), Color(0.85, 0.7, 0.32, a))


class _Burst extends Node2D:
	var parts: Array = []
	var life := 0.4
	var max_life := 0.4
	var tint := Color.WHITE
	var gravity := 420.0

	func setup(count: int, color: Color, dir: Vector2, speed: float, duration: float) -> void:
		tint = color
		life = duration
		max_life = duration
		var base := dir.normalized() if dir.length() > 0.01 else Vector2.UP
		for i in count:
			var ang := base.angle() + randf_range(-0.9, 0.9)
			parts.append({
				"p": Vector2.ZERO,
				"v": Vector2.from_angle(ang) * speed * randf_range(0.35, 1.3),
				"r": randf_range(1.0, 2.4),
			})

	func _ready() -> void:
		z_index = 110

	func _process(delta: float) -> void:
		life -= delta
		if life <= 0.0:
			queue_free()
			return
		for p in parts:
			var v: Vector2 = p["v"]
			v.y += gravity * delta
			v *= 0.94
			p["v"] = v
			p["p"] = (p["p"] as Vector2) + v * delta
		queue_redraw()

	func _draw() -> void:
		var a := clampf(life / max_life, 0.0, 1.0)
		for p in parts:
			draw_circle(p["p"], float(p["r"]) * a, Color(tint.r, tint.g, tint.b, tint.a * a))

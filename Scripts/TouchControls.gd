extends CanvasLayer
## On-screen controls for touch devices.  Built in code so there is no scene
## to keep in step, and hidden entirely on desktop where the keyboard is used.
##
## TouchScreenButton is used rather than Control buttons because it handles
## multitouch natively: holding a direction while tapping attack has to work.

const PAD := Color(1, 1, 1, 0.26)
const PAD_DOWN := Color(1, 0.86, 0.45, 0.5)

@export var prefix := "p1"
@export var force_show := false

var _buttons: Array[TouchScreenButton] = []


func _ready() -> void:
	layer = 50
	if not force_show and not DisplayServer.is_touchscreen_available():
		hide()
		return
	var vp := get_viewport().get_visible_rect().size
	_build(vp)
	get_viewport().size_changed.connect(_on_resize)


func _on_resize() -> void:
	for b in _buttons:
		b.queue_free()
	_buttons.clear()
	_build(get_viewport().get_visible_rect().size)


func _build(vp: Vector2) -> void:
	var r: float = clampf(vp.y * 0.085, 24.0, 52.0)
	var m := r * 1.5                      # margin from the screen edge
	var cy := vp.y - m - r

	# left hand: movement
	_add("left",  Vector2(m + r, cy), r, "<")
	_add("right", Vector2(m + r * 3.4, cy), r, ">")
	_add("up",    Vector2(m + r * 2.2, cy - r * 2.2), r * 0.85, "^")
	_add("down",  Vector2(m + r * 2.2, cy + r * 1.0), r * 0.85, "v")

	# right hand: actions
	var rx := vp.x - m - r
	_add("attack", Vector2(rx - r * 2.3, cy), r * 1.05, "A")
	_add("guard",  Vector2(rx, cy - r * 1.1), r * 0.95, "G")
	_add("jump",   Vector2(rx, cy + r * 0.9), r * 0.95, "J")
	_add("dash",   Vector2(rx - r * 2.0, cy - r * 2.1), r * 0.9, "D")


func _add(action: String, at: Vector2, r: float, glyph: String) -> void:
	var b := TouchScreenButton.new()
	b.texture_normal = _disc(r, PAD, glyph)
	b.texture_pressed = _disc(r, PAD_DOWN, glyph)
	b.position = at - Vector2(r, r)
	var shape := CircleShape2D.new()
	shape.radius = r
	b.shape = shape
	b.shape_centered = true
	b.action = "%s_%s" % [prefix, action]
	b.passby_press = false
	add_child(b)
	_buttons.append(b)


func _disc(r: float, col: Color, glyph: String) -> ImageTexture:
	## A plain ring with a glyph in it - drawn here so the build carries no
	## extra art files.
	var size := int(r * 2.0)
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(size) * 0.5
	for y in size:
		for x in size:
			var d := Vector2(float(x) - c, float(y) - c).length()
			if d <= c and d >= c - maxf(2.0, r * 0.12):
				img.set_pixel(x, y, col)
			elif d < c - maxf(2.0, r * 0.12):
				img.set_pixel(x, y, Color(col.r, col.g, col.b, col.a * 0.22))
	_stamp(img, glyph, col)
	return ImageTexture.create_from_image(img)


func _stamp(img: Image, glyph: String, col: Color) -> void:
	## Minimal glyphs, drawn as line segments in normalised coordinates.
	var strokes: Array = []
	match glyph:
		"<": strokes = [[Vector2(0.62, 0.28), Vector2(0.36, 0.5)], [Vector2(0.36, 0.5), Vector2(0.62, 0.72)]]
		">": strokes = [[Vector2(0.38, 0.28), Vector2(0.64, 0.5)], [Vector2(0.64, 0.5), Vector2(0.38, 0.72)]]
		"^": strokes = [[Vector2(0.28, 0.62), Vector2(0.5, 0.36)], [Vector2(0.5, 0.36), Vector2(0.72, 0.62)]]
		"v": strokes = [[Vector2(0.28, 0.38), Vector2(0.5, 0.64)], [Vector2(0.5, 0.64), Vector2(0.72, 0.38)]]
		"A": strokes = [[Vector2(0.34, 0.70), Vector2(0.5, 0.30)], [Vector2(0.5, 0.30), Vector2(0.66, 0.70)], [Vector2(0.40, 0.56), Vector2(0.60, 0.56)]]
		"G": strokes = [[Vector2(0.66, 0.34), Vector2(0.36, 0.34)], [Vector2(0.36, 0.34), Vector2(0.36, 0.68)], [Vector2(0.36, 0.68), Vector2(0.66, 0.68)], [Vector2(0.66, 0.68), Vector2(0.66, 0.52)], [Vector2(0.66, 0.52), Vector2(0.52, 0.52)]]
		"J": strokes = [[Vector2(0.62, 0.30), Vector2(0.62, 0.62)], [Vector2(0.62, 0.62), Vector2(0.38, 0.62)], [Vector2(0.38, 0.62), Vector2(0.38, 0.50)]]
		"D": strokes = [[Vector2(0.38, 0.30), Vector2(0.38, 0.70)], [Vector2(0.38, 0.30), Vector2(0.60, 0.42)], [Vector2(0.60, 0.42), Vector2(0.60, 0.58)], [Vector2(0.60, 0.58), Vector2(0.38, 0.70)]]
	var n := img.get_width()
	var ink := Color(1, 1, 1, minf(1.0, col.a * 2.6))
	for seg in strokes:
		var a: Vector2 = seg[0] * float(n)
		var b: Vector2 = seg[1] * float(n)
		var steps := int(maxf(a.distance_to(b), 1.0)) * 2
		for i in steps + 1:
			var p := a.lerp(b, float(i) / float(steps))
			for oy in range(-1, 2):
				for ox in range(-1, 2):
					var px := int(p.x) + ox
					var py := int(p.y) + oy
					if px >= 0 and px < n and py >= 0 and py < n:
						img.set_pixel(px, py, ink)

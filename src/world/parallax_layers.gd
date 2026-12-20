class_name ParallaxLayers
extends ParallaxBackground
##
## The "2.5D" of the look: several scrolling depth planes drawn with
## primitives, each at a different scroll rate, with haze and colour shift
## with distance so the side-scrolling plane reads as a slice of a city.
##

const PALETTE := [
	Color("#141821"),   # far skyline
	Color("#1b2130"),   # mid towers
	Color("#232b3d"),   # near blocks
	Color("#2c3448"),   # foreground pillars
]


func build(world_width: float) -> void:
	var depths := [0.12, 0.28, 0.5, 0.78]
	for i in depths.size():
		var layer := ParallaxLayer.new()
		layer.motion_scale = Vector2(depths[i], depths[i] * 0.3)
		layer.motion_mirroring = Vector2(world_width, 0)
		add_child(layer)

		var plane := _Plane.new()
		plane.tint = PALETTE[i]
		plane.depth = i
		plane.span = world_width
		plane.base_y = 120.0 + i * 60.0
		plane.z_index = -50 + i
		layer.add_child(plane)

	# A soft vignette plane close to the camera.
	var haze := ParallaxLayer.new()
	haze.motion_scale = Vector2(0.95, 0.9)
	add_child(haze)


class _Plane extends Node2D:
	var tint := Color.BLACK
	var depth := 0
	var span := 4000.0
	var base_y := 140.0
	var _rng := RandomNumberGenerator.new()

	func _ready() -> void:
		_rng.seed = 9173 + depth * 77
		queue_redraw()

	func _draw() -> void:
		var x := -span * 0.5
		var seed_rng := RandomNumberGenerator.new()
		seed_rng.seed = _rng.seed
		while x < span * 1.5:
			var w := seed_rng.randf_range(60.0, 190.0) * (1.0 + depth * 0.25)
			var h := seed_rng.randf_range(160.0, 520.0) * (1.0 - depth * 0.12)
			var r := Rect2(x, base_y - h, w, h + 400.0)
			draw_rect(r, tint)
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 3.0), tint.lightened(0.12))
			# lit windows
			if depth <= 2:
				var cols := int(w / 18.0)
				var rows := int(h / 24.0)
				for cy in rows:
					for cx in cols:
						if seed_rng.randf() < 0.14:
							var wx := r.position.x + 7 + cx * 18
							var wy := r.position.y + 10 + cy * 24
							draw_rect(Rect2(wx, wy, 5, 7),
								Color("#e8c15a").lerp(tint, 0.35 + depth * 0.15))
			x += w + seed_rng.randf_range(14.0, 70.0)

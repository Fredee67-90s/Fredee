extends SceneTree
var _p: PlayerController
func _initialize() -> void: _run()
func _run() -> void:
	var w := (load("res://scenes/training_ground.tscn") as PackedScene).instantiate()
	root.add_child(w)
	_p = w.get_node("Player")
	await process_frame
	var sh: CollisionShape3D = _p.get_node("CollisionShape3D")
	print("capsule radius %.3f height %.3f at y %.3f | floor_max_angle %.1f deg | snap %.3f | margin %.4f"
		% [sh.shape.radius, sh.shape.height, sh.position.y,
		   rad_to_deg(_p.floor_max_angle), _p.floor_snap_length, _p.safe_margin])
	print("box top = 2.00, near face z = -7.80")
	for i in 13:
		var z := -7.80 + 0.30 - i * 0.05
		await _drop(z)
	quit()
func _drop(z: float) -> void:
	_p.global_position = Vector3(0.0, 3.4, z)
	_p.velocity = Vector3.ZERO
	for i in 150:
		_p.touch_move = Vector2.ZERO
		await physics_frame
		if _p.is_on_floor() or _p.global_position.y < 0.1: break
	# Let it settle: a nudge off a corner takes a few frames to resolve.
	for i in 90:
		_p.touch_move = Vector2.ZERO
		await physics_frame
	var y := _p.global_position.y
	var tag := "on top" if y > 1.97 else ("fell to ground" if y < 0.12 else "WEDGED ON EDGE")
	print("  drop at z=%+.2f (%.2f m in from the face): rests y=%.2f on_floor=%-5s %s"
		% [z, -7.80 - z, y, str(_p.is_on_floor()), tag])

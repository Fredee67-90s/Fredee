extends SceneTree
var _p: PlayerController
var _a
func _initialize() -> void: _run()

## Which way the mesh itself faces, in its own local space, read from the
## geometry rather than assumed: the centroid of the eye surface against the
## centroid of the whole mesh. Asserting Godot's -Z convention would pass a
## model that faces the other way, which is the bug this is here to catch.
func _mesh_forward(model: Node3D) -> Vector3:
	var mi: MeshInstance3D = null
	var stack: Array[Node] = [model]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D: mi = n
		for c in n.get_children(): stack.append(c)
	var mesh := mi.mesh
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i)
		if mat == null or not str(mat.resource_name).contains("eye_dark"): continue
		var verts: PackedVector3Array = mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		var c := Vector3.ZERO
		for v in verts: c += v
		c /= verts.size()
		return Vector3(0.0, 0.0, signf(c.z))
	return Vector3(0, 0, -1)

func _run() -> void:
	var w := (load("res://scenes/training_ground.tscn") as PackedScene).instantiate()
	root.add_child(w)
	_p = w.get_node("Player")
	await process_frame
	_a = _p.get_node_or_null("AnimationTree")
	var model: Node3D = _p.get_node("ModelPivot/Model")
	var local_fwd := _mesh_forward(model)
	print("mesh faces local ", local_fwd, " (so +Z geometry, not Godot's -Z)")
	for spec in [["idle", Vector2.ZERO, false],
	             ["walk", Vector2(0.0, -0.35), false],
	             ["run", Vector2(0.0, -1.0), false],
	             ["naruto", Vector2(0.0, -1.0), true]]:
		# Clear ground: the boxes sit at z = -9 and the spawn runs into one.
		_p.global_position = Vector3(18.0, 0.05, 20.0)
		_p.velocity = Vector3.ZERO
		for i in 40:
			_p.touch_move = Vector2.ZERO
			_p.touch_naruto_held = false
			await physics_frame
		for i in 110:
			_p.touch_move = spec[1]
			_p.touch_naruto_held = spec[2]
			await physics_frame
		var ts = _a.get("parameters/speed/scale")
		var fwd := model.global_transform.basis * local_fwd
		var vel := Vector3(_p.velocity.x, 0.0, _p.velocity.z)
		var dot := 1.0 if vel.length() < 0.05 else fwd.dot(vel.normalized())
		var authored := 0.0
		match spec[0]:
			"walk": authored = _a.walk_clip_speed
			"run": authored = _a.run_clip_speed
			"naruto": authored = _a.naruto_clip_speed
		var slip := 0.0
		if authored > 0.0:
			slip = 1.0 - (authored * float(ts)) / maxf(_p.horizontal_speed(), 0.001)
		print("%-7s state=%-11s speed=%5.2f clip=%-11s scale=%4.2f faces_vel=%+.3f foot_slip=%3.0f%%"
			% [spec[0], _p.state_name(), _p.horizontal_speed(),
			   _a.current_clip(), float(ts), dot, slip * 100.0])
	quit()

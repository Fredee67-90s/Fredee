extends SceneTree

func _initialize() -> void:
	var packed: PackedScene = load("res://art/ninja.glb")
	if packed == null:
		print("FAILED to load glb")
		quit(1)
		return
	var root := packed.instantiate()
	_dump(root, 0)
	var ap := _find(root, "AnimationPlayer") as AnimationPlayer
	if ap:
		var names := ap.get_animation_list()
		print("animations: ", names)
		for n in names:
			var a := ap.get_animation(n)
			print("  %-14s len=%.4f loop=%d tracks=%d" % [n, a.length, a.loop_mode, a.get_track_count()])
	var mi := _find_type(root, "MeshInstance3D") as MeshInstance3D
	if mi:
		print("mesh surfaces:")
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			print("  %d %s" % [i, m.resource_name if m else "<none>"])
	quit()

func _dump(node: Node, depth: int) -> void:
	print("  ".repeat(depth) + node.name + " [" + node.get_class() + "]")
	for c in node.get_children():
		_dump(c, depth + 1)

func _find(node: Node, n: String) -> Node:
	if node.name == n:
		return node
	for c in node.get_children():
		var r := _find(c, n)
		if r:
			return r
	return null

func _find_type(node: Node, t: String) -> Node:
	if node.is_class(t):
		return node
	for c in node.get_children():
		var r := _find_type(c, t)
		if r:
			return r
	return null

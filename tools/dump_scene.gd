extends SceneTree
## Dev utility: prints the node tree of an imported scene.
## Usage: godot --headless --script tools/dump_scene.gd -- res://path/to.glb
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var path: String = args[0] if args.size() > 0 else "res://assets/characters/Rogue_Hooded.glb"
	var packed := load(path) as PackedScene
	if packed == null:
		print("FAILED to load ", path)
		quit(1); return
	var root := packed.instantiate()
	print("=== ", path, " ===")
	_dump(root, 0)
	var ap := _find(root, "AnimationPlayer")
	if ap:
		print("AnimationPlayer libs: ", (ap as AnimationPlayer).get_animation_library_list())
		print("clip count: ", (ap as AnimationPlayer).get_animation_list().size())
	quit(0)

func _dump(n: Node, d: int) -> void:
	var extra := ""
	if n is MeshInstance3D:
		extra = " [surfaces=%d]" % (n as MeshInstance3D).mesh.get_surface_count()
	if n is Skeleton3D:
		extra = " [bones=%d]" % (n as Skeleton3D).get_bone_count()
	print("  ".repeat(d), "- ", n.name, " (", n.get_class(), ")", extra)
	for c in n.get_children():
		_dump(c, d + 1)

func _find(n: Node, cls: String) -> Node:
	if n.get_class() == cls: return n
	for c in n.get_children():
		var f := _find(c, cls)
		if f: return f
	return null

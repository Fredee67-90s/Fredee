extends SceneTree
## Dev utility: loads the arena, poses the player, and saves a still.
## Usage: godot --rendering-driver vulkan --script tools/shot.gd -- <out.png> [plain]
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/shot.png"
	var plain := args.has("plain")
	var arena := (load("res://scenes/environments/training_arena.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	await process_frame
	var p: Node = null
	for c in arena.get_children():
		if c is CharacterBody3D: p = c
	if plain:
		print("NOTE: run with stylise_character off in the scene to compare")
	# Hold a run pose so proportions and shading are both visible.
	for i in 90:
		p.player_input.touch_move_axis = Vector2(0, 1)
		p.player_input.run_toggle = true
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(out)
	print("saved ", out, " ", img.get_width(), "x", img.get_height())
	quit(0)

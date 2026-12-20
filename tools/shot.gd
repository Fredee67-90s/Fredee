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
	# Run for a while, swinging the camera round to a side-on view so the
	# proportions and the run pose are both legible.
	for i in 150:
		p.player_input.touch_move_axis = Vector2(0, 1)
		p.player_input.run_toggle = true
		if i > 30:
			p.player_input.look_delta += Vector2(5.0, 0.0)
		await process_frame
	# Close-up so the character is actually legible in the still.
	var arm := p.get_node_or_null("CameraPivot/SpringArm3D") as SpringArm3D
	if arm: arm.spring_length = 1.9
	var piv := p.get_node_or_null("CameraPivot") as Node3D
	for i in 30:
		await process_frame
	var skel: Skeleton3D = null
	for n in [p.get_node_or_null("VisualRoot/CharacterModel/Ninja/Skeleton3D")]:
		if n: skel = n
	if skel:
		for b in ["upperarm.l", "lowerarm.l", "upperleg.l", "hips"]:
			var bi := skel.find_bone(b)
			print("[bone] %s rest=%s pose=%s" % [b,
				skel.get_bone_rest(bi).origin, skel.get_bone_pose_position(bi)])
			print("       rest_rot=%s pose_rot=%s" % [
				skel.get_bone_rest(bi).basis.get_euler(), skel.get_bone_pose_rotation(bi).get_euler()])
	var body := p.get_node_or_null("VisualRoot/CharacterModel/Ninja/Skeleton3D/Body") as MeshInstance3D
	if body:
		print("[skin] skin=", body.skin, " skeleton_path=", body.skeleton,
			" binds=", (body.skin.get_bind_count() if body.skin else -1))
		if body.skin and body.skin.get_bind_count() > 0:
			print("[skin] bind0 name=", body.skin.get_bind_name(0), " bone=", body.skin.get_bind_bone(0))
			print("[skin] bind5 name=", body.skin.get_bind_name(5), " bone=", body.skin.get_bind_bone(5))
		var fmt: int = body.mesh.surface_get_format(0)
		print("[fmt] bones=", bool(fmt & Mesh.ARRAY_FORMAT_BONES),
			" weights=", bool(fmt & Mesh.ARRAY_FORMAT_WEIGHTS),
			" raw=", fmt)
		var arr: Array = body.mesh.surface_get_arrays(0)
		print("[fmt] bone_arr_size=", (arr[Mesh.ARRAY_BONES].size() if arr[Mesh.ARRAY_BONES] != null else -1),
			" weight_arr_size=", (arr[Mesh.ARRAY_WEIGHTS].size() if arr[Mesh.ARRAY_WEIGHTS] != null else -1),
			" verts=", arr[Mesh.ARRAY_VERTEX].size())
		if arr[Mesh.ARRAY_BONES] != null and arr[Mesh.ARRAY_BONES].size() >= 8:
			print("[fmt] first bones=", Array(arr[Mesh.ARRAY_BONES]).slice(0, 8),
				" first weights=", Array(arr[Mesh.ARRAY_WEIGHTS]).slice(0, 8))
		var mat := body.mesh.surface_get_material(0)
		print("[mat] surface0=", mat, " albedo=", (mat as BaseMaterial3D).albedo_color if mat is BaseMaterial3D else "n/a")
	if OS.get_cmdline_user_args().has("directplay"):
		var tr2 := p.get_node("VisualRoot/AnimationTree") as AnimationTree
		tr2.active = false
		var ap2 := p.get_node("VisualRoot/CharacterModel/AnimationPlayer") as AnimationPlayer
		ap2.play("Running_A")
		ap2.seek(0.4, true)
		for i in 8:
			await process_frame
		print("[direct] playing=", ap2.current_animation, " pos=", ap2.current_animation_position)
	# Decisive skinning test: silence the animation tree and crank one bone.
	# If the mesh does not follow, skinning is broken rather than animation.
	if OS.get_cmdline_user_args().has("bonetest") and skel:
		var tr := p.get_node("VisualRoot/AnimationTree") as AnimationTree
		tr.active = false
		var bi := skel.find_bone("upperarm.l")
		skel.set_bone_pose_rotation(bi, skel.get_bone_rest(bi).basis.get_rotation_quaternion()
			* Quaternion(Vector3.RIGHT, deg_to_rad(90)))
		var bj := skel.find_bone("upperleg.l")
		skel.set_bone_pose_rotation(bj, skel.get_bone_rest(bj).basis.get_rotation_quaternion()
			* Quaternion(Vector3.RIGHT, deg_to_rad(70)))
		for i in 6:
			await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(out)
	print("saved ", out, " ", img.get_width(), "x", img.get_height())
	quit(0)

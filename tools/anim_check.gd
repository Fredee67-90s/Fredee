extends SceneTree
## Dev check: loads the player, reports whether the AnimationTree actually
## resolves its bone tracks, and samples movement over a few seconds.
func _initialize() -> void:
	var arena := (load("res://scenes/environments/training_arena.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	await process_frame
	await process_frame
	var p := arena.get_node_or_null("Player")
	if p == null:
		for c in arena.get_children():
			if c is CharacterBody3D: p = c
	var tree_node := p.get_node("VisualRoot/AnimationTree") as AnimationTree
	var ap := p.get_node("VisualRoot/CharacterModel/AnimationPlayer") as AnimationPlayer
	var skel := p.get_node("VisualRoot/CharacterModel/Rig/Skeleton3D") as Skeleton3D

	print("AnimationTree.active       = ", tree_node.active)
	print("AnimationTree.root_node    = ", tree_node.root_node, "  -> resolves to: ",
			tree_node.get_node_or_null(tree_node.root_node))
	print("AnimationPlayer.root_node  = ", ap.root_node, "  -> resolves to: ",
			ap.get_node_or_null(ap.root_node))
	print("AnimationTree.anim_player  = ", tree_node.anim_player)
	print("has Ninja_Run              = ", ap.has_animation("Ninja_Run"))
	var idle := ap.get_animation("Idle")
	print("Idle track[0] path         = ", idle.track_get_path(0))
	print("Idle loop mode             = ", idle.loop_mode)

	# Does a bone actually move?
	var bone := skel.find_bone("upperleg.l")
	var samples := []
	for i in 40:
		await process_frame
		samples.append(skel.get_bone_pose_rotation(bone))
	var moved := false
	for q in samples:
		if q.angle_to(samples[0]) > 0.001: moved = true
	print("upperleg.l pose changes    = ", moved)
	quit(0)

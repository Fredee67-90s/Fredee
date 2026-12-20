class_name AnimationSource
extends RefCounted
## Supplies our generated ninja with the CC0 clip library.
##
## assets/characters/ninja_base.glb carries a mesh and a skeleton but no
## animation; the clips live in the KayKit pack. Both share bone names,
## hierarchy and local axes, so the rotations transfer with no retargeting --
## but the clips also animate bone POSITION, which encodes the pack's chibi
## limb lengths. Those tracks are rescaled by exactly the factors
## tools/build_ninja.py used to build the skeleton, so the motion drives our
## proportions instead of snapping back to the pack's.
##
## Keep SEGMENT_SCALE in step with SCALE in tools/build_ninja.py.

const CLIP_LIBRARY := "res://assets/characters/Rogue_Hooded.glb"

const SEGMENT_SCALE := {
	"hips": Vector3(2.20, 2.20, 2.20),
	"spine": Vector3(0.99, 0.99, 0.99),
	"chest": Vector3(0.667, 0.667, 0.667),
	"head": Vector3(0.632, 0.632, 0.632),

	"upperleg.l": Vector3(0.55, 0.50, 1.0), "upperleg.r": Vector3(0.55, 0.50, 1.0),
	"lowerleg.l": Vector3(1.98, 1.98, 1.98), "lowerleg.r": Vector3(1.98, 1.98, 1.98),
	"foot.l": Vector3(2.74, 2.74, 2.74), "foot.r": Vector3(2.74, 2.74, 2.74),
	"toes.l": Vector3(1.30, 1.30, 1.30), "toes.r": Vector3(1.30, 1.30, 1.30),

	"upperarm.l": Vector3(0.85, 0.90, 1.0), "upperarm.r": Vector3(0.85, 0.90, 1.0),
	"lowerarm.l": Vector3(1.16, 1.16, 1.16), "lowerarm.r": Vector3(1.16, 1.16, 1.16),
	"wrist.l": Vector3(0.96, 0.96, 0.96), "wrist.r": Vector3(0.96, 0.96, 0.96),
	"hand.l": Vector3(1.08, 1.08, 1.08), "hand.r": Vector3(1.08, 1.08, 1.08),
}

## How much longer our legs are than the pack's, hip to ankle. The animation
## clips' stride scales with this, so the speed ladder must too or the feet
## will slide.
const LEG_SCALE := 2.28


## Builds an AnimationPlayer for `model_root`, loaded with the rescaled library.
static func attach(model_root: Node, skeleton: Skeleton3D) -> AnimationPlayer:
	var packed := load(CLIP_LIBRARY) as PackedScene
	if packed == null:
		push_error("AnimationSource: cannot load %s" % CLIP_LIBRARY)
		return null

	var donor := packed.instantiate()
	var donor_player := _find_player(donor)
	if donor_player == null:
		push_error("AnimationSource: no AnimationPlayer in the clip library.")
		donor.queue_free()
		return null

	var prefix := _skeleton_prefix(model_root, skeleton)
	var lib := AnimationLibrary.new()
	for clip_name in donor_player.get_animation_list():
		var anim: Animation = donor_player.get_animation(clip_name).duplicate(true)
		_rescale(anim)
		_repath(anim, prefix)
		lib.add_animation(clip_name, anim)

	donor.queue_free()

	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	model_root.add_child(player)
	# Tracks are written relative to the model root, which is this node's
	# parent. NodePath(".") would resolve to the AnimationPlayer itself.
	player.root_node = NodePath("..")
	player.add_animation_library("", lib)
	return player


## Rewrites each bone's local offset so it matches our limb lengths.
static func _rescale(anim: Animation) -> void:
	for i in anim.get_track_count():
		if anim.track_get_type(i) != Animation.TYPE_POSITION_3D:
			continue
		var path := str(anim.track_get_path(i))
		var bone := path.substr(path.rfind(":") + 1)
		if not SEGMENT_SCALE.has(bone):
			continue
		var s: Vector3 = SEGMENT_SCALE[bone]
		for k in anim.track_get_key_count(i):
			var v: Vector3 = anim.track_get_key_value(i, k)
			anim.track_set_key_value(i, k, v * s)


## The donor's tracks are addressed as "Rig/Skeleton3D:bone"; ours may sit at a
## different path inside the generated model.
static func _repath(anim: Animation, prefix: String) -> void:
	for i in anim.get_track_count():
		var path := str(anim.track_get_path(i))
		var colon := path.rfind(":")
		if colon <= 0:
			continue
		anim.track_set_path(i, NodePath("%s:%s" % [prefix, path.substr(colon + 1)]))


static func _skeleton_prefix(model_root: Node, skeleton: Skeleton3D) -> String:
	return str(model_root.get_path_to(skeleton))


static func _find_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for c in node.get_children():
		var f := _find_player(c)
		if f:
			return f
	return null

class_name NinjaAppearance
extends RefCounted
## Art-direction pass applied to the character model at load time.
##
## Two jobs, both aimed at the brief's "anime proportions, anime shading, no
## primitive block characters":
##
## 1. PROPORTIONS. The CC0 character pack is deliberately chibi -- roughly 3.5
##    heads tall with a huge head and stubby limbs. Every clip animates bone
##    POSITION and SCALE as well as rotation, so editing the skeleton's rest
##    pose does nothing: the animation overwrites it on frame one. Instead the
##    position tracks are rescaled. A bone's position track is its offset from
##    its parent, so multiplying it lengthens that limb segment consistently
##    across every frame of every clip, leaving the rotations -- and therefore
##    the authored motion -- untouched.
##
## 2. SHADING. Replaces the pack's plain materials with a cel shader plus an
##    inked outline pass, keeping the original albedo texture.

## Multiplier per bone, applied to that bone's offset from its parent.
## Tuned to move the silhouette from chibi toward heroic without stretching the
## low-poly mesh far enough to break it.
const SEGMENT_SCALE := {
	"lowerleg.l": 1.34, "lowerleg.r": 1.34,   # thigh length
	"foot.l": 1.34, "foot.r": 1.34,           # shin length
	"lowerarm.l": 1.20, "lowerarm.r": 1.20,   # upper arm
	"wrist.l": 1.20, "wrist.r": 1.20,         # forearm
	"spine": 1.14, "chest": 1.14,             # torso
	"head": 1.12,                             # neck
}

## The head is scaled down rather than moved; this is the single biggest lever
## on whether a character reads as chibi or not.
const HEAD_SCALE := 0.74
const HEAD_BONE := "head"

const TOON_SHADER := preload("res://assets/materials/toon_character.gdshader")
const OUTLINE_SHADER := preload("res://assets/materials/outline.gdshader")


## Returns how far the model must be raised so the feet still meet the ground
## after the legs are lengthened.
static func apply_proportions(anim_player: AnimationPlayer, skeleton: Skeleton3D) -> float:
	if anim_player == null or skeleton == null:
		return 0.0

	var prefix := _skeleton_prefix(anim_player)
	if prefix.is_empty():
		push_warning("NinjaAppearance: no skeleton tracks found; proportions unchanged.")
		return 0.0

	for clip_name in anim_player.get_animation_list():
		var anim := anim_player.get_animation(clip_name)
		if anim == null:
			continue
		_rescale_clip(anim, prefix)

	return _leg_lengthening(skeleton)


static func _rescale_clip(anim: Animation, prefix: String) -> void:
	for bone_name in SEGMENT_SCALE:
		var factor: float = SEGMENT_SCALE[bone_name]
		var track := anim.find_track(NodePath("%s:%s" % [prefix, bone_name]), Animation.TYPE_POSITION_3D)
		if track == -1:
			continue
		for k in anim.track_get_key_count(track):
			var v: Vector3 = anim.track_get_key_value(track, k)
			anim.track_set_key_value(track, k, v * factor)

	var head_track := anim.find_track(NodePath("%s:%s" % [prefix, HEAD_BONE]), Animation.TYPE_SCALE_3D)
	if head_track != -1:
		for k in anim.track_get_key_count(head_track):
			var s: Vector3 = anim.track_get_key_value(head_track, k)
			anim.track_set_key_value(head_track, k, s * HEAD_SCALE)


## Thigh + shin length in the rest pose, times how much they grew.
static func _leg_lengthening(skeleton: Skeleton3D) -> float:
	var hip := skeleton.find_bone("upperleg.l")
	var knee := skeleton.find_bone("lowerleg.l")
	var ankle := skeleton.find_bone("foot.l")
	if hip == -1 or knee == -1 or ankle == -1:
		return 0.0
	var thigh := skeleton.get_bone_rest(knee).origin.length()
	var shin := skeleton.get_bone_rest(ankle).origin.length()
	var grow_thigh: float = thigh * (float(SEGMENT_SCALE.get("lowerleg.l", 1.0)) - 1.0)
	var grow_shin: float = shin * (float(SEGMENT_SCALE.get("foot.l", 1.0)) - 1.0)
	return grow_thigh + grow_shin


static func _skeleton_prefix(anim_player: AnimationPlayer) -> String:
	for clip_name in anim_player.get_animation_list():
		var anim := anim_player.get_animation(clip_name)
		for i in anim.get_track_count():
			if anim.track_get_type(i) != Animation.TYPE_ROTATION_3D:
				continue
			var path := str(anim.track_get_path(i))
			var colon := path.rfind(":")
			if colon > 0:
				return path.substr(0, colon)
	return ""


## Rebuilds each skinned mesh's bind matrices from the skeleton's own rest.
##
## Our generated model writes its own inverseBindMatrices, and any disagreement
## between those and the imported rest leaves limbs stuck at their bind
## orientation while the rest of the body animates. The mesh is authored in
## rest-global space, so deriving the skin from the rest pose is exactly right
## and removes the chance of a mismatch.
static func rebind_skin(skeleton: Skeleton3D) -> void:
	if skeleton == null:
		return
	var skin := skeleton.create_skin_from_rest_transforms()
	for child in skeleton.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).skin = skin


## Swaps every surface onto the cel shader, carrying the pack's albedo texture
## over, and hangs an outline pass off it.
static func apply_toon_shading(model_root: Node, outline_thickness: float = 0.014) -> void:
	for mesh in _all_meshes(model_root):
		var mesh_res := mesh.mesh
		if mesh_res == null:
			continue
		for s in mesh_res.get_surface_count():
			var source := mesh.get_active_material(s)
			var albedo: Texture2D = null
			var tint := Color.WHITE
			if source is StandardMaterial3D:
				albedo = (source as StandardMaterial3D).albedo_texture
				tint = (source as StandardMaterial3D).albedo_color
			elif source is BaseMaterial3D:
				tint = (source as BaseMaterial3D).albedo_color

			var toon := ShaderMaterial.new()
			toon.shader = TOON_SHADER
			toon.set_shader_parameter("base_tint", tint)
			toon.set_shader_parameter("use_texture", albedo != null)
			if albedo:
				toon.set_shader_parameter("albedo_tex", albedo)

			var outline := ShaderMaterial.new()
			outline.shader = OUTLINE_SHADER
			outline.set_shader_parameter("thickness", outline_thickness)
			toon.next_pass = outline

			mesh.set_surface_override_material(s, toon)


static func _all_meshes(node: Node, out: Array[MeshInstance3D] = []) -> Array[MeshInstance3D]:
	if node is MeshInstance3D:
		out.append(node)
	for c in node.get_children():
		_all_meshes(c, out)
	return out

class_name NinjaRunBuilder
extends RefCounted
## Authors the ninja run ("Naruto run") sprint cycle onto the character's rig.
##
## No freely-licensed animation pack contains a ninja run, so this derives one
## from the pack's ordinary run: the authored leg cycle, hips and foot contacts
## are kept exactly as they are — which is what preserves stride matching and
## keeps the feet from sliding — while the arms are swept straight back behind
## the body and the torso is pitched forward into the signature lean.
##
## Everything is computed from the skeleton's own rest pose, so it does not
## depend on hard-coded bone orientations and will survive a re-import or a
## different character from the same rig family.

## Clip this is derived from, and the name the result is registered under.
const SOURCE_CLIP := "Running_A"
const OUTPUT_CLIP := "Ninja_Run"

## Bones whose rotation is replaced outright by the swept-back pose.
const ARM_BONES := ["upperarm.l", "lowerarm.l", "wrist.l", "hand.l",
		"upperarm.r", "lowerarm.r", "wrist.r", "hand.r"]

## How far back and down the arms trail, in the character's own space.
## +Z is the direction this rig faces, so -Z is "behind".
##
## Tuned against the reference walkthrough: at full stick the arms sit LOW and
## trail slightly behind, rather than being thrown straight out backwards. The
## earlier fully-swept pose read as a parody of the run, not the run.
const ARM_DIR_L := Vector3(0.30, -0.58, -0.76)
const ARM_DIR_R := Vector3(-0.30, -0.58, -0.76)
## Forearms trail a little further back than the upper arms, which gives the
## silhouette a slight bend instead of one straight stick.
const FOREARM_DIR_L := Vector3(0.24, -0.40, -0.88)
const FOREARM_DIR_R := Vector3(-0.24, -0.40, -0.88)

## Torso lean, in degrees, split between the two spine bones. Kept modest: the
## reference runs close to upright, not folded forward.
const SPINE_PITCH := 7.0
const CHEST_PITCH := 6.0
## The head counter-rotates so the ninja still looks where they are going.
const HEAD_PITCH := -11.0

## A small sway keeps the arms alive rather than welded in place. Degrees.
const ARM_SWAY_DEG := 9.0


## Builds the clip and registers it on `player`. Returns true on success.
static func build(player: AnimationPlayer, skeleton: Skeleton3D) -> bool:
	if player == null or skeleton == null:
		push_error("NinjaRunBuilder: missing AnimationPlayer or Skeleton3D.")
		return false
	if not player.has_animation(SOURCE_CLIP):
		push_error("NinjaRunBuilder: source clip '%s' not found." % SOURCE_CLIP)
		return false

	var source: Animation = player.get_animation(SOURCE_CLIP)
	var anim: Animation = source.duplicate(true)
	anim.loop_mode = Animation.LOOP_LINEAR
	anim.resource_name = OUTPUT_CLIP

	var skel_path := _skeleton_track_prefix(anim)
	if skel_path.is_empty():
		push_error("NinjaRunBuilder: no Skeleton3D rotation tracks in '%s'." % SOURCE_CLIP)
		return false

	_sweep_arms(anim, skeleton, skel_path)
	_lean_torso(anim, skeleton, skel_path)

	var lib := _target_library(player)
	if lib == null:
		push_error("NinjaRunBuilder: no writable animation library.")
		return false
	if lib.has_animation(OUTPUT_CLIP):
		lib.remove_animation(OUTPUT_CLIP)
	lib.add_animation(OUTPUT_CLIP, anim)
	return true


## Animation tracks address bones as "<path to Skeleton3D>:<bone>". Read the
## prefix off an existing track instead of guessing the scene layout.
static func _skeleton_track_prefix(anim: Animation) -> String:
	for i in anim.get_track_count():
		if anim.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		var path := str(anim.track_get_path(i))
		var colon := path.rfind(":")
		if colon > 0:
			return path.substr(0, colon)
	return ""


static func _target_library(player: AnimationPlayer) -> AnimationLibrary:
	for name in player.get_animation_library_list():
		var lib := player.get_animation_library(name)
		if lib:
			return lib
	return null


## Replaces every arm rotation track with the trailing pose, plus a light sway
## locked to the stride so the arms breathe with the run.
static func _sweep_arms(anim: Animation, skeleton: Skeleton3D, prefix: String) -> void:
	var length := anim.length
	for bone_name in ARM_BONES:
		var idx := skeleton.find_bone(bone_name)
		if idx == -1:
			push_warning("NinjaRunBuilder: bone '%s' missing." % bone_name)
			continue

		var dir := _target_dir_for(bone_name)
		var pose := _local_rotation_aiming(skeleton, idx, dir)

		var track := _ensure_rotation_track(anim, "%s:%s" % [prefix, bone_name])
		anim.track_set_interpolation_type(track, Animation.INTERPOLATION_LINEAR)
		for key_index in range(anim.track_get_key_count(track) - 1, -1, -1):
			anim.track_remove_key(track, key_index)

		# Five keys over the cycle: a gentle alternating sway, left and right
		# arms in opposite phase, matching the leg cadence.
		var phase := 0.0 if bone_name.ends_with(".l") else PI
		var steps := 5
		for s in steps:
			var t := length * float(s) / float(steps - 1)
			var sway := sin(TAU * (float(s) / float(steps - 1)) + phase) * deg_to_rad(ARM_SWAY_DEG)
			var swayed := pose * Quaternion(Vector3.RIGHT, sway)
			anim.rotation_track_insert_key(track, t, swayed.normalized())


static func _target_dir_for(bone_name: String) -> Vector3:
	match bone_name:
		"upperarm.l", "hand.l":
			return ARM_DIR_L
		"upperarm.r", "hand.r":
			return ARM_DIR_R
		"lowerarm.l", "wrist.l":
			return FOREARM_DIR_L
		"lowerarm.r", "wrist.r":
			return FOREARM_DIR_R
	return Vector3.BACK


## Returns the bone-local rotation that aims the bone's axis along `target_dir`
## (given in skeleton space). Derived from the rest pose, so it holds for any
## character built on this rig.
static func _local_rotation_aiming(skeleton: Skeleton3D, idx: int, target_dir: Vector3) -> Quaternion:
	var global_rest := skeleton.get_bone_global_rest(idx)
	# Bones in this rig run along their local +Y.
	var rest_axis := global_rest.basis.y.normalized()
	var want := target_dir.normalized()

	var swing := Quaternion(rest_axis, want) if rest_axis.dot(want) > -0.9999 \
			else Quaternion(global_rest.basis.x.normalized(), PI)
	var desired_global := Basis(swing) * global_rest.basis

	var parent := skeleton.get_bone_parent(idx)
	var parent_basis := Basis.IDENTITY
	if parent >= 0:
		parent_basis = skeleton.get_bone_global_rest(parent).basis
	var local_basis := parent_basis.inverse() * desired_global
	return local_basis.orthonormalized().get_rotation_quaternion()


## Adds a forward pitch on top of the authored spine motion, so the lean rides
## along with the run instead of flattening it.
static func _lean_torso(anim: Animation, skeleton: Skeleton3D, prefix: String) -> void:
	_add_pitch(anim, skeleton, prefix, "spine", SPINE_PITCH)
	_add_pitch(anim, skeleton, prefix, "chest", CHEST_PITCH)
	_add_pitch(anim, skeleton, prefix, "head", HEAD_PITCH)


static func _add_pitch(anim: Animation, skeleton: Skeleton3D, prefix: String, bone_name: String, degrees: float) -> void:
	var idx := skeleton.find_bone(bone_name)
	if idx == -1:
		push_warning("NinjaRunBuilder: bone '%s' missing." % bone_name)
		return

	var track := _ensure_rotation_track(anim, "%s:%s" % [prefix, bone_name])
	# Pitch about the bone's own local X, which for this rig is the character's
	# left/right axis, i.e. a nod forward.
	var pitch := Quaternion(Vector3.RIGHT, deg_to_rad(degrees))

	var count := anim.track_get_key_count(track)
	if count == 0:
		anim.rotation_track_insert_key(track, 0.0, skeleton.get_bone_rest(idx).basis.get_rotation_quaternion() * pitch)
		return
	for k in count:
		var existing: Quaternion = anim.track_get_key_value(track, k)
		anim.track_set_key_value(track, k, (existing * pitch).normalized())


static func _ensure_rotation_track(anim: Animation, path: String) -> int:
	var existing := anim.find_track(NodePath(path), Animation.TYPE_ROTATION_3D)
	if existing != -1:
		return existing
	var track := anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(track, NodePath(path))
	return track

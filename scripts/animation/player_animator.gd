class_name PlayerAnimator
extends Node
## Drives the ninja's AnimationTree from the movement state.
##
## The state machine is built in code rather than hand-authored as a resource:
## the clips all live inside the imported .glb, so building the graph here keeps
## the node names, the clip names and the parameter paths in one readable place
## and makes a broken resource reference impossible.
##
## Blend points sit on each clip's measured natural stride speed, so any speed
## between them is stride-matched and the feet do not slide. Above the top blend
## point the clip is time-scaled instead, which is what sells a ninja sprint.

## Measured by forward kinematics on the planted foot, on the source pack's
## skeleton, then scaled by how much longer our ninja's legs are. The same
## joint rotations sweep a longer leg further, so the ground speed the clip
## represents scales with AnimationSource.LEG_SCALE. Getting this wrong is
## exactly what makes feet slide.
const WALK_CLIP_SPEED := 0.78 * AnimationSource.LEG_SCALE
const RUN_CLIP_SPEED := 3.33 * AnimationSource.LEG_SCALE

## Clips that must loop. The glTF importer leaves everything one-shot, so the
## loop mode is set explicitly at load time.
const LOOPING_CLIPS := [
	"Idle", "Unarmed_Idle",
	"Walking_A", "Walking_B", "Walking_C", "Walking_Backwards",
	"Running_A", "Running_B", "Running_Strafe_Left", "Running_Strafe_Right",
	"Jump_Idle", "Blocking", "Spellcasting",
	"Ninja_Run",
]

const STATE_GROUND := "Ground"
const STATE_JUMP := "JumpStart"
const STATE_DOUBLE_JUMP := "DoubleJump"
const STATE_AIR := "Air"
const STATE_LAND := "Land"

var _tree: AnimationTree
var _playback: AnimationNodeStateMachinePlayback
var _movement: MovementController
var _ready_ok: bool = false
var _has_ninja_run: bool = false
## 0 = ordinary walk/run arms, 1 = ninja run arms. Eased so they settle back
## smoothly instead of snapping as speed crosses the threshold.
var _sprint_blend: float = 0.0
@export var sprint_blend_speed: float = 7.0

## Smoothed value fed to the blend space, so a sudden stick flick does not pop
## the legs from idle straight to a full run.
var _blend_speed: float = 0.0
@export var blend_smoothing: float = 12.0

## A landing holds the Land state for this long before returning to Ground.
@export var land_recovery: float = 0.18
var _land_timer: float = 0.0
## Hard landings (fast falls) hold slightly longer and are reported to the HUD.
@export var hard_landing_speed: float = 16.0


func setup(tree: AnimationTree, anim_player: AnimationPlayer, skeleton: Skeleton3D, movement: MovementController) -> void:
	_tree = tree
	_movement = movement

	if anim_player == null or tree == null:
		push_error("PlayerAnimator: missing AnimationTree or AnimationPlayer.")
		return

	# The sprint cycle does not ship with the animation pack; it is authored
	# from the ordinary run before the graph is built so the blend point exists.
	_has_ninja_run = NinjaRunBuilder.build(anim_player, skeleton)
	if not _has_ninja_run:
		push_warning("PlayerAnimator: ninja run unavailable, sprint falls back to the ordinary run.")

	_force_loop_modes(anim_player)

	# Bone track paths are relative to the model root, not to the AnimationTree's
	# parent, so root_node has to be aimed at the model or nothing resolves and
	# the character sits in bind pose.
	var track_root := anim_player.get_node_or_null(anim_player.root_node)
	if track_root == null:
		track_root = anim_player.get_parent()
	tree.root_node = tree.get_path_to(track_root)
	tree.anim_player = tree.get_path_to(anim_player)
	tree.tree_root = _build_graph()
	tree.active = true

	_playback = tree.get("parameters/playback")
	if _playback == null:
		push_error("PlayerAnimator: state machine playback not available.")
		return

	_playback.start(STATE_GROUND)
	_ready_ok = true

	movement.jumped.connect(_on_jumped)
	movement.landed.connect(_on_landed)


## glTF gives every clip LOOP_NONE. Looping locomotion must be set explicitly or
## the character freezes on the last frame of a walk cycle.
func _force_loop_modes(anim_player: AnimationPlayer) -> void:
	for clip_name in LOOPING_CLIPS:
		if not anim_player.has_animation(clip_name):
			push_warning("PlayerAnimator: clip '%s' missing from model." % clip_name)
			continue
		var anim := anim_player.get_animation(clip_name)
		if anim:
			anim.loop_mode = Animation.LOOP_LINEAR


func _build_graph() -> AnimationNodeStateMachine:
	var sm := AnimationNodeStateMachine.new()

	sm.add_node(STATE_GROUND, _build_ground_tree(), Vector2(0, 0))
	sm.add_node(STATE_JUMP, _clip(STATE_JUMP, "Jump_Start"), Vector2(260, -90))
	sm.add_node(STATE_DOUBLE_JUMP, _clip(STATE_DOUBLE_JUMP, "Jump_Start"), Vector2(260, -190))
	sm.add_node(STATE_AIR, _clip(STATE_AIR, "Jump_Idle"), Vector2(500, -90))
	sm.add_node(STATE_LAND, _clip(STATE_LAND, "Jump_Land"), Vector2(260, 120))

	# Ground -> takeoff, and the fall-off-a-ledge path straight into Air.
	_link(sm, STATE_GROUND, STATE_JUMP, 0.08)
	_link(sm, STATE_GROUND, STATE_AIR, 0.16)
	# Takeoff auto-advances into the airborne loop when the clip ends.
	_link(sm, STATE_JUMP, STATE_AIR, 0.14, true)
	_link(sm, STATE_DOUBLE_JUMP, STATE_AIR, 0.14, true)
	# Double jump can be triggered from either the first takeoff or the loop.
	_link(sm, STATE_AIR, STATE_DOUBLE_JUMP, 0.06)
	_link(sm, STATE_JUMP, STATE_DOUBLE_JUMP, 0.06)
	# Air -> land -> back to locomotion.
	_link(sm, STATE_AIR, STATE_LAND, 0.10)
	_link(sm, STATE_JUMP, STATE_LAND, 0.10)
	_link(sm, STATE_DOUBLE_JUMP, STATE_LAND, 0.10)
	_link(sm, STATE_LAND, STATE_GROUND, 0.16)
	# Lets a landing be cancelled straight into another jump.
	_link(sm, STATE_LAND, STATE_JUMP, 0.06)

	return sm


## Ground state is a nested blend tree: a speed blend space followed by a time
## scale node, so sprint can outrun the fastest clip without sliding.
func _build_ground_tree() -> AnimationNodeBlendTree:
	var tree := AnimationNodeBlendTree.new()

	var blend := AnimationNodeBlendSpace1D.new()
	blend.min_space = 0.0
	blend.max_space = RUN_CLIP_SPEED
	blend.snap = 0.05
	blend.add_blend_point(_clip("Idle", "Idle"), 0.0)
	blend.add_blend_point(_clip("Walk", "Walking_A"), WALK_CLIP_SPEED)
	blend.add_blend_point(_clip("Run", "Running_A"), RUN_CLIP_SPEED)

	var rate := AnimationNodeTimeScale.new()

	tree.add_node("Move", blend, Vector2(0, 0))

	if _has_ninja_run:
		# Ninja_Run reuses Running_A's legs untouched, so this crossfade only
		# moves the arms and torso: the legs cannot pop, whatever the blend.
		var sprint_blend := AnimationNodeBlend2.new()
		tree.add_node("NinjaRun", _clip("NinjaRun", NinjaRunBuilder.OUTPUT_CLIP), Vector2(0, 180))
		tree.add_node("SprintBlend", sprint_blend, Vector2(300, 60))
		tree.connect_node("SprintBlend", 0, "Move")
		tree.connect_node("SprintBlend", 1, "NinjaRun")
		tree.add_node("Rate", rate, Vector2(560, 60))
		tree.connect_node("Rate", 0, "SprintBlend")
	else:
		tree.add_node("Rate", rate, Vector2(300, 0))
		tree.connect_node("Rate", 0, "Move")

	tree.connect_node("output", 0, "Rate")
	return tree


func _clip(node_name: String, clip: String) -> AnimationNodeAnimation:
	var n := AnimationNodeAnimation.new()
	n.animation = clip
	n.resource_name = node_name
	return n


func _link(sm: AnimationNodeStateMachine, from: String, to: String, xfade: float, at_end: bool = false) -> void:
	var t := AnimationNodeStateMachineTransition.new()
	t.xfade_time = xfade
	t.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_IMMEDIATE
	if at_end:
		t.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
		t.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_AT_END
	else:
		t.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_ENABLED
	sm.add_transition(from, to, t)


func animation_tick(delta: float) -> void:
	if not _ready_ok or _movement == null:
		return

	_update_ground_blend(delta)
	_update_state(delta)


func _update_ground_blend(delta: float) -> void:
	var speed := _movement.planar_speed
	var t := 1.0 - exp(-blend_smoothing * delta)
	_blend_speed = lerpf(_blend_speed, speed, t)

	if _has_ninja_run:
		# The reference runs with the arms low and trailing at full stick, so the
		# ninja cycle fades in with SPEED rather than being gated behind a sprint
		# button. Walking keeps the ordinary arm swing.
		var want := clampf(inverse_lerp(WALK_CLIP_SPEED * 1.2, RUN_CLIP_SPEED * 0.92, _blend_speed), 0.0, 1.0)
		_sprint_blend = lerpf(_sprint_blend, want, 1.0 - exp(-sprint_blend_speed * delta))
		_tree.set("parameters/Ground/SprintBlend/blend_amount", _sprint_blend)

	var blend_pos := clampf(_blend_speed, 0.0, RUN_CLIP_SPEED)
	_tree.set("parameters/Ground/Move/blend_position", blend_pos)

	# Within the blend range the clips already match the ground speed, so the
	# rate stays at 1. Past the fastest clip, speed it up proportionally.
	var rate := 1.0
	if _blend_speed > RUN_CLIP_SPEED:
		rate = _blend_speed / RUN_CLIP_SPEED
	_tree.set("parameters/Ground/Rate/scale", clampf(rate, 0.6, 2.0))


func _update_state(delta: float) -> void:
	if _land_timer > 0.0:
		_land_timer -= delta
		if _land_timer > 0.0:
			return

	var current := _playback.get_current_node()
	match _movement.state:
		MovementController.State.JUMP:
			if current == STATE_GROUND or current == STATE_LAND:
				_playback.travel(STATE_JUMP)
		MovementController.State.FALL:
			if current == STATE_GROUND or current == STATE_LAND:
				_playback.travel(STATE_AIR)
		_:
			if current == STATE_AIR or current == STATE_JUMP or current == STATE_DOUBLE_JUMP:
				_playback.travel(STATE_GROUND)


func _on_jumped(jump_index: int) -> void:
	if not _ready_ok:
		return
	_land_timer = 0.0
	_playback.travel(STATE_DOUBLE_JUMP if jump_index == 1 else STATE_JUMP)


func _on_landed(fall_speed: float) -> void:
	if not _ready_ok:
		return
	_playback.travel(STATE_LAND)
	# A harder fall holds the recovery pose a little longer.
	var scale := 1.0 + clampf(fall_speed / hard_landing_speed, 0.0, 1.0) * 0.8
	_land_timer = land_recovery * scale

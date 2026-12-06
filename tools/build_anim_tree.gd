extends SceneTree

## Generates scenes/player/player_anim_tree.tres.
##
## Written as a tool rather than hand-authored .tres so the blend times are
## readable in one table and cannot drift from the spec by a typo in a
## resource file. Re-run with:
##
##   godot --headless --path . --script res://tools/build_anim_tree.gd

const OUT := "res://scenes/player/player_anim_tree.tres"

# Section 4: blends around 0.15s, except into and out of naruto run at 0.2s.
const BLEND := 0.15
const BLEND_NARUTO := 0.2
const BLEND_AIR := 0.08

const GROUND := ["idle", "walk", "run", "naruto_run"]
const AIR := ["jump_start", "jump_rise", "jump_fall", "double_jump"]

enum Switch { IMMEDIATE, SYNC, AT_END }
enum Advance { DISABLED, ENABLED, AUTO }


func _initialize() -> void:
	var sm := AnimationNodeStateMachine.new()

	var layout := {
		"idle": Vector2(260, 40), "walk": Vector2(260, 140),
		"run": Vector2(260, 240), "naruto_run": Vector2(260, 340),
		"jump_start": Vector2(560, 40), "jump_rise": Vector2(560, 140),
		"jump_fall": Vector2(560, 240), "double_jump": Vector2(760, 140),
		"jump_land": Vector2(560, 340),
	}
	for name in layout:
		var anim := AnimationNodeAnimation.new()
		anim.animation = name
		sm.add_node(name, anim, layout[name])

	sm.add_transition("Start", "idle", _t(0.0, Switch.IMMEDIATE))

	# Locomotion: every ground state reaches every other directly, synced so
	# the foot phase carries across walk <-> run instead of restarting.
	for from in GROUND:
		for to in GROUND:
			if from == to:
				continue
			var blend := BLEND_NARUTO if (from == "naruto_run" or to == "naruto_run") else BLEND
			sm.add_transition(from, to, _t(blend, Switch.SYNC))

	for state in GROUND:
		# Jumping is an explicit travel to jump_start; the short blend is what
		# makes the jump fire visually on the frame the button is pressed.
		sm.add_transition(state, "jump_start", _t(0.06, Switch.IMMEDIATE))
		# Walking off a ledge is not a jump, so it needs a direct route to the
		# fall or travel() would route through jump_start and play a push-off.
		sm.add_transition(state, "jump_fall", _t(BLEND, Switch.IMMEDIATE))
		var back := BLEND_NARUTO if state == "naruto_run" else BLEND
		sm.add_transition("jump_land", state, _t(back, Switch.IMMEDIATE))

	sm.add_transition("jump_start", "jump_rise",
		_t(BLEND_AIR, Switch.AT_END, Advance.AUTO))
	sm.add_transition("jump_rise", "jump_fall",
		_t(0.12, Switch.AT_END, Advance.AUTO))
	# Every airborne state reaches the flip directly. Without the jump_start
	# route, a double jump inside the first 0.25s queues behind the push-off
	# clip and the flip silently never plays.
	for state in ["jump_start", "jump_rise", "jump_fall"]:
		sm.add_transition(state, "double_jump", _t(BLEND_AIR, Switch.IMMEDIATE))
	# The flip ends by extending into the fall pose, so this one rides the clip
	# out rather than cutting it.
	sm.add_transition("double_jump", "jump_fall",
		_t(0.12, Switch.AT_END, Advance.AUTO))

	for state in AIR:
		sm.add_transition(state, "jump_land", _t(BLEND_AIR, Switch.IMMEDIATE))
	sm.add_transition("jump_start", "jump_fall", _t(0.12, Switch.IMMEDIATE))
	sm.add_transition("jump_land", "jump_start", _t(0.06, Switch.IMMEDIATE))

	# The time scale does two jobs: stride matching on the ground, and
	# compressing the double_jump clip into the flip duration.
	var scale := AnimationNodeTimeScale.new()

	var tree := AnimationNodeBlendTree.new()
	tree.add_node("locomotion", sm, Vector2(80, 120))
	tree.add_node("speed", scale, Vector2(460, 120))
	tree.connect_node("speed", 0, "locomotion")
	tree.connect_node("output", 0, "speed")
	tree.set_graph_offset(Vector2(-40, -40))

	var err := ResourceSaver.save(tree, OUT)
	if err != OK:
		push_error("failed to save %s: %d" % [OUT, err])
		quit(1)
		return
	print("wrote ", OUT, " states=", sm.get_node_list().size())
	quit()


func _t(xfade: float, switch_mode: int,
		advance: int = Advance.ENABLED) -> AnimationNodeStateMachineTransition:
	var t := AnimationNodeStateMachineTransition.new()
	t.xfade_time = xfade
	t.switch_mode = switch_mode
	t.advance_mode = advance
	return t

extends SceneTree

## In-engine verification. Run with:
##
##   godot --headless --path . --script res://tools/verify_in_godot.gd
##
## Covers the parts of the definition of done that can be checked without a
## person holding a phone:
##
##   5. every action imported under the exact expected name
##   6. every looping clip loops seamlessly IN GODOT, not just in Blender
##   3. every tuning value in section 3 is an exported property
##   1. the five states are all reachable and transition without the
##      controller or the AnimationTree erroring
##
## What it cannot cover is points 4 and 11, which need a phone and a person.

const EXPECTED := {
	"idle": [96, true], "walk": [32, true], "run": [20, true],
	"naruto_run": [18, true], "jump_start": [6, false],
	"jump_rise": [8, false], "jump_fall": [24, true],
	"jump_land": [10, false], "double_jump": [24, false],
}
const FPS := 24.0

const TUNING := [
	"gravity", "walk_speed", "run_speed", "naruto_run_speed",
	"ground_acceleration", "ground_deceleration", "air_control_factor",
	"jump_height", "double_jump_height", "turn_speed_ground",
	"turn_speed_naruto", "coyote_time", "jump_buffer_time",
]

var _failures: Array[String] = []
var _world: Node
var _player: PlayerController
var _steps: int = 0
var _seen: Dictionary = {}
var _phase: int = 0
var _done: bool = false


func _initialize() -> void:
	print("=== Fredee movement: in-engine verification ===\n")
	_check_animations()
	_check_exports()
	_start_smoke_test()


func _fail(message: String) -> void:
	_failures.append(message)


# ---------------------------------------------------------------------------

func _check_animations() -> void:
	var packed := load("res://art/ninja.glb") as PackedScene
	if packed == null:
		_fail("art/ninja.glb did not load")
		return
	var model := packed.instantiate()
	var player := _find_animation_player(model)
	if player == null:
		_fail("no AnimationPlayer in the imported glb")
		return

	var names := player.get_animation_list()
	for wanted in EXPECTED:
		if not names.has(wanted):
			_fail("missing clip '%s'" % wanted)
	for got in names:
		if not EXPECTED.has(got):
			_fail("unexpected clip '%s'" % got)

	print("%-14s %8s %9s %7s %12s %11s" % ["clip", "frames", "length", "loop", "seam", "seam step"])
	print("-".repeat(66))

	for name in EXPECTED:
		if not names.has(name):
			continue
		var anim := player.get_animation(name)
		var frames: int = EXPECTED[name][0]
		var should_loop: bool = EXPECTED[name][1]
		var expected_length := frames / FPS

		if absf(anim.length - expected_length) > 1e-3:
			_fail("%s: length %.4f, expected %.4f" % [name, anim.length, expected_length])

		var loops := anim.loop_mode != Animation.LOOP_NONE
		if loops != should_loop:
			_fail("%s: loop_mode is %d, expected %s"
				% [name, anim.loop_mode, "looping" if should_loop else "one-shot"])

		var seam := 0.0
		var seam_ratio := 0.0
		if should_loop:
			var step := 1.0 / FPS
			for track in anim.get_track_count():
				if anim.track_get_type(track) != Animation.TYPE_ROTATION_3D:
					continue
				var at_start: Quaternion = anim.rotation_track_interpolate(track, 0.0)
				var at_end: Quaternion = anim.rotation_track_interpolate(track, anim.length)
				seam = maxf(seam, _quat_angle(at_start, at_end))

				# The jump across the wrap should be the same size as the
				# steps either side of it.
				var before: Quaternion = anim.rotation_track_interpolate(track, anim.length - step)
				var after: Quaternion = anim.rotation_track_interpolate(track, step)
				var wrap := _quat_angle(before, after)
				var typical := _quat_angle(before, at_end) + _quat_angle(at_start, after)
				if typical > 1e-6:
					seam_ratio = maxf(seam_ratio, wrap / typical)

			if seam > 1e-4:
				_fail("%s: loop seam off by %.5f deg" % [name, rad_to_deg(seam)])
			if seam_ratio > 1.3:
				_fail("%s: loop point steps %.2fx a normal step" % [name, seam_ratio])

		print("%-14s %8d %9.4f %7s %12s %11s" % [
			name, frames, anim.length, "yes" if loops else "no",
			("%.5f deg" % rad_to_deg(seam)) if should_loop else "-",
			("%.3fx" % seam_ratio) if should_loop else "-",
		])
	model.free()
	print("")


static func _quat_angle(a: Quaternion, b: Quaternion) -> float:
	var sign_fix := -1.0 if a.dot(b) < 0.0 else 1.0
	var chord := Vector4(a.w - sign_fix * b.w, a.x - sign_fix * b.x,
		a.y - sign_fix * b.y, a.z - sign_fix * b.z).length()
	return 2.0 * asin(clampf(chord * 0.5, -1.0, 1.0))


# ---------------------------------------------------------------------------

func _check_exports() -> void:
	var packed := load("res://scenes/player/player.tscn") as PackedScene
	if packed == null:
		_fail("player.tscn did not load")
		return
	var player := packed.instantiate()
	var exported := {}
	for entry in player.get_property_list():
		if entry.usage & PROPERTY_USAGE_EDITOR:
			exported[entry.name] = true
	var missing := []
	for name in TUNING:
		if not exported.has(name):
			missing.append(name)
	if missing.is_empty():
		print("tuning: all %d section-3 values exported and editable while running"
			% TUNING.size())
	else:
		_fail("not exported on the player: %s" % str(missing))
	player.free()
	print("")


# ---------------------------------------------------------------------------

func _start_smoke_test() -> void:
	var packed := load("res://scenes/training_ground.tscn") as PackedScene
	if packed == null:
		_fail("training_ground.tscn did not load")
		_finish()
		return
	_world = packed.instantiate()
	root.add_child(_world)
	_player = _world.get_node_or_null("Player") as PlayerController
	if _player == null:
		_fail("no PlayerController in the training ground")
		_finish()
		return
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	if _done or _player == null:
		return
	_steps += 1
	_seen[_player.state_name()] = true
	_drive()
	if _steps > 900:
		_finish()


## Walks the controller through every state, giving each one long enough to
## settle before moving on.
func _drive() -> void:
	var t := _steps
	_player.touch_naruto_held = false
	if t < 60:
		_player.touch_move = Vector2.ZERO                       # idle
	elif t < 180:
		_player.touch_move = Vector2(0.0, -0.35)                # walk
	elif t < 300:
		_player.touch_move = Vector2(0.0, -1.0)                 # run
	elif t < 430:
		_player.touch_move = Vector2(0.0, -1.0)                 # naruto run
		_player.touch_naruto_held = true
	elif t < 460:
		_player.touch_move = Vector2.ZERO
	elif t == 460:
		_player.touch_jump_pressed()
	elif t == 475:
		_player.touch_jump_released()
	elif t == 495:
		_player.touch_jump_pressed()                            # double jump
		if _player.air_jumps_remaining() != 1:
			_fail("double jump was not available mid-air")
	elif t == 505:
		_player.touch_jump_released()
	elif t == 515:
		_player.touch_jump_pressed()                            # must be ignored
		if _player.air_jumps_remaining() != 0:
			_fail("a third jump was available")
	elif t == 520:
		_player.touch_jump_released()
	elif t > 560 and t < 600:
		if not _player.is_on_floor():
			return
		if _player.air_jumps_remaining() != 1:
			_fail("air jumps did not reset on landing")
		_done_landing()


var _landed := false
func _done_landing() -> void:
	_landed = true


func _finish() -> void:
	if _done:
		return
	_done = true

	for wanted in ["IDLE", "WALK", "RUN", "NARUTO_RUN", "JUMP", "DOUBLE_JUMP"]:
		if not _seen.has(wanted):
			_fail("state never reached: %s" % wanted)
	if not _landed:
		_fail("never landed after the double jump")

	print("states reached: %s" % str(_seen.keys()))
	print("physics steps simulated: %d\n" % _steps)

	if _failures.is_empty():
		print("All in-engine checks passed.")
		quit(0)
	else:
		print("FAILED")
		for f in _failures:
			print("  - " + f)
		quit(1)


static func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found:
			return found
	return null

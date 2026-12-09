extends Node
## Automated checks for the Sprint Clash rules (README sections 6 & 7).
##
## Scope note: with no artwork in the project the ClashSequence correctly
## REFUSES to play and therefore never consumes the once-per-match flag. So the
## section 7 rule is verified here at the two levels that are real today —
## MatchState's own logic, and the detector's refusal to re-fire once the flag
## is set. The end-to-end path is covered by the same code and becomes
## testable as soon as the clash frames exist.

const ARENA := preload("res://scenes/arena/test_arena.tscn")
const PHYSICS_HZ := 60.0

var _results: Array[String] = []
var _failures: int = 0


func _ready() -> void:
	await _run_all()
	print("\n--- Sprint Clash trigger rules ---")
	for line in _results:
		print(line)
	print("==== %d passed, %d failed ====" % [_results.size() - _failures, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _run_all() -> void:
	# Section 6 trigger geometry.
	await _case("head-on sprint DOES trigger", Vector2(1, 0), Vector2(-1, 0), true, true, true)
	await _case("contact while still accelerating does NOT trigger", Vector2(1, 0), Vector2(-1, 0), true, true, false, 0.0, false, 28.0)
	await _case("stationary opponent does NOT trigger", Vector2(1, 0), Vector2.ZERO, true, false, false)
	await _case("both running the same way does NOT trigger", Vector2(1, 0), Vector2(1, 0), true, true, false)
	await _case("running past does NOT trigger", Vector2(1, 0), Vector2(-1, 0), true, true, false, 140.0)
	await _case("head-on on the depth axis DOES trigger", Vector2(0, 1), Vector2(0, -1), true, true, true, 0.0, true)

	# Section 7 once-per-match rule.
	_match_state_rules()
	await _suppression_case()


func _match_state_rules() -> void:
	MatchState.start_new_match()
	_assert("new match starts un-used", not MatchState.special_sprint_clash_used, "flag already set")
	_assert("first consume succeeds", MatchState.consume_special_sprint_clash(), "first claim refused")
	_assert("flag is set after consume", MatchState.special_sprint_clash_used, "flag not set")
	_assert("second consume is refused", not MatchState.consume_special_sprint_clash(), "clash claimed twice")
	_assert("flag survives repeated attempts", MatchState.special_sprint_clash_used, "flag cleared")
	MatchState.start_new_match()
	_assert("only a new match re-arms it", not MatchState.special_sprint_clash_used, "flag survived new match")


## With the flag already spent, a perfect head-on sprint must NOT re-detect.
func _suppression_case() -> void:
	var ctx := await _spawn(0.0)
	MatchState.consume_special_sprint_clash()
	var fired := await _drive(ctx, Vector2(1, 0), Vector2(-1, 0), true, true, 3.0)
	_assert("clash already used this match is suppressed", not fired, "clash fired after flag was set")
	ctx.arena.queue_free()
	await get_tree().process_frame
	MatchState.start_new_match()


func _case(label: String, dir_a: Vector2, dir_b: Vector2, sprint_a: bool, sprint_b: bool,
		expect_clash: bool, lateral_offset: float = 0.0, vertical: bool = false,
		start_apart: float = 212.0) -> void:
	var ctx := await _spawn(lateral_offset, vertical, start_apart)
	var fired := await _drive(ctx, dir_a, dir_b, sprint_a, sprint_b, 3.0)
	_assert(label, fired == expect_clash,
		"expected %s, got %s (last check: %s)" % [expect_clash, fired, ctx.detector.last_failure_reason()])
	ctx.arena.queue_free()
	await get_tree().process_frame


func _spawn(lateral_offset: float, vertical: bool = false, start_apart: float = 212.0) -> Dictionary:
	MatchState.start_new_match()
	var arena := ARENA.instantiate()
	add_child(arena)
	await get_tree().process_frame

	var a: Fighter = arena.get_node("YSort/Naruto")
	var b: Fighter = arena.get_node("YSort/Sasuke")
	var detector: SprintClashDetector = arena.get_node("SprintClashDetector")

	for f in [a, b]:
		for child in f.get_children():
			if child is InputSource:
				child.set("enabled", false)
		var scripted := ScriptedInputSource.new()
		f.add_child(scripted)
		f.input_sources.append(scripted)

	if vertical:
		# Depth-axis charge: shorter screen distance because of foreshortening.
		a.global_position = Vector2(0, -110)
		b.global_position = Vector2(0, 110)
	else:
		a.global_position = Vector2(-start_apart, 0)
		b.global_position = Vector2(start_apart, lateral_offset)
	detector.resume()
	await get_tree().process_frame
	return {"arena": arena, "a": a, "b": b, "detector": detector}


func _drive(ctx: Dictionary, dir_a: Vector2, dir_b: Vector2, sprint_a: bool,
		sprint_b: bool, seconds: float) -> bool:
	var fired := [false]
	var on_detect := func(_x, _y, _z): fired[0] = true
	ctx.detector.clash_detected.connect(on_detect)

	_set_input(ctx.a, dir_a, sprint_a)
	_set_input(ctx.b, dir_b, sprint_b)

	var max_frames := int(seconds * PHYSICS_HZ)
	var frame := 0
	while frame < max_frames and not fired[0]:
		await get_tree().physics_frame
		frame += 1

	ctx.detector.clash_detected.disconnect(on_detect)
	_set_input(ctx.a, Vector2.ZERO, false)
	_set_input(ctx.b, Vector2.ZERO, false)
	return fired[0]


func _set_input(f: Fighter, dir: Vector2, sprint: bool) -> void:
	for child in f.get_children():
		if child is ScriptedInputSource:
			child.vector = dir
			child.sprint = sprint


func _assert(label: String, condition: bool, detail: String) -> void:
	if condition:
		_results.append("  PASS  %s" % label)
	else:
		_failures += 1
		_results.append("  FAIL  %s  -> %s" % [label, detail])

extends Node
## Sprint clash: two fighters running flat out at each other brace, bounce
## apart, and take no damage for it.

const SHOT_DIR := "/tmp/claude-0/s/911959872998/scratchpad/shots"

var stage: Stage
var results: Array[String] = []
var failures := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SHOT_DIR)
	stage = preload("res://Scenes/TestStage.tscn").instantiate()
	add_child(stage)
	await get_tree().process_frame
	await run_tests()


func _steps(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _release_all() -> void:
	for p in ["p1", "p2"]:
		for a in ["left", "right", "up", "down", "jump", "dash", "attack", "guard"]:
			Input.action_release("%s_%s" % [p, a])

func _check(name: String, ok: bool, detail: String) -> void:
	results.append("%s  %-40s %s" % ["PASS" if ok else "FAIL", name, detail])
	if not ok:
		failures += 1

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [SHOT_DIR, name])

func _reset(a: float, b: float, rearm := true) -> void:
	_release_all()
	if rearm:
		stage.reset_clash()
	var p1 := stage.p1
	var p2 := stage.p2
	p1.global_position = Vector2(a, stage.ground_y)
	p2.global_position = Vector2(b, stage.ground_y)
	p1.velocity = Vector2.ZERO
	p2.velocity = Vector2.ZERO
	p1.health = p1.max_health
	p2.health = p2.max_health
	p1.clash_lock = 0
	p2.clash_lock = 0
	p1._set_state(Fighter.S.IDLE, true)
	p2._set_state(Fighter.S.IDLE, true)
	await _steps(6)


## Run both at each other until they meet.  Returns the tick they clashed on,
## or -1 if they never did.
func _charge(limit: int) -> int:
	Input.action_press("p1_right")
	Input.action_press("p2_left")
	for i in limit:
		await get_tree().physics_frame
		if stage.p1.state == Fighter.S.CLASH or stage.p2.state == Fighter.S.CLASH:
			_release_all()
			return i
	_release_all()
	return -1


func run_tests() -> void:
	var p1 := stage.p1
	var p2 := stage.p2

	# --- a head-on sprint clashes -------------------------------------------
	await _reset(470.0, 980.0)
	var at := await _charge(220)
	_check("head-on sprint triggers a clash", at >= 0, "tick %d" % at)
	_check("both fighters clash, not just one",
		p1.state == Fighter.S.CLASH and p2.state == Fighter.S.CLASH,
		"p1=%s p2=%s" % [p1.state_name(), p2.state_name()])
	_check("the clash pose is the block animation",
		p1.state_name() == "guard" and p2.state_name() == "guard",
		"p1=%s p2=%s" % [p1.state_name(), p2.state_name()])
	_check("a clash deals no damage",
		p1.health == p1.max_health and p2.health == p2.max_health,
		"hp %d / %d" % [p1.health, p2.health])
	_check("they face each other on impact",
		p1.facing == 1 and p2.facing == -1, "p1=%d p2=%d" % [p1.facing, p2.facing])
	await _shot("x1_clash_impact")

	# --- and it throws them apart -------------------------------------------
	var gap_at_impact: float = absf(p2.global_position.x - p1.global_position.x)

	# --- they stay locked for the hold before anything moves ----------------
	var locked_x := p1.global_position.x
	await _steps(int(p1.clash_freeze * 0.7))
	_check("they stay locked together during the freeze",
		absf(p1.global_position.x - locked_x) < 1.0
			and p1.state == Fighter.S.CLASH and p2.state == Fighter.S.CLASH,
		"drifted %.2f px in %d ticks" % [absf(p1.global_position.x - locked_x),
			int(p1.clash_freeze * 0.7)])
	await _shot("x1b_clash_hold")

	# --- the break throws them back in an arc -------------------------------
	await _steps(int(p1.clash_freeze * 0.3) + 3)
	_check("the break throws them in opposite directions",
		p1.velocity.x < -200.0 and p2.velocity.x > 200.0,
		"vx %.0f / %.0f" % [p1.velocity.x, p2.velocity.x])
	_check("the break lifts them off the ground",
		not p1.is_on_floor() and not p2.is_on_floor(),
		"p1 y=%.0f p2 y=%.0f" % [p1.global_position.y, p2.global_position.y])
	_check("the break is a recoil, not a hit, so they keep their feet",
		p1.state != Fighter.S.KNOCKDOWN and p2.state != Fighter.S.KNOCKDOWN,
		"p1=%s p2=%s" % [p1.state_name(), p2.state_name()])
	await _steps(14)
	await _shot("x1c_clash_break")
	var airborne := 0
	for i in 90:
		await get_tree().physics_frame
		if not p1.is_on_floor():
			airborne += 1
		elif i > 4:
			break
	_check("they land back on their feet after the break",
		p1.is_on_floor() and p1.state != Fighter.S.KNOCKDOWN,
		"airborne %d ticks, state=%s" % [airborne, p1.state_name()])
	await _steps(6)
	var gap_after: float = absf(p2.global_position.x - p1.global_position.x)
	_check("they end further apart than they met",
		gap_after > gap_at_impact + 120.0,
		"%.0f -> %.0f px" % [gap_at_impact, gap_after])
	await _shot("x2_clash_pushback")

	await _steps(60)
	_check("both recover to idle after the clash",
		p1.state == Fighter.S.IDLE and p2.state == Fighter.S.IDLE,
		"p1=%s p2=%s" % [p1.state_name(), p2.state_name()])

	# --- the clash is a one-off: it does not happen twice in a match --------
	await _reset(470.0, 980.0, false)
	var again := await _charge(220)
	_check("a second sprint in the same match does not clash", again < 0,
		"clashed again at tick %d" % again if again >= 0 else "no second clash")
	_check("the stage records the clash as spent", stage.has_clashed(), "spent")

	# --- but a new match re-arms it -----------------------------------------
	await _reset(470.0, 980.0)
	_check("a new match re-arms the clash", not stage.has_clashed(), "re-armed")
	var third := await _charge(220)
	_check("it clashes again in the next match", third >= 0, "tick %d" % third)
	await _steps(int(stage.p1.clash_freeze) + 40)

	# --- one-sided run is a shove, not a clash ------------------------------
	await _reset(560.0, 880.0)
	Input.action_press("p1_right")
	var clashed := false
	for i in 240:
		await get_tree().physics_frame
		if p1.state == Fighter.S.CLASH or p2.state == Fighter.S.CLASH:
			clashed = true
			break
	_release_all()
	_check("running into a standing opponent does not clash", not clashed,
		"p1=%s p2=%s" % [p1.state_name(), p2.state_name()])
	_check("the standing opponent is shoved instead",
		absf(p2.global_position.x - p1.global_position.x) <= stage.push_width + 2.0,
		"gap %.0f px" % absf(p2.global_position.x - p1.global_position.x))
	await _shot("x3_one_sided")

	# --- walking in does not clash either -----------------------------------
	await _reset(700.0, 760.0)
	Input.action_press("p1_right")
	Input.action_press("p2_left")
	await _steps(8)          # released before either reaches sprint speed
	_release_all()
	_check("a walk-in does not clash",
		p1.state != Fighter.S.CLASH and p2.state != Fighter.S.CLASH,
		"p1=%s p2=%s" % [p1.state_name(), p2.state_name()])

	print("\n==== CLASH TEST ====")
	for r in results:
		print(r)
	print("==== %d checks, %d failed ====" % [results.size(), failures])
	get_tree().quit(1 if failures > 0 else 0)

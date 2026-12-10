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

func _reset(a: float, b: float) -> void:
	_release_all()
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
	_check("impact throws them in opposite directions",
		p1.velocity.x < -40.0 and p2.velocity.x > 40.0,
		"vx %.0f / %.0f" % [p1.velocity.x, p2.velocity.x])
	await _steps(18)
	var gap_after: float = absf(p2.global_position.x - p1.global_position.x)
	_check("they end further apart than they met",
		gap_after > gap_at_impact + 45.0,
		"%.0f -> %.0f px" % [gap_at_impact, gap_after])
	await _shot("x2_clash_pushback")

	await _steps(40)
	_check("both recover to idle after the clash",
		p1.state == Fighter.S.IDLE and p2.state == Fighter.S.IDLE,
		"p1=%s p2=%s" % [p1.state_name(), p2.state_name()])

	# --- one-sided run is a shove, not a clash ------------------------------
	await _reset(560.0, 880.0)
	Input.action_press("p1_right")
	var clashed := false
	for i in 200:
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

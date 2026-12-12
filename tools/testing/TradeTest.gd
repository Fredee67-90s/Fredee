extends Node
## Attack trades: two players throwing the same move at each other clash
## instead of trading damage, over and over for as long as they keep it up.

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
	results.append("%s  %-44s %s" % ["PASS" if ok else "FAIL", name, detail])
	if not ok:
		failures += 1

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [SHOT_DIR, name])

func _reset(gap: float) -> void:
	_release_all()
	var p1 := stage.p1
	var p2 := stage.p2
	p1.health = p1.max_health
	p2.health = p2.max_health
	p1.combo_hits = 0
	p2.combo_hits = 0
	p1.hitstop = 0
	p2.hitstop = 0
	p1.global_position = Vector2(700.0, stage.ground_y)
	p2.global_position = Vector2(700.0 + gap, stage.ground_y)
	p1.velocity = Vector2.ZERO
	p2.velocity = Vector2.ZERO
	p1._set_state(Fighter.S.IDLE, true)
	p2._set_state(Fighter.S.IDLE, true)
	await _steps(6)


## Both mash attack together.  Returns how many trades happened.
func _mash(times: int, gap_ticks: int) -> int:
	var seen := 0
	var was := false
	for i in times:
		Input.action_press("p1_attack")
		Input.action_press("p2_attack")
		await _steps(2)
		Input.action_release("p1_attack")
		Input.action_release("p2_attack")
		for j in gap_ticks:
			await get_tree().physics_frame
			var now: bool = stage.p1.state == Fighter.S.TRADE
			if now and not was:
				seen += 1
			was = now
	return seen


func run_tests() -> void:
	var p1 := stage.p1
	var p2 := stage.p2

	# --- the same attack from both sides clashes ----------------------------
	await _reset(50.0)
	Input.action_press("p1_attack")
	Input.action_press("p2_attack")
	await _steps(2)
	_release_all()
	var traded := false
	for i in 24:
		await get_tree().physics_frame
		if p1.state == Fighter.S.TRADE or p2.state == Fighter.S.TRADE:
			traded = true
			break
	_check("matching attacks clash instead of landing", traded,
		"p1=%s p2=%s" % [p1.state_name(), p2.state_name()])
	_check("both fighters are thrown into the clash",
		p1.state == Fighter.S.TRADE and p2.state == Fighter.S.TRADE,
		"p1=%s p2=%s" % [p1.state_name(), p2.state_name()])
	_check("a clash costs neither of them health",
		p1.health == p1.max_health and p2.health == p2.max_health,
		"hp %d / %d" % [p1.health, p2.health])
	_check("a clash does not build a combo",
		p1.combo_hits == 0 and p2.combo_hits == 0,
		"combo %d / %d" % [p1.combo_hits, p2.combo_hits])
	_check("the clash shows on the HUD", stage.trade_streak() >= 1,
		"streak %d" % stage.trade_streak())
	await _shot("t1_trade")

	# --- and it nudges them apart, without throwing them ---------------------
	var gap_before: float = absf(p2.global_position.x - p1.global_position.x)
	await _steps(10)
	var gap_after: float = absf(p2.global_position.x - p1.global_position.x)
	_check("a clash nudges them apart",
		gap_after > gap_before and gap_after < gap_before + 70.0,
		"%.0f -> %.0f px" % [gap_before, gap_after])

	# --- they can swing again straight out of it ----------------------------
	_check("they recover fast enough to swing again",
		p1.state != Fighter.S.TRADE or p1.state_ticks >= p1.trade_cancel,
		"state=%s" % p1.state_name())
	await _steps(30)

	# --- keeping it up keeps it clashing ------------------------------------
	await _reset(50.0)
	var count := await _mash(5, 16)
	_check("spamming the same attack clashes again and again", count >= 3,
		"%d clashes in 5 exchanges" % count)
	_check("a run of clashes still costs no health",
		p1.health == p1.max_health and p2.health == p2.max_health,
		"hp %d / %d" % [p1.health, p2.health])
	_check("the streak counts the run up", stage.trade_streak() >= 3,
		"streak %d" % stage.trade_streak())
	await _shot("t2_trade_streak")
	_release_all()
	await _steps(40)

	# --- different attacks are not a clash ----------------------------------
	await _reset(50.0)
	Input.action_press("p2_up")          # Sasuke throws his launcher instead
	await _steps(2)
	Input.action_press("p1_attack")
	Input.action_press("p2_attack")
	await _steps(2)
	Input.action_release("p1_attack")
	Input.action_release("p2_attack")
	var clashed := false
	for i in 30:
		await get_tree().physics_frame
		if p1.state == Fighter.S.TRADE or p2.state == Fighter.S.TRADE:
			clashed = true
			break
	_release_all()
	_check("different attacks do not clash", not clashed,
		"p1=%s p2=%s" % [p1.state_name(), p2.state_name()])
	_check("someone actually got hit instead",
		p1.health < p1.max_health or p2.health < p2.max_health,
		"hp %d / %d" % [p1.health, p2.health])
	await _steps(40)

	# --- one-sided attacking still lands normally ---------------------------
	await _reset(50.0)
	Input.action_press("p1_attack")
	await _steps(2)
	Input.action_release("p1_attack")
	await _steps(14)
	_check("an unanswered attack still lands", p2.health < p2.max_health,
		"Sasuke hp=%d" % p2.health)

	print("\n==== TRADE TEST ====")
	for r in results:
		print(r)
	print("==== %d checks, %d failed ====" % [results.size(), failures])
	get_tree().quit(1 if failures > 0 else 0)

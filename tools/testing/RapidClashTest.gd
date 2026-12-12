extends Node
## Attack clash: two players throwing the same move lock blades, and the
## lock becomes a rhythm contest.  Keep hitting the beat and it continues;
## miss it and you are staggered while the other player is free to punish.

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
			var now: bool = stage.p1.state == Fighter.S.RAPID
			if now and not was:
				seen += 1
			was = now
	return seen


## Hold the rhythm for one beat.  Waits for the window to open, taps, then
## rides out the rest of the beat.
func _keep_beat(who: Array) -> void:
	while stage.beat_active() and stage.beat_tick() < stage.beat_opens_at():
		await get_tree().physics_frame
	if not stage.beat_active():
		return
	for p in who:
		Input.action_press("%s_attack" % p)
	await get_tree().physics_frame
	await get_tree().physics_frame
	for p in who:
		Input.action_release("%s_attack" % p)
	var guard := 0
	var was := stage.beat_tick()
	while stage.beat_active() and stage.beat_tick() >= was and guard < 60:
		await get_tree().physics_frame
		guard += 1


func _start_clash() -> bool:
	Input.action_press("p1_attack")
	Input.action_press("p2_attack")
	await _steps(2)
	_release_all()
	for i in 26:
		await get_tree().physics_frame
		if stage.beat_active():
			return true
	return false


func run_tests() -> void:
	var p1 := stage.p1
	var p2 := stage.p2

	# --- matching attacks lock, they do not trade damage --------------------
	await _reset(50.0)
	var locked := await _start_clash()
	_check("matching attacks lock into a clash", locked,
		"p1=%s p2=%s" % [p1.state_name(), p2.state_name()])
	_check("both are held in the lock",
		p1.state == Fighter.S.RAPID and p2.state == Fighter.S.RAPID,
		"p1=%s p2=%s" % [p1.state_name(), p2.state_name()])
	_check("nobody takes damage in the lock",
		p1.health == p1.max_health and p2.health == p2.max_health,
		"hp %d / %d" % [p1.health, p2.health])
	_check("the clash holds the attack animation, not a block pose",
		p1.state_name() != "guard" and p2.state_name() != "guard",
		"p1=%s p2=%s" % [p1.state_name(), p2.state_name()])

	# The swing has to keep running for the whole exchange: a short attack
	# animation would otherwise finish early and freeze mid-clash.
	var seen_frames := {}
	var stalled := 0
	for i in 20:
		await get_tree().physics_frame
		seen_frames[p1.anim_frame()] = true
		if not p1.anim_playing():
			stalled += 1
	_check("the attack animation keeps running through the clash",
		stalled == 0 and seen_frames.size() >= 2,
		"%d frames seen, stalled on %d ticks" % [seen_frames.size(), stalled])
	await _shot("t1_lock")

	# --- holding the rhythm keeps it going, and it speeds up ----------------
	var first_len := stage.beat_len()
	for i in 4:
		await _keep_beat(["p1", "p2"])
	_check("both keeping the rhythm continue the clash", stage.beat_active(),
		"streak %d, still locked" % stage.rapid_streak())
	_check("the clash counts up as it runs", stage.rapid_streak() >= 4,
		"streak %d" % stage.rapid_streak())
	_check("each exchange is tighter than the last",
		stage.beat_len() < first_len,
		"beat %d -> %d ticks" % [first_len, stage.beat_len()])
	_check("still no damage after a long exchange",
		p1.health == p1.max_health and p2.health == p2.max_health,
		"hp %d / %d" % [p1.health, p2.health])
	await _shot("t2_rhythm")

	# --- one of them misses the beat ----------------------------------------
	await _keep_beat(["p1"])             # Naruto keeps it, Sasuke does nothing
	_check("missing the beat ends the clash", not stage.beat_active(),
		"beat_active=%s" % str(stage.beat_active()))
	_check("the player who missed is staggered",
		p2.state == Fighter.S.STAGGER, "Sasuke=%s" % p2.state_name())
	_check("the player who kept it is free to act",
		p1.state != Fighter.S.STAGGER and p1.state != Fighter.S.RAPID,
		"Naruto=%s" % p1.state_name())
	await _shot("t3_stagger")

	# --- and that is a real opening -----------------------------------------
	var hp_before := p2.health
	Input.action_press("p1_attack")
	await _steps(2)
	Input.action_release("p1_attack")
	await _steps(16)
	_check("the winner can punish the stagger", p2.health < hp_before,
		"Sasuke hp %d -> %d" % [hp_before, p2.health])
	_release_all()
	await _steps(70)

	# --- mashing early is not rhythm ----------------------------------------
	await _reset(50.0)
	locked = await _start_clash()
	if locked:
		Input.action_press("p1_attack")   # Naruto mashes immediately
		await _steps(2)
		Input.action_release("p1_attack")
		await _keep_beat(["p2"])          # Sasuke waits for the window
	_check("pressing too early counts as missing the beat",
		locked and p1.state == Fighter.S.STAGGER,
		"Naruto=%s Sasuke=%s" % [p1.state_name(), p2.state_name()])
	_release_all()
	await _steps(80)

	# --- if neither keeps it, nobody is punished ----------------------------
	await _reset(50.0)
	locked = await _start_clash()
	var guard := 0
	while stage.beat_active() and guard < 80:
		await get_tree().physics_frame
		guard += 1
	_check("if neither keeps the rhythm the lock just breaks",
		locked and p1.state != Fighter.S.STAGGER and p2.state != Fighter.S.STAGGER,
		"p1=%s p2=%s" % [p1.state_name(), p2.state_name()])
	await _steps(30)

	# --- different attacks are not a clash ----------------------------------
	await _reset(50.0)
	Input.action_press("p2_up")
	await _steps(2)
	Input.action_press("p1_attack")
	Input.action_press("p2_attack")
	await _steps(2)
	Input.action_release("p1_attack")
	Input.action_release("p2_attack")
	var clashed := false
	for i in 30:
		await get_tree().physics_frame
		if stage.beat_active():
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

	print("\n==== CLASH RHYTHM TEST ====")
	for r in results:
		print(r)
	print("==== %d checks, %d failed ====" % [results.size(), failures])
	get_tree().quit(1 if failures > 0 else 0)

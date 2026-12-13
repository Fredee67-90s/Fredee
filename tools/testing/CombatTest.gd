extends Node
## Automated combat test: drives attacks with synthetic input and verifies
## damage, chaining, blocking, guard break, counters, knockdown and recovery.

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

func _press(a: String) -> void:
	Input.action_press(a)
	await _steps(2)
	Input.action_release(a)

func _release_all() -> void:
	for p in ["p1", "p2"]:
		for a in ["left", "right", "up", "down", "jump", "dash", "attack", "guard"]:
			Input.action_release("%s_%s" % [p, a])

func _check(name: String, ok: bool, detail: String) -> void:
	results.append("%s  %-36s %s" % ["PASS" if ok else "FAIL", name, detail])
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
	p1.guard_meter = p1.max_guard
	p2.guard_meter = p2.max_guard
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


func run_tests() -> void:
	var p1 := stage.p1
	var p2 := stage.p2
	await _steps(20)

	# --- both characters loaded their own attacks -------------------------
	_check("Naruto has a 4-hit light combo",
		p1.attacks.has("light4") and p1.attacks["light1"]["chain"] == "light2",
		"chain: %s" % str(p1.attacks.keys()))
	_check("Sasuke has his own sword combo",
		p2.attacks.has("light3") and not p2.attacks.has("light4"),
		"Sasuke light hits: 3 (blue sheet has three sword sequences)")
	_check("movesets are not shared", p1.attacks != p2.attacks, "separate attack tables")

	# --- light attack connects and damages --------------------------------
	await _reset(46.0)
	var hp_before := p2.health
	await _press("p1_attack")
	await _steps(14)
	_check("light attack damages", p2.health < hp_before,
		"hp %d -> %d" % [hp_before, p2.health])
	_check("defender reacts", p2.state_name().begins_with("hurt") or p2.state == Fighter.S.KNOCKDOWN,
		"state=%s" % p2.state_name())
	await _shot("c1_light_hit")

	# --- it misses when out of range ---------------------------------------
	await _reset(190.0)
	hp_before = p2.health
	await _press("p1_attack")
	await _steps(20)
	_check("whiffs out of range", p2.health == hp_before, "hp=%d" % p2.health)

	# --- four-hit chain ----------------------------------------------------
	await _reset(44.0)
	var seen: Array[String] = []
	Input.action_press("p1_attack")
	await _steps(2)
	Input.action_release("p1_attack")
	for i in 3:
		await _steps(9)
		if p1.attack_id != "":
			seen.append(p1.attack_id)
		Input.action_press("p1_attack")
		await _steps(2)
		Input.action_release("p1_attack")
	await _steps(16)
	var reached: String = p1.attack_id
	_check("light combo chains", seen.size() >= 2 and seen[0] != seen[1],
		"sequence seen: %s" % str(seen))
	_check("combo lands multiple hits", p2.health <= p2.max_health - 70,
		"hp=%d combo=%d" % [p2.health, p2.combo_hits])
	await _shot("c2_combo")
	await _steps(70)

	# --- blocking ----------------------------------------------------------
	await _reset(46.0)
	Input.action_press("p2_guard")
	await _steps(6)
	var guard_state := p2.state_name()
	hp_before = p2.health
	var guard_before := p2.guard_meter
	await _press("p1_attack")
	await _steps(12)
	_check("guard state entered", guard_state == "guard", "state=%s" % guard_state)
	_check("block prevents most damage", p2.health > hp_before - 15,
		"hp %d -> %d (chip only)" % [hp_before, p2.health])
	_check("block drains guard meter", p2.guard_meter < guard_before,
		"guard %.0f -> %.0f" % [guard_before, p2.guard_meter])
	await _shot("c3_block")
	_release_all()
	await _steps(20)

	# --- guard break --------------------------------------------------------
	await _reset(46.0)
	p2.guard_meter = 10.0
	Input.action_press("p2_guard")
	await _steps(6)
	await _press("p1_attack")
	await _steps(10)
	_check("guard breaks when the meter empties", p2.state == Fighter.S.GUARD_BREAK,
		"state=%s" % p2.state_name())
	await _shot("c4_guardbreak")
	_release_all()
	await _steps(50)

	# --- defensive counter ---------------------------------------------------
	await _reset(46.0)
	Input.action_press("p2_guard")
	await _steps(6)
	await _press("p1_attack")
	# wait for the block to actually register, then answer inside the window
	var waited := 0
	while not p1.hit_consumed and waited < 40:
		await get_tree().physics_frame
		waited += 1
	Input.action_press("p2_attack")
	await _steps(4)
	Input.action_release("p2_attack")
	await _steps(4)
	_check("block can be answered with a counter", p2.state == Fighter.S.ATTACK,
		"p2 state=%s attack=%s" % [p2.state_name(), p2.attack_id])
	_release_all()
	await _steps(60)

	# --- strong attack by direction, not a separate button ------------------
	await _reset(50.0)
	Input.action_press("p1_right")
	await _steps(3)
	await _press("p1_attack")
	await _steps(3)
	var fwd := p1.attack_id
	_check("forward + attack is the forward strong", fwd == "strong_forward",
		"attack=%s" % fwd)
	await _shot("c5_strong_forward")
	_release_all()
	await _steps(50)

	await _reset(44.0)
	Input.action_press("p1_up")
	await _steps(3)
	await _press("p1_attack")
	await _steps(4)
	var up := p1.attack_id
	_check("up + attack is the launcher", up == "strong_up", "attack=%s" % up)
	var y_floor := p2.global_position.y
	# Follow the whole arc and keep the highest point, instead of sampling one
	# frame: hit-stop freezes the first few ticks, so a fixed sample lands early.
	var peak := y_floor
	var guard2 := 0
	while guard2 < 200:
		await _steps(1)
		guard2 += 1
		peak = minf(peak, p2.global_position.y)
		if guard2 > 10 and p2.is_on_floor():
			break
	_check("uppercut launches the opponent upward", peak < y_floor - 95.0,
		"rose %.0f px (a jump is 74)" % (y_floor - peak))
	await _steps(2)
	_check("launched opponent is knocked down on landing",
		p2.state == Fighter.S.KNOCKDOWN, "state=%s" % p2.state_name())
	await _shot("c6_launcher")
	_release_all()
	await _steps(90)

	# --- knockdown and get-up -------------------------------------------------
	await _reset(44.0)
	p2.receive_hit(p1, {"damage": 60, "reaction": "knockdown", "knockback": [200, -150], "hitstop": 0})
	await _steps(4)
	_check("knockdown plays the knockdown animation", p2.state == Fighter.S.KNOCKDOWN,
		"state=%s" % p2.state_name())
	await _shot("c7_knockdown")
	await _steps(110)
	_check("gets up after a knockdown", p2.state == Fighter.S.IDLE,
		"state=%s" % p2.state_name())

	# --- hit-stun locks the defender out --------------------------------------
	await _reset(44.0)
	p2.receive_hit(p1, {"damage": 40, "hitstun": 30, "hitstop": 0, "knockback": [0, 0]})
	await _steps(6)
	Input.action_press("p2_left")
	await _steps(6)
	_check("hit-stun prevents acting", p2.state == Fighter.S.HURT,
		"state=%s" % p2.state_name())
	_release_all()
	await _steps(50)

	# --- air attack --------------------------------------------------------------
	await _reset(40.0)
	Input.action_press("p1_jump")
	await _steps(3)
	Input.action_release("p1_jump")
	await _steps(6)
	await _press("p1_attack")
	await _steps(3)
	_check("air attack in the air", p1.attack_id == "air_attack" and not p1.is_on_floor(),
		"attack=%s" % p1.attack_id)
	await _shot("c8_air_attack")
	_release_all()
	await _steps(80)

	# --- attacks cannot be interrupted by walking ---------------------------------
	await _reset(120.0)
	await _press("p1_attack")
	await _steps(2)
	Input.action_press("p1_left")
	await _steps(3)
	_check("attack is not cancelled by movement", p1.state == Fighter.S.ATTACK,
		"state=%s" % p1.state_name())
	_release_all()
	await _steps(40)

	# --- Sasuke attacks too, with his own animations -------------------------------
	await _reset(52.0)
	await _press("p2_attack")
	await _steps(4)
	_check("Sasuke attacks with his sword animation",
		p2.attack_id == "light1" and p2.state_name() == "light1",
		"attack=%s anim=%s" % [p2.attack_id, p2.state_name()])
	await _steps(12)
	_check("Sasuke's attack damages Naruto", stage.p1.health < stage.p1.max_health,
		"Naruto hp=%d" % stage.p1.health)
	await _shot("c9_sasuke_attack")

	# --- cancels: one string flowing into another ---------------------------
	await _reset(52.0)
	await _press("p1_attack")
	await _steps(8)                       # let light1 connect
	var connected := stage.p1.hit_consumed
	Input.action_press("p1_right")
	await _steps(2)
	await _press("p1_attack")
	await _steps(3)
	_check("a connected light cancels into a strong",
		connected and p1.attack_id == "strong_forward",
		"hit=%s then %s" % [str(connected), p1.attack_id])
	_release_all()
	await _steps(40)

	# whiffing must not hand out the same route
	await _reset(240.0)
	await _press("p1_attack")
	await _steps(8)
	Input.action_press("p1_right")
	await _steps(2)
	await _press("p1_attack")
	await _steps(3)
	_check("a whiffed light does not cancel into a strong",
		not p1.hit_consumed and p1.attack_id == "light2",
		"hit=%s then %s" % [str(p1.hit_consumed), p1.attack_id])
	_release_all()
	await _steps(40)

	# --- a hit lets you leave the ground ------------------------------------
	await _reset(52.0)
	await _press("p1_attack")
	await _steps(8)
	await _press("p1_jump")
	await _steps(3)
	_check("a connected hit can be cancelled into a jump",
		p1.state == Fighter.S.JUMP and not p1.is_on_floor(),
		"state=%s floor=%s" % [p1.state_name(), str(p1.is_on_floor())])
	_release_all()
	await _steps(70)

	# --- launcher, jump cancel, air hit: one continuous combo ---------------
	await _reset(52.0)
	Input.action_press("p1_up")
	await _steps(2)
	await _press("p1_attack")
	await _steps(12)                      # launcher connects
	var launched: bool = p2.combo_hits >= 1
	Input.action_release("p1_up")
	await _press("p1_jump")
	await _steps(6)
	await _press("p1_attack")
	await _steps(10)
	_check("a launcher carries into an air combo",
		launched and p2.combo_hits >= 2,
		"combo=%d after launcher + air hit" % p2.combo_hits)
	await _shot("c10_air_combo")
	_release_all()
	await _steps(80)

	# --- the air string itself continues ------------------------------------
	await _reset(52.0)
	await _press("p1_jump")
	await _steps(8)
	await _press("p1_attack")
	await _steps(4)
	var first_air := p1.attack_id
	await _press("p1_attack")
	await _steps(4)
	_check("Naruto's air string continues into his air strong",
		first_air == "air_attack" and p1.attack_id == "strong_air",
		"%s -> %s" % [first_air, p1.attack_id])
	_release_all()
	await _steps(50)

	# --- Rasengan: special move 1 off Naruto's sheet ------------------------
	await _reset(60.0)
	_check("Naruto has the Rasengan from the sheet",
		p1.attacks.has("rasengan") and p1.lib.has_state("rasengan"),
		"17 frames expected, loaded=%s" % str(p1.lib.has_state("rasengan")))
	_check("the sphere FX came off the sheet too",
		p1.lib.has_state("rasengan_fx"), "rasengan_fx loaded")
	_check("the special is Naruto's alone, not shared",
		not p2.attacks.has("rasengan"),
		"Sasuke has it: %s" % str(p2.attacks.has("rasengan")))

	await _press("p1_special")
	await _steps(4)
	_check("the special button throws the Rasengan",
		p1.attack_id == "rasengan" and p1.state_name() == "rasengan",
		"attack=%s anim=%s" % [p1.attack_id, p1.state_name()])
	await _steps(20)
	_check("the sphere appears while he charges", p1.fx_active(),
		"fx up at tick %d" % p1.attack_tick)
	await _shot("c11_rasengan_charge")
	hp_before = p2.health
	await _steps(45)
	_check("the Rasengan hits harder than a light attack",
		p2.health <= hp_before - 100,
		"Sasuke hp %d -> %d" % [hp_before, p2.health])
	await _shot("c12_rasengan_hit")
	await _steps(40)
	_check("the sphere is gone once the move ends", not p1.fx_active(),
		"state=%s" % p1.state_name())
	_release_all()
	await _steps(40)

	# --- and a landed normal cancels into it --------------------------------
	await _reset(56.0)
	await _press("p1_attack")
	await _steps(8)
	var hit := p1.hit_consumed
	await _press("p1_special")
	await _steps(4)
	_check("a connected attack cancels into the special",
		hit and p1.attack_id == "rasengan",
		"hit=%s then %s" % [str(hit), p1.attack_id])
	_release_all()
	await _steps(90)

	print("\n==== COMBAT TEST ====")
	for r in results:
		print(r)
	print("==== %d checks, %d failed ====" % [results.size(), failures])
	get_tree().quit(1 if failures > 0 else 0)

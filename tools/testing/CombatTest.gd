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

func _hold(a: String) -> void:
	Input.action_press(a)

func _release_all() -> void:
	for p in ["p1", "p2"]:
		for a in ["left", "right", "up", "down", "jump", "dash", "attack",
				  "guard", "special"]:
			Input.action_release("%s_%s" % [p, a])

func _reset_form_keep(f: Fighter) -> void:
	## Put a fighter back on its feet without dropping the form it is in.
	f.health = f.max_health
	f.guard_meter = f.max_guard
	f.hitstop = 0
	f.velocity = Vector2.ZERO
	f._set_state(Fighter.S.IDLE, true)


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
	# The label covers two complete versions, so both are checked.
	await _reset(60.0)
	_check("Naruto has both Rasengan versions from the sheet",
		p1.attacks.has("rasengan_solo") and p1.lib.has_state("rasengan_solo")
		and p1.attacks.has("rasengan_clone") and p1.lib.has_state("rasengan_clone"),
		"solo=%s clone=%s" % [str(p1.lib.has_state("rasengan_solo")),
							  str(p1.lib.has_state("rasengan_clone"))])
	_check("the sphere FX came off the sheet too",
		p1.lib.has_state("rasengan_fx"), "rasengan_fx loaded")
	_check("the special is Naruto's alone, not shared",
		not p2.attacks.has("rasengan_solo") and not p2.attacks.has("rasengan_clone"),
		"Sasuke has it: %s" % str(p2.attacks.has("rasengan_solo")))

	# Per-frame timing has to add up to the gameplay timing, or the sprite and
	# the hitbox drift apart.
	var timing_ok := true
	var timing_detail := ""
	for id in ["rasengan_solo", "rasengan_clone"]:
		var a: Dictionary = p1.attacks[id]
		var holds: Array = a.get("holds", [])
		var sum := 0
		for h in holds:
			sum += int(h)
		var total: int = int(a["startup"]) + int(a["active"]) + int(a["recovery"])
		var count := p1.lib.sprite_frames.get_frame_count(String(a["anim"]))
		if sum != total or holds.size() != count:
			timing_ok = false
		timing_detail += "%s %d/%d frames %d/%d  " % [id, sum, total, holds.size(), count]
	_check("each version's frame timing matches its hitbox timing",
		timing_ok, timing_detail)

	await _press("p1_special")
	await _steps(4)
	_check("the special button throws the solo Rasengan",
		p1.attack_id == "rasengan_solo" and p1.state_name() == "rasengan_solo",
		"attack=%s anim=%s" % [p1.attack_id, p1.state_name()])
	_check("the sphere appears as he forms it", p1.fx_active(),
		"fx up at tick %d" % p1.attack_tick)
	await _steps(12)
	await _shot("c11_rasengan_solo_charge")
	hp_before = p2.health
	await _steps(24)
	_check("the solo Rasengan hits harder than a light attack",
		p2.health <= hp_before - 80,
		"Sasuke hp %d -> %d" % [hp_before, p2.health])
	await _shot("c12_rasengan_solo_hit")
	await _steps(40)
	_check("the sphere is gone once the move ends", not p1.fx_active(),
		"state=%s" % p1.state_name())
	_release_all()
	await _steps(40)

	# --- forward + special is the clone version, and it charges in ----------
	await _reset(200.0)
	_hold("p1_right")
	await _press("p1_special")
	await _steps(4)
	_check("forward and special is the clone-assisted Rasengan",
		p1.attack_id == "rasengan_clone" and p1.state_name() == "rasengan_clone",
		"attack=%s" % p1.attack_id)
	await _steps(16)
	await _shot("c13_rasengan_clone_charge")
	var x_before := p1.global_position.x
	await _steps(28)
	_check("the clone version covers ground while its run frames play",
		p1.global_position.x - x_before > 70.0,
		"moved %.0fpx" % (p1.global_position.x - x_before))
	hp_before = p2.health
	await _steps(22)
	_check("the clone Rasengan lands and hits hardest",
		p2.health <= hp_before - 120,
		"Sasuke hp %d -> %d" % [hp_before, p2.health])
	await _shot("c14_rasengan_clone_hit")
	_release_all()
	await _steps(70)

	# --- per-frame timing really drives the sprite --------------------------
	await _reset(60.0)
	await _press("p1_special")
	await _steps(2)
	var f_early := p1.sprite_frame()
	await _steps(24)
	var f_mid := p1.sprite_frame()
	_check("the charge frames hold while the strike frames run",
		f_early == 0 and f_mid >= 3 and f_mid <= 5,
		"frame %d at tick 2, frame %d at tick 26" % [f_early, f_mid])
	_release_all()
	await _steps(70)

	# --- and a landed normal cancels into it --------------------------------
	await _reset(56.0)
	await _press("p1_attack")
	await _steps(8)
	var hit := p1.hit_consumed
	await _press("p1_special")
	await _steps(4)
	_check("a connected attack cancels into the special",
		hit and p1.attack_id == "rasengan_solo",
		"hit=%s then %s" % [str(hit), p1.attack_id])
	_release_all()
	await _steps(90)

	# --- Naruto's remaining specials off the sheet --------------------------
	await _reset(200.0)
	for id in ["kage_bunshin", "oodama", "kuchiyose", "kyuubi",
			   "kyuubi_rush", "rasen_shuriken"]:
		var d: Dictionary = p1.attacks.get(id, {})
		var sum := 0
		for h in d.get("holds", []):
			sum += int(h)
		var want: int = int(d.get("startup", 0)) + int(d.get("active", 0)) \
			+ int(d.get("recovery", 0))
		var n: int = p1.lib.sprite_frames.get_frame_count(String(d.get("anim", id)))
		_check("%s is wired to its own frames" % id,
			not d.is_empty() and sum == want and d.get("holds", []).size() == n,
			"%d/%d ticks, %d/%d frames" % [sum, want, d.get("holds", []).size(), n])

	# special in the air: the clone barrage
	await _reset(90.0)
	await _press("p1_jump")
	await _steps(8)
	await _press("p1_special")
	await _steps(4)
	_check("special in the air is Kage Bunshin",
		p1.attack_id == "kage_bunshin", "attack=%s" % p1.attack_id)
	await _steps(14)
	await _shot("c15_kage_bunshin")
	_release_all()
	await _steps(90)

	# up + special: the rising Oodama launches
	await _reset(64.0)
	_hold("p1_up")
	await _press("p1_special")
	await _steps(4)
	_check("up and special is the Rising Oodama Rasengan",
		p1.attack_id == "oodama", "attack=%s" % p1.attack_id)
	hp_before = p2.health
	var launch_vy := 0.0
	for i in 40:
		await _steps(1)
		if p2.health < hp_before and is_zero_approx(launch_vy):
			launch_vy = p2.velocity.y
			await _shot("c16_oodama")
	_check("the Oodama launches Sasuke off the ground",
		p2.health < hp_before and launch_vy < -300.0,
		"hp %d -> %d, launch vy %.0f" % [hp_before, p2.health, launch_vy])
	_release_all()
	await _steps(100)

	# down + special: the summon slam
	await _reset(60.0)
	_hold("p1_down")
	await _press("p1_special")
	await _steps(4)
	_check("down and special is Kuchiyose no Jutsu",
		p1.attack_id == "kuchiyose", "attack=%s" % p1.attack_id)
	await _steps(24)
	await _shot("c17_kuchiyose")
	_release_all()
	await _steps(80)

	# --- transformation: guard + special ------------------------------------
	await _reset(200.0)
	_hold("p1_guard")
	await _press("p1_special")
	await _steps(4)
	_check("guard and special starts the transformation",
		p1.attack_id == "kyuubi", "attack=%s" % p1.attack_id)
	await _steps(46)
	_check("Naruto comes out of it in Kyuubi Chakra Mode",
		p1.form == "kyuubi" and p1.damage_scale > 1.0,
		"form=%s damage x%.2f" % [p1.form, p1.damage_scale])
	await _shot("c18_kyuubi_form")
	_release_all()
	await _steps(6)

	# the form swaps the neutral special for the rushing strike
	p1.global_position = Vector2(700.0, stage.ground_y)
	p2.global_position = Vector2(800.0, stage.ground_y)
	p2.health = p2.max_health
	await _steps(4)
	await _press("p1_special")
	await _steps(4)
	_check("in form the special button is the rushing strike",
		p1.attack_id == "kyuubi_rush", "attack=%s" % p1.attack_id)
	hp_before = p2.health
	await _steps(24)
	_check("the rushing strike connects",
		p2.health < hp_before, "Sasuke hp %d -> %d" % [hp_before, p2.health])
	await _shot("c19_kyuubi_rush")
	_release_all()
	await _steps(40)

	# guard + special again goes up to Kurama mode and throws the shuriken
	_reset_form_keep(p1)
	p1.global_position = Vector2(600.0, stage.ground_y)
	p2.global_position = Vector2(820.0, stage.ground_y)
	p2.health = p2.max_health
	await _steps(4)
	_hold("p1_guard")
	await _press("p1_special")
	await _steps(4)
	_check("guard and special again is the Fuuton Rasen Shuriken",
		p1.attack_id == "rasen_shuriken", "attack=%s" % p1.attack_id)
	_release_all()
	hp_before = p2.health
	await _steps(48)
	await _shot("c20_rasen_shuriken")
	for i in 34:
		await _steps(1)
		if p2.health < hp_before:
			break
	_check("the thrown disc reaches Sasuke across the gap",
		p2.health < hp_before, "Sasuke hp %d -> %d" % [hp_before, p2.health])
	await _steps(40)
	_check("the throw leaves Naruto in Kurama Chakra Mode",
		p1.form == "kurama", "form=%s" % p1.form)
	_release_all()
	await _steps(40)

	# the form runs out on its own
	p1.form_ticks = 2
	await _steps(6)
	_check("the form times out back to base",
		p1.form == "" and is_equal_approx(p1.damage_scale, 1.0),
		"form='%s' damage x%.2f" % [p1.form, p1.damage_scale])

	# --- Sasuke's own specials, none of them shared with Naruto -------------
	await _reset(200.0)
	p1.enter_form("")
	for id in ["katon", "chidori", "kirin", "tsukuyomi"]:
		var d: Dictionary = p2.attacks.get(id, {})
		var sum2 := 0
		for h in d.get("holds", []):
			sum2 += int(h)
		var want2: int = int(d.get("startup", 0)) + int(d.get("active", 0)) \
			+ int(d.get("recovery", 0))
		var n2: int = p2.lib.sprite_frames.get_frame_count(String(d.get("anim", id)))
		_check("Sasuke's %s is wired to its own frames" % id,
			not d.is_empty() and sum2 == want2 and d.get("holds", []).size() == n2,
			"%d/%d ticks, %d/%d frames" % [sum2, want2, d.get("holds", []).size(), n2])
	_check("the two fighters share no special move",
		not p1.attacks.has("chidori") and not p2.attacks.has("rasengan_solo"),
		"Naruto has chidori: %s, Sasuke has rasengan: %s"
			% [str(p1.attacks.has("chidori")), str(p2.attacks.has("rasengan_solo"))])

	await _reset(70.0)
	_hold("p2_left")                      # p2 faces left, so left is forward
	await _press("p2_special")
	await _steps(4)
	_check("Sasuke's forward special is the Katon",
		p2.attack_id == "katon", "attack=%s" % p2.attack_id)
	hp_before = p1.health
	await _steps(30)
	await _shot("c21_katon")
	await _steps(24)
	_check("the Katon burns Naruto",
		p1.health < hp_before, "Naruto hp %d -> %d" % [hp_before, p1.health])
	_release_all()
	await _steps(70)

	await _reset(120.0)
	await _press("p2_special")
	await _steps(4)
	_check("Sasuke's neutral special is the Chidori",
		p2.attack_id == "chidori", "attack=%s" % p2.attack_id)
	hp_before = p1.health
	await _steps(44)
	_check("the Chidori charges in and connects",
		p1.health < hp_before, "Naruto hp %d -> %d" % [hp_before, p1.health])
	await _shot("c22_chidori")
	_release_all()
	await _steps(70)

	await _reset(70.0)
	_hold("p2_up")
	await _press("p2_special")
	await _steps(4)
	_check("up and special is the Kirin", p2.attack_id == "kirin",
		"attack=%s" % p2.attack_id)
	await _steps(50)
	await _shot("c23_kirin")
	_release_all()
	await _steps(80)

	await _reset(60.0)
	_hold("p2_down")
	await _press("p2_special")
	await _steps(4)
	_check("down and special is the Tsukuyomi",
		p2.attack_id == "tsukuyomi", "attack=%s" % p2.attack_id)
	await _steps(20)
	await _shot("c24_tsukuyomi")
	_check("the Tsukuyomi holds Naruto far longer than it hurts him",
		p1.state_name().begins_with("hurt") or p1.state == Fighter.S.HURT,
		"Naruto state=%s" % p1.state_name())
	_release_all()
	await _steps(90)

	print("\n==== COMBAT TEST ====")
	for r in results:
		print(r)
	print("==== %d checks, %d failed ====" % [results.size(), failures])
	get_tree().quit(1 if failures > 0 else 0)

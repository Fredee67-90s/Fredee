extends Node
## Every attack of the three fighters added from the new sheets is driven
## here: each move is started in range and has to take health off, each
## special has to be the one its input slot picks, and each transformation
## has to enter the form it declares and then run out.

const WHO := ["Itadori", "SasukeCloak", "SasukeAdult", "Boruto", "Superman"]

var stage: Stage
var results: Array[String] = []
var failures := 0


func _ready() -> void:
	for who in WHO:
		await _run(who)
	print("==== NEWCOMERS TEST ====")
	for r in results:
		print(r)
	print("==== %d checks, %d failed ====" % [results.size(), failures])
	get_tree().quit(1 if failures > 0 else 0)


func _check(name: String, ok: bool, detail: String) -> void:
	results.append("%s  %-44s %s" % ["PASS" if ok else "FAIL", name, detail])
	if not ok:
		failures += 1


func _steps(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _release_all() -> void:
	for a in ["left", "right", "up", "down", "jump", "dash", "attack",
			  "guard", "special"]:
		Input.action_release("p1_%s" % a)


func _reset(gap: float, form: String) -> void:
	_release_all()
	var p1 := stage.p1
	var p2 := stage.p2
	p1.global_position = Vector2(620.0, stage.ground_y)
	p2.global_position = Vector2(620.0 + gap, stage.ground_y)
	for f in [p1, p2]:
		f.velocity = Vector2.ZERO
		f.health = f.max_health
		f.guard_meter = f.max_guard
		f.hitstop = 0
		f.combo_hits = 0
		f._set_state(Fighter.S.IDLE, true)
	p1.enter_form(form)
	await _steps(3)


func _run(who: String) -> void:
	stage = preload("res://Scenes/TestStage.tscn").instantiate()
	stage.left_character = who
	stage.right_character = "Naruto"
	stage.show_debug = false
	add_child(stage)
	await get_tree().process_frame
	await _steps(2)
	var p1 := stage.p1
	var attacks: Dictionary = p1.attacks

	# --- 1. every attack lands ------------------------------------------
	var dead: Array[String] = []
	var buffs := 0
	for id in attacks:
		## A transformation carries no hitbox by design - it is checked
		## further down, by the form it leaves the fighter in.
		if String(attacks[id].get("input", "")) == "transform":
			buffs += 1
			if int(attacks[id].get("damage", 0)) != 0:
				dead.append("%s: a transformation with damage on it" % id)
			continue
		var form := String(attacks[id].get("requires_form", ""))
		var landed := false
		## Close-range moves (the uppercuts especially) do not reach across a
		## comfortable gap, so a move that misses is tried again up close
		## before it is called dead.
		for gap in [66.0, 44.0]:
			await _reset(gap, form)
			if not p1.start_attack(id):
				dead.append("%s: would not start" % id)
				break
			var hp: int = stage.p2.health
			var ticks := 0
			while p1.attack_id != "" and ticks < 240:
				await get_tree().physics_frame
				ticks += 1
			if stage.p2.health < hp:
				landed = true
				break
		if not landed and not dead.has("%s: would not start" % id):
			dead.append("%s: no damage" % id)
	_check("%s: every attack lands" % who, dead.is_empty(),
		   "%d attacks (%d transformations), dead: %s"
		   % [attacks.size(), buffs,
			  "none" if dead.is_empty() else str(dead)])

	# --- 2. each special input slot picks its move ------------------------
	var slots := {"special": 0.0, "special_forward": 1.0, "special_up": 0.0,
				  "special_down": 0.0}
	var forms: Array = [""] + p1.forms.keys()
	var wrong: Array[String] = []
	var seen := 0
	for form in forms:
		for slot in slots:
			var want := ""
			for id in attacks:
				if String(attacks[id].get("input", "")) == slot \
						and String(attacks[id].get("requires_form", "")) == form:
					want = id
					break
			if want == "":
				continue
			seen += 1
			await _reset(66.0, form)
			if slot == "special_up":
				Input.action_press("p1_up")
			elif slot == "special_down":
				Input.action_press("p1_down")
			await _steps(2)
			var got := p1._pick_special(slots[slot])
			_release_all()
			if got != want:
				wrong.append("%s/%s: wanted %s got %s" % [form, slot, want, got])
	_check("%s: each special slot picks its move" % who, wrong.is_empty(),
		   "%d slots, wrong: %s" % [seen,
								   "none" if wrong.is_empty() else str(wrong)])

	# --- 3. the air special, in the air ----------------------------------
	for form in forms:
		var want := ""
		for id in attacks:
			if String(attacks[id].get("input", "")) == "special_air" \
					and String(attacks[id].get("requires_form", "")) == form:
				want = id
				break
		if want == "":
			continue
		await _reset(66.0, form)
		p1.global_position.y -= 60.0
		p1.velocity.y = -40.0
		await _steps(2)
		var got := p1._pick_special(0.0)
		_check("%s: the air special is %s%s" % [who, want,
				"" if form == "" else " in " + form], got == want,
			   "picked %s, on floor %s" % [got, p1.is_on_floor()])

	# --- 3b. every move that names an effect actually shows it ------------
	var fxbad: Array[String] = []
	var fxseen := 0
	for id in attacks:
		if not attacks[id].has("fx"):
			continue
		fxseen += 1
		var fx := String(attacks[id]["fx"])
		if not p1.lib.has_state(fx):
			fxbad.append("%s: no animation '%s'" % [id, fx])
			continue
		await _reset(66.0, String(attacks[id].get("requires_form", "")))
		p1.start_attack(id)
		var up := false
		var ticks := 0
		while p1.attack_id != "" and ticks < 240:
			await get_tree().physics_frame
			ticks += 1
			if p1._fx != null and is_instance_valid(p1._fx) \
					and p1._fx.animation == fx:
				up = true
		if not up:
			fxbad.append("%s: '%s' never appeared" % [id, fx])
	if fxseen > 0:
		_check("%s: every effect it names appears" % who, fxbad.is_empty(),
			   "%d effects, bad: %s" % [fxseen,
									   "none" if fxbad.is_empty() else str(fxbad)])

	# --- 4. transformations ----------------------------------------------
	for id in attacks:
		if String(attacks[id].get("input", "")) != "transform":
			continue
		var into := String(attacks[id].get("enters_form", ""))
		await _reset(66.0, String(attacks[id].get("requires_form", "")))
		p1.start_attack(id)
		var ticks := 0
		while p1.attack_id != "" and ticks < 240:
			await get_tree().physics_frame
			ticks += 1
		_check("%s: %s enters %s" % [who, id, into], p1.form == into,
			   "form is '%s' after %d ticks, %d left" % [p1.form, ticks,
														 p1.form_ticks])
		var kept: int = p1.form_ticks
		p1.form_ticks = 2
		await _steps(4)
		_check("%s: %s runs out" % [who, into], p1.form == "",
			   "form is '%s' (lasts %d ticks)" % [p1.form, kept])

	stage.queue_free()
	await get_tree().process_frame

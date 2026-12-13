extends Node
## The character-select screen: it lists whatever is on disk, each side can
## move and lock independently, and locking both starts the match with the
## two fighters that were chosen.

var results: Array[String] = []
var failures := 0
var sel: CharacterSelect


func _ready() -> void:
	sel = preload("res://Scenes/CharacterSelect.tscn").instantiate()
	add_child(sel)
	await get_tree().process_frame
	run_tests()


func _check(name: String, ok: bool, detail: String) -> void:
	results.append("%s  %-42s %s" % ["PASS" if ok else "FAIL", name, detail])
	if not ok:
		failures += 1


func _steps(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _press(a: String) -> void:
	Input.action_press(a)
	await _steps(2)
	Input.action_release(a)
	await _steps(2)


func run_tests() -> void:
	var on_disk := CharacterLibrary.list_characters()
	_check("the screen lists every fighter on disk",
		sel.roster == on_disk and on_disk.size() >= 3,
		"%d: %s" % [sel.roster.size(), ", ".join(sel.roster)])
	_check("the two sides start on different fighters",
		sel.picks[0] != sel.picks[1],
		"%s vs %s" % [sel.roster[sel.picks[0]], sel.roster[sel.picks[1]]])

	# --- one pad picks both sides, the way a phone has to work -----------
	sel._solo = true
	sel._hot = 0
	sel.picks = [0, 1]
	sel.locked = [false, false]
	await _press("p1_right")
	_check("on one pad the P1 cursor moves first",
		sel.picks[0] == 1 % sel.roster.size() and sel.picks[1] == 1,
		"p1 on %d, p2 on %d" % [sel.picks[0], sel.picks[1]])
	await _press("p1_attack")
	_check("locking P1 hands the same pad to P2",
		sel.locked[0] and not sel.locked[1] and sel._hot == 1,
		"locked %s, pad on side %d" % [str(sel.locked), sel._hot])
	var p1_was: int = sel.picks[0]
	await _press("p1_right")
	_check("the pad then moves P2, not P1",
		sel.picks[0] == p1_was and sel.picks[1] == (2 % sel.roster.size()),
		"p1 on %d, p2 on %d" % [sel.picks[0], sel.picks[1]])
	await _press("p2_right")
	_check("the second keyboard is ignored on one pad",
		sel.picks[1] == (2 % sel.roster.size()),
		"p2 on %d" % sel.picks[1])
	await _press("p1_guard")
	_check("guard hands the pad back to P1",
		sel._hot == 0 and not sel.locked[0],
		"pad on side %d, locked %s" % [sel._hot, str(sel.locked)])
	sel._solo = false
	sel._hot = 0
	sel.picks = [0, 1]
	sel.locked = [false, false]
	sel._refresh()
	await _steps(2)

	var before: int = sel.picks[0]
	await _press("p1_right")
	_check("P1 moves along the roster", sel.picks[0] != before,
		"%s -> %s" % [sel.roster[before], sel.roster[sel.picks[0]]])

	# wrap round the end rather than stopping dead
	sel.picks[0] = sel.roster.size() - 1
	await _press("p1_right")
	_check("the roster wraps round", sel.picks[0] == 0,
		"landed on %s" % sel.roster[sel.picks[0]])

	var p2_before: int = sel.picks[1]
	await _press("p1_left")
	_check("one side's choice does not move the other",
		sel.picks[1] == p2_before, "P2 still on %s" % sel.roster[p2_before])

	# lock P1, and its cursor stops moving
	await _press("p1_attack")
	var locked_on: int = sel.picks[0]
	await _press("p1_right")
	_check("a locked side stops choosing",
		sel.locked[0] and sel.picks[0] == locked_on,
		"locked on %s" % sel.roster[locked_on])
	await _press("p1_guard")
	_check("guard unlocks it again", not sel.locked[0], "unlocked")

	# pick a known pair, lock both, and the match starts with them
	sel.picks[0] = sel.roster.find("Itadori")
	sel.picks[1] = sel.roster.find("Naruto")
	await _press("p1_attack")
	await _press("p2_attack")
	await _steps(6)
	var stage: Stage = null
	for n in get_tree().root.get_children():
		if n is Stage:
			stage = n
	_check("locking both sides starts the match", stage != null,
		"stage %s" % ("up" if stage != null else "missing"))
	if stage != null:
		await get_tree().physics_frame
		await get_tree().physics_frame
		_check("the match uses the fighters that were picked",
			stage.left_character == "Itadori" and stage.right_character == "Naruto",
			"%s vs %s" % [stage.left_character, stage.right_character])
		_check("both fighters are really on the stage",
			stage.p1 != null and stage.p2 != null
				and stage.p1.character_name == "Itadori"
				and stage.p2.character_name == "Naruto",
			"p1=%s p2=%s" % [
				"-" if stage.p1 == null else stage.p1.character_name,
				"-" if stage.p2 == null else stage.p2.character_name])
		# and the new fighter actually fights
		await get_tree().physics_frame
		stage.p1.start_attack("cursed_jab")
		await get_tree().physics_frame
		_check("the new fighter's special runs",
			stage.p1.attack_id == "cursed_jab"
				and stage.p1.state_name() == "cursed_jab",
			"attack=%s anim=%s" % [stage.p1.attack_id, stage.p1.state_name()])

	print("\n==== SELECT TEST ====")
	for r in results:
		print(r)
	print("==== %d checks, %d failed ====" % [results.size(), failures])
	get_tree().quit(1 if failures > 0 else 0)

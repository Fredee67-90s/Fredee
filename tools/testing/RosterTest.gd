extends Node
## Every fighter in Characters/ is checked the same way, so a new one that is
## wired up wrongly fails here instead of in a match: its states all load, its
## attacks point at real animations, and its per-frame timing adds up.

var results: Array[String] = []
var failures := 0
var stage: Stage


func _ready() -> void:
	stage = preload("res://Scenes/TestStage.tscn").instantiate()
	stage.show_debug = false
	add_child(stage)
	await get_tree().physics_frame
	run_tests()


func _check(name: String, ok: bool, detail: String) -> void:
	results.append("%s  %-44s %s" % ["PASS" if ok else "FAIL", name, detail])
	if not ok:
		failures += 1


func run_tests() -> void:
	var names := CharacterLibrary.list_characters()
	_check("the roster is found on disk", names.size() >= 3,
		"%d fighters: %s" % [names.size(), ", ".join(names)])

	for who in names:
		var lib := CharacterLibrary.load_character(who)
		var cfg: Dictionary = lib.config
		var sf: SpriteFrames = lib.sprite_frames
		_check("%s loads its sprite frames" % who, sf != null and
			sf.get_animation_names().size() > 0,
			"%d animations" % (0 if sf == null else sf.get_animation_names().size()))
		if sf == null:
			continue

		# every state named in character.json really exists
		var missing: Array[String] = []
		for st in cfg.get("states", {}):
			if not sf.has_animation(st) or sf.get_frame_count(st) == 0:
				missing.append(st)
		_check("%s has every state it declares" % who, missing.is_empty(),
			"missing: %s" % ("none" if missing.is_empty() else ", ".join(missing)))

		# The states the engine asks for by name.  "walk" is not on the list:
		# two of the sheets simply have no walk cycle, and the fighter falls
		# back to its run rather than have one invented for it - a question
		# that is still open with the designer.
		var required := ["idle", "run", "jump_rise", "jump_fall",
						 "land", "dash", "guard", "hurt", "knockdown"]
		var absent: Array[String] = []
		for st in required:
			if not sf.has_animation(st):
				absent.append(st)
		_check("%s covers the states the engine needs" % who, absent.is_empty(),
			"absent: %s%s" % ["none" if absent.is_empty() else ", ".join(absent),
				"" if sf.has_animation("walk") else "  (no walk on its sheet)"])

		# attacks point at animations, and their timing adds up
		var bad: Array[String] = []
		for id in cfg.get("attacks", {}):
			var d: Dictionary = cfg["attacks"][id]
			var anim: String = String(d.get("anim", id))
			if not sf.has_animation(anim):
				bad.append("%s->%s?" % [id, anim])
				continue
			var holds: Array = d.get("holds", [])
			if holds.is_empty():
				continue
			var sum := 0
			for h in holds:
				sum += int(h)
			var want: int = int(d.get("startup", 0)) + int(d.get("active", 0)) \
				+ int(d.get("recovery", 0))
			if sum != want or holds.size() != sf.get_frame_count(anim):
				bad.append("%s %d/%d ticks %d/%d frames"
					% [id, sum, want, holds.size(), sf.get_frame_count(anim)])
		_check("%s's attacks line up with its frames" % who, bad.is_empty(),
			"bad: %s" % ("none" if bad.is_empty() else "; ".join(bad)))

		# a form a move enters has to be declared
		var forms: Dictionary = cfg.get("forms", {})
		var ghosts: Array[String] = []
		for id in cfg.get("attacks", {}):
			var f = cfg["attacks"][id].get("enters_form", "")
			if String(f) != "" and not forms.has(String(f)):
				ghosts.append("%s->%s" % [id, String(f)])
		_check("%s only enters forms it declares" % who, ghosts.is_empty(),
			"%d forms, dangling: %s"
				% [forms.size(), "none" if ghosts.is_empty() else ", ".join(ghosts)])

	# two fighters from different sheets stand at a believable height together
	var heights := {}
	for who in names:
		var lib := CharacterLibrary.load_character(who)
		var tex := lib.sprite_frames.get_frame_texture("idle", 0)
		var sc := float(lib.config.get("sprite_scale", 1.0))
		heights[who] = tex.get_size().y * sc
	var hs: Array = heights.values()
	hs.sort()
	_check("nobody towers over anybody else", hs[-1] <= hs[0] * 1.25,
		str(heights))

	print("\n==== ROSTER TEST ====")
	for r in results:
		print(r)
	print("==== %d checks, %d failed ====" % [results.size(), failures])
	get_tree().quit(1 if failures > 0 else 0)

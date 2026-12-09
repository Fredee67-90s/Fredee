extends Node
## Drives a real head-on sprint until the Sprint Clash fires, then checks the
## sequence actually PLAYED (rather than refusing) and that the once-per-match
## flag was consumed end to end.

const ARENA := preload("res://scenes/arena/test_arena.tscn")

var _started := false
var _finished := false
var _refused := false
var _winner := ""
var _loser := ""
var _impacts := 0


func _ready() -> void:
	MatchState.start_new_match()
	var arena := ARENA.instantiate()
	add_child(arena)
	await get_tree().process_frame

	var a: Fighter = arena.get_node("YSort/Naruto")
	var b: Fighter = arena.get_node("YSort/Sasuke")
	var seq: ClashSequence = arena.get_node("ClashSequence")
	seq.sequence_started.connect(func(_x, _y): _started = true)
	seq.sequence_refused.connect(func(_m): _refused = true)
	seq.beat_impact.connect(func(_p, _s): _impacts += 1)
	seq.sequence_finished.connect(func(w, l):
		_finished = true
		_winner = str(w.name); _loser = str(l.name))

	for f in [a, b]:
		for c in f.get_children():
			if c is InputSource:
				c.set("enabled", false)
		var sc := ScriptedInputSource.new()
		f.add_child(sc); f.input_sources.append(sc)
	a.global_position = Vector2(-240, 0)
	b.global_position = Vector2(240, 0)
	_drive(a, Vector2(1, 0)); _drive(b, Vector2(-1, 0))

	var frames := 0
	while frames < 600 and not (_finished or _refused):
		await get_tree().physics_frame
		frames += 1

	var ok := 0; var fail := 0
	print("\n--- Sprint Clash playback ---")
	for label in [
		["sequence played (not refused)", _started and not _refused],
		["sequence ran to completion", _finished],
		["impact beats fired", _impacts > 0],
		["a winner was decided", _winner != ""],
		["loser differs from winner", _winner != _loser and _loser != ""],
		["once-per-match flag consumed", MatchState.special_sprint_clash_used],
	]:
		if label[1]: ok += 1; print("  PASS  %s" % label[0])
		else: fail += 1; print("  FAIL  %s" % label[0])
	print("  winner=%s loser=%s impacts=%d" % [_winner, _loser, _impacts])
	print("==== %d passed, %d failed ====" % [ok, fail])
	get_tree().quit(1 if fail > 0 else 0)


func _drive(f: Fighter, dir: Vector2) -> void:
	for c in f.get_children():
		if c is ScriptedInputSource:
			c.vector = dir; c.sprint = true

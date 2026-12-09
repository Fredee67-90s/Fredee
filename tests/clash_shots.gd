extends Node
## Captures the full sequence: approach, sprint, clash exchange, aftermath.

const ARENA := preload("res://scenes/arena/test_arena.tscn")
var _a: Fighter
var _b: Fighter
var _n := 0
var _in_clash := false


func _ready() -> void:
	MatchState.start_new_match()
	var arena := ARENA.instantiate()
	add_child(arena)
	await get_tree().process_frame
	_a = arena.get_node("YSort/Naruto")
	_b = arena.get_node("YSort/Sasuke")
	var seq: ClashSequence = arena.get_node("ClashSequence")
	seq.sequence_started.connect(func(_x, _y): _in_clash = true)
	seq.sequence_finished.connect(func(_w, _l): _in_clash = false)

	for f in [_a, _b]:
		for c in f.get_children():
			if c is InputSource: c.set("enabled", false)
		var s := ScriptedInputSource.new(); f.add_child(s); f.input_sources.append(s)

	await _wait(40); await _shot("1_idle")
	_drive(_a, Vector2(1, 0), false); _drive(_b, Vector2(-1, 0), false)
	await _wait(40); await _shot("2_walk")

	_a.global_position = Vector2(-250, 0); _b.global_position = Vector2(250, 0)
	_drive(_a, Vector2(1, 0), true); _drive(_b, Vector2(-1, 0), true)
	await _wait(22); await _shot("3_sprint")

	# Capture through the exchange.
	var guard := 0
	while not _in_clash and guard < 240:
		await get_tree().process_frame; guard += 1
	for i in range(4):
		await _wait(7)
		await _shot("4_clash_%d" % i)
	while _in_clash and guard < 900:
		await get_tree().process_frame; guard += 1
	await _wait(10); await _shot("5_after")
	get_tree().quit(0)


func _drive(f: Fighter, d: Vector2, s: bool) -> void:
	for c in f.get_children():
		if c is ScriptedInputSource: c.vector = d; c.sprint = s


func _wait(n: int) -> void:
	for i in range(n): await get_tree().process_frame


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://cap_%s.png" % label)
	print("shot %s" % label)

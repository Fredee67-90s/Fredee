extends Node
## Scripted demo run for video capture: idle, walking, depth movement,
## the sprint clash, then proof it will not retrigger until a new match.

const ARENA := preload("res://scenes/arena/test_arena.tscn")

var _arena: Node2D
var _a: Fighter
var _b: Fighter


func _ready() -> void:
	MatchState.start_new_match()
	_arena = ARENA.instantiate()
	add_child(_arena)
	await get_tree().process_frame
	_a = _arena.get_node("YSort/Naruto")
	_b = _arena.get_node("YSort/Sasuke")
	for f in [_a, _b]:
		for c in f.get_children():
			if c is InputSource:
				c.set("enabled", false)
		var s := ScriptedInputSource.new()
		f.add_child(s)
		f.input_sources.append(s)
	await _run()
	get_tree().quit(0)


func _run() -> void:
	_place(-210.0, 210.0)
	await _hold(70)                                   # idle

	await _move(Vector2(1, 0), Vector2(-1, 0), false, 95)   # walk together
	await _move(Vector2(-0.6, -0.8), Vector2(0.6, 0.8), false, 95)  # depth / diagonal
	await _move(Vector2.ZERO, Vector2.ZERO, false, 35)

	_place(-250.0, 250.0)
	await _hold(25)
	await _move(Vector2(1, 0), Vector2(-1, 0), true, 230)   # sprint -> CLASH
	await _move(Vector2.ZERO, Vector2.ZERO, false, 110)     # aftermath

	# Second charge in the SAME match: must not retrigger.
	_place(-250.0, 250.0)
	await _move(Vector2(1, 0), Vector2(-1, 0), true, 150)
	await _move(Vector2.ZERO, Vector2.ZERO, false, 60)

	# New match re-arms it.
	_arena.reset_match()
	await _hold(60)
	await _move(Vector2(1, 0), Vector2(-1, 0), true, 200)
	await _hold(110)


func _place(ax: float, bx: float) -> void:
	_a.global_position = Vector2(ax, 0)
	_b.global_position = Vector2(bx, 0)
	_a.velocity = Vector2.ZERO
	_b.velocity = Vector2.ZERO


func _move(da: Vector2, db: Vector2, sprint: bool, frames: int) -> void:
	_drive(_a, da, sprint)
	_drive(_b, db, sprint)
	await _hold(frames)


func _drive(f: Fighter, d: Vector2, s: bool) -> void:
	for c in f.get_children():
		if c is ScriptedInputSource:
			c.vector = d
			c.sprint = s


func _hold(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame

extends Node
## Drives the arena and saves viewport frames, so movement and the clash can be
## eyeballed without a desktop. Run under xvfb; writes to user:// .

const ARENA := preload("res://scenes/arena/test_arena.tscn")

var _arena: Node2D
var _a: Fighter
var _b: Fighter
var _shots: int = 0


func _ready() -> void:
	_arena = ARENA.instantiate()
	add_child(_arena)
	await get_tree().process_frame
	_a = _arena.get_node("YSort/Naruto")
	_b = _arena.get_node("YSort/Sasuke")
	for f in [_a, _b]:
		for child in f.get_children():
			if child is InputSource:
				child.set("enabled", false)
		var s := ScriptedInputSource.new()
		f.add_child(s)
		f.input_sources.append(s)

	await _run()
	get_tree().quit(0)


func _run() -> void:
	# Idle
	await _wait(30)
	await _shot("01_idle")

	# Walking toward each other
	_drive(_a, Vector2(1, 0), false)
	_drive(_b, Vector2(-1, 0), false)
	await _wait(35)
	await _shot("02_walk")

	# Diagonal / depth movement
	_drive(_a, Vector2(0.7, -0.7), false)
	_drive(_b, Vector2(-0.7, 0.7), false)
	await _wait(35)
	await _shot("03_diagonal_depth")

	# Reset apart, then sprint head-on
	_a.global_position = Vector2(-240, 0)
	_b.global_position = Vector2(240, 0)
	_drive(_a, Vector2(1, 0), true)
	_drive(_b, Vector2(-1, 0), true)
	await _wait(25)
	await _shot("04_running")
	await _wait(25)
	await _shot("05_clash_contact")
	await _wait(20)
	await _shot("06_after")


func _drive(f: Fighter, dir: Vector2, sprint: bool) -> void:
	for child in f.get_children():
		if child is ScriptedInputSource:
			child.vector = dir
			child.sprint = sprint


func _wait(frames: int) -> void:
	for i in range(frames):
		await get_tree().process_frame


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := "user://shot_%s.png" % label
	img.save_png(path)
	_shots += 1
	print("saved %s -> %s" % [label, ProjectSettings.globalize_path(path)])

class_name Stage
extends Node2D
## Wires the two fighters to each other and to the camera, and holds the
## stage's own bounds.  One stage scene, any two characters.

@export var left_character := "Naruto"
@export var right_character := "Sasuke"
@export var stage_left := 40.0
@export var stage_right := 1560.0
@export var ground_y := 300.0
@export var show_debug := true
@export var screen_edge_margin := 26.0
@export var push_width := 34.0      ## fighters' pushbox width
@export var push_height := 58.0

const FIGHTER := preload("res://Scenes/Fighter.tscn")

var p1: Fighter
var p2: Fighter
var _cam: FightCamera
var _debug: Label


func _ready() -> void:
	p1 = _spawn(left_character, "p1", Vector2(620.0, ground_y), 1)
	p2 = _spawn(right_character, "p2", Vector2(820.0, ground_y), -1)
	p1.opponent = p2
	p2.opponent = p1

	_cam = $Camera
	_cam.stage_left = stage_left
	_cam.stage_right = stage_right
	_cam.ground_y = ground_y
	_cam.fighters = [p1.get_path(), p2.get_path()]
	_cam._ready()

	_debug = $UI/Debug
	_debug.visible = show_debug


func _spawn(character: String, prefix: String, pos: Vector2, face: int) -> Fighter:
	var f: Fighter = FIGHTER.instantiate()
	f.character_name = character
	f.input_prefix = prefix
	f.start_facing = face
	f.position = pos
	add_child(f)
	return f


func _physics_process(_delta: float) -> void:
	# Fighters stay inside the stage and inside what the camera shows, so the
	# pair can never drift apart far enough to lose one of them off-screen.
	var view := _cam.view_bounds() if _cam else Vector2(stage_left, stage_right)
	var lo := maxf(stage_left, view.x + screen_edge_margin)
	var hi := minf(stage_right, view.y - screen_edge_margin)
	if hi < lo:
		lo = stage_left
		hi = stage_right
	_resolve_pushboxes(lo, hi)
	for f in [p1, p2]:
		if f:
			f.global_position.x = clampf(f.global_position.x, lo, hi)
	if _debug and _debug.visible:
		_debug.text = "%s  %s  x=%d vx=%d  |  %s  %s  x=%d vx=%d" % [
			p1.character_name, p1.state_name(), int(p1.global_position.x), int(p1.velocity.x),
			p2.character_name, p2.state_name(), int(p2.global_position.x), int(p2.velocity.x)]


func _resolve_pushboxes(lo: float, hi: float) -> void:
	## Fighters have bodies: they shove each other instead of overlapping.
	## Characters at clearly different heights pass by, as in any 2D fighter.
	if p1 == null or p2 == null:
		return
	if absf(p1.global_position.y - p2.global_position.y) >= push_height:
		return
	var gap := p2.global_position.x - p1.global_position.x
	var overlap := push_width - absf(gap)
	if overlap <= 0.0:
		return
	var dir := 1.0 if gap >= 0.0 else -1.0
	var p1_pinned := p1.global_position.x <= lo + 0.5 or p1.global_position.x >= hi - 0.5
	var p2_pinned := p2.global_position.x <= lo + 0.5 or p2.global_position.x >= hi - 0.5
	if p1_pinned and not p2_pinned:
		p2.global_position.x += dir * overlap
	elif p2_pinned and not p1_pinned:
		p1.global_position.x -= dir * overlap
	else:
		p1.global_position.x -= dir * overlap * 0.5
		p2.global_position.x += dir * overlap * 0.5


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_F1:
		_debug.visible = not _debug.visible

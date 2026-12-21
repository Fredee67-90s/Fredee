class_name DemoPilot
extends Node
##
## Attract-mode pilot. Drives PlayerInput the way a person would, so the
## game can be recorded or left running on a screen without a controller.
##
## Enable by launching with:  godot -- --demo
##
## It writes only to PlayerInput, exactly like the HUD does, so it exercises
## the real control path rather than calling gameplay methods directly.
##

@export var engage_range: float = 430.0
@export var reload_at: int = 4

var player: Player
var input: PlayerInput

var _strafe: int = 1
var _strafe_timer: float = 0.0
var _dodge_cd: float = 0.0
var _action_cd: float = 0.0
var _dual_done: bool = false
var _crouch_timer: float = 0.0
var _aim_jitter: float = 0.0
var _last_x: float = 0.0
var _stuck: float = 0.0
var _want_move: float = 0.0


func setup(p: Player, i: PlayerInput) -> void:
	player = p
	input = i


func _process(delta: float) -> void:
	if player == null or input == null or not is_instance_valid(player):
		return

	_strafe_timer -= delta
	_dodge_cd -= delta
	_action_cd -= delta
	_crouch_timer -= delta
	_aim_jitter += delta

	# Intent is tracked here rather than read back from PlayerInput: the HUD
	# writes the same fields earlier in the frame, so they are not a record
	# of what this pilot asked for.
	var want_move := 0.0
	var want_aim := Vector2.ZERO
	var want_aim_strength := 0.0
	var want_fire := false
	var want_sprint := false
	var want_jump := false

	# Walking into a cover block is the one thing a scripted pilot does that
	# a person never would. Notice it and hop over.
	var moved := absf(player.global_position.x - _last_x)
	_last_x = player.global_position.x
	if moved < 0.6 and absf(_want_move) > 0.2 and player.is_on_floor():
		_stuck += delta
	else:
		_stuck = maxf(0.0, _stuck - delta * 2.0)
	if _stuck > 0.25:
		want_jump = true
		_stuck = 0.0

	var target := _nearest_enemy()

	# Settle in, then switch to dual pistols so the footage shows it.
	if not _dual_done and target != null:
		_dual_done = true
		input.touch_dual = true

	if target == null:
		# Nothing to shoot: sweep the area.
		want_move = 0.45 * signf(sin(_aim_jitter * 0.6))
		want_sprint = true
	else:
		var to: Vector2 = target.global_position - player.global_position
		var dist := absf(to.x)

		# Aim, with a little human wobble so it is not robotic.
		var muzzle: Vector2 = player.global_position + Vector2(0, -52)
		var aim_dir := (target.global_position + Vector2(0, -46) - muzzle).normalized()
		want_aim = aim_dir.rotated(sin(_aim_jitter * 7.0) * 0.045)
		want_aim_strength = 0.95

		if dist > engage_range:
			want_move = signf(to.x) * 0.9
			want_sprint = true
		else:
			if _strafe_timer <= 0.0:
				_strafe_timer = randf_range(0.6, 1.4)
				_strafe = -_strafe
			want_move = _strafe * 0.55
			if _crouch_timer <= 0.0:
				_crouch_timer = randf_range(2.5, 5.0)
				input.touch_crouch = not input.touch_crouch

		want_fire = dist < engage_range * 1.5

		if _action_cd <= 0.0:
			var in_mag: int = player.mag[player.weapon_index]
			if in_mag <= reload_at:
				input.touch_reload = true
				want_fire = false
				_action_cd = 1.6
			elif dist < 220.0 and _dodge_cd <= 0.0:
				input.touch_dodge = true
				_dodge_cd = randf_range(3.0, 5.5)
				_action_cd = 0.8
			elif randf() < 0.0022:
				input.touch_swap = true
				_action_cd = 1.2

	_want_move = want_move
	input.touch_move = want_move
	input.touch_aim = want_aim
	input.touch_aim_strength = want_aim_strength
	input.touch_fire = want_fire
	input.touch_sprint = want_sprint
	if want_jump:
		input.touch_jump = true


func _nearest_enemy() -> Node2D:
	var best: Node2D = null
	var best_d := INF
	for e in get_tree().get_nodes_in_group("enemy"):
		if not (e is Node2D):
			continue
		if e.has_method("is_alive") and not e.call("is_alive"):
			continue
		var d: float = (e as Node2D).global_position.distance_to(player.global_position)
		if d < best_d:
			best_d = d
			best = e as Node2D
	return best

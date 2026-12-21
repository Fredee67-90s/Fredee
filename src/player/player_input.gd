class_name PlayerInput
extends Node
##
## One place where touch and keyboard converge, so the character controller
## never cares which it is being driven by.
##
## The HUD writes `touch_*` every frame; keyboard is merged on top for
## desktop testing. Add a gamepad later by writing the same fields.
##

# --- continuous ---
var move: float = 0.0              ## -1 .. 1 horizontal
var aim: Vector2 = Vector2.ZERO    ## stick direction, zero when untouched
var aim_strength: float = 0.0      ## 0 .. 1, how far the stick is pushed

# --- held ---
var fire: bool = false
var sprint: bool = false
var crouch: bool = false

# --- edge triggered, consumed once ---
var reload_pressed: bool = false
var swap_pressed: bool = false
var dodge_pressed: bool = false
var dual_pressed: bool = false
var jump_pressed: bool = false

# --- written by the HUD ---
var touch_move: float = 0.0
var touch_aim: Vector2 = Vector2.ZERO
var touch_aim_strength: float = 0.0
var touch_fire: bool = false
var touch_sprint: bool = false
var touch_crouch: bool = false
var touch_reload := false
var touch_swap := false
var touch_dodge := false
var touch_dual := false
var touch_jump := false

## Firing from the aim stick alone (twin-stick style) as well as the button.
var fire_on_aim: bool = true


func _process(_delta: float) -> void:
	var kb_move := Input.get_axis("move_left", "move_right")
	move = clampf(touch_move + kb_move, -1.0, 1.0)

	var kb_aim := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("aim_up", "aim_down"))
	if touch_aim_strength > 0.05:
		aim = touch_aim
		aim_strength = touch_aim_strength
	elif kb_aim.length() > 0.1 and (Input.is_action_pressed("aim_up") or Input.is_action_pressed("aim_down")):
		aim = kb_aim.normalized()
		aim_strength = 1.0
	else:
		aim = Vector2.ZERO
		aim_strength = 0.0

	fire = touch_fire or Input.is_action_pressed("fire") \
		or (fire_on_aim and touch_aim_strength > 0.85)
	sprint = touch_sprint or Input.is_action_pressed("sprint")
	crouch = touch_crouch or Input.is_action_pressed("crouch")

	reload_pressed = touch_reload or Input.is_action_just_pressed("reload")
	swap_pressed = touch_swap or Input.is_action_just_pressed("swap_weapon")
	dodge_pressed = touch_dodge or Input.is_action_just_pressed("dodge")
	dual_pressed = touch_dual or Input.is_action_just_pressed("dual_mode")
	jump_pressed = touch_jump or Input.is_action_just_pressed("jump")

	touch_reload = false
	touch_swap = false
	touch_dodge = false
	touch_dual = false
	touch_jump = false

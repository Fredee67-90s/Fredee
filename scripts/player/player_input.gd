class_name PlayerInput
extends Node
## One ninja's movement intent.
##
## Everything that can drive a player — the touch HUD, the keyboard, and later a
## network peer or an AI — writes here; MovementController only ever reads here.
## Keeping intent separate from the body is what lets the same controller be
## driven remotely in Milestone 5 without a rewrite.
##
## Held inputs are stored as latched state (set on press, cleared on release)
## rather than per-frame flags, because _process and _physics_process do not run
## at the same rate: a flag cleared every physics tick would drop touch holds.

## --- Latched state written by the touch HUD ------------------------------
var touch_move_axis: Vector2 = Vector2.ZERO
## Run toggle, mirroring the reference's L3: latched on, not held.
var run_toggle: bool = false
var touch_jump_held: bool = false

## --- Resolved state read by the controllers -------------------------------
## Analog stick, dead-zoned. x = strafe, +y = forward.
var move_axis: Vector2 = Vector2.ZERO
## Camera look delta accumulated since it was last consumed, in pixels.
var look_delta: Vector2 = Vector2.ZERO
var jump_held: bool = false

## --- Edge-triggered intents ----------------------------------------------
## Buffered so a tap just before touchdown still fires on landing.
const BUFFER_TIME := 0.14

var _jump_buffered: bool = false
var _dash_buffered: bool = false
var _chakra_jump_buffered: bool = false
var _jump_buffer_timer: float = 0.0
var _dash_buffer_timer: float = 0.0
var _chakra_jump_buffer_timer: float = 0.0


func press_jump() -> void:
	_jump_buffered = true
	_jump_buffer_timer = BUFFER_TIME


func press_dash() -> void:
	_dash_buffered = true
	_dash_buffer_timer = BUFFER_TIME


func press_chakra_jump() -> void:
	_chakra_jump_buffered = true
	_chakra_jump_buffer_timer = BUFFER_TIME


func consume_jump() -> bool:
	if _jump_buffered:
		_jump_buffered = false
		return true
	return false


func consume_dash() -> bool:
	if _dash_buffered:
		_dash_buffered = false
		return true
	return false


func consume_chakra_jump() -> bool:
	if _chakra_jump_buffered:
		_chakra_jump_buffered = false
		return true
	return false


## Returns the accumulated look delta and clears it, so it is never applied twice.
func consume_look() -> Vector2:
	var d := look_delta
	look_delta = Vector2.ZERO
	return d


func tick_buffers(delta: float) -> void:
	if _jump_buffered:
		_jump_buffer_timer -= delta
		if _jump_buffer_timer <= 0.0:
			_jump_buffered = false
	if _dash_buffered:
		_dash_buffer_timer -= delta
		if _dash_buffer_timer <= 0.0:
			_dash_buffered = false
	if _chakra_jump_buffered:
		_chakra_jump_buffer_timer -= delta
		if _chakra_jump_buffer_timer <= 0.0:
			_chakra_jump_buffered = false


## Folds keyboard/gamepad input in on top of the touch state, so the same build
## runs from a desktop editor and from a phone.
func resolve(_delta: float) -> void:
	var kb := Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	move_axis = kb if kb.length() > 0.01 else touch_move_axis

	jump_held = touch_jump_held or Input.is_action_pressed("jump")

	if Input.is_action_just_pressed("jump"):
		press_jump()
	if Input.is_action_just_pressed("chakra_dash"):
		press_dash()
	if Input.is_action_just_pressed("chakra_jump"):
		press_chakra_jump()


## True when the run toggle (or the keyboard run key) is forcing full speed.
## The reference has no sprint button -- speed comes from stick pressure -- but
## a phone has no analog pressure worth trusting, so the toggle stands in for it.
func is_running() -> bool:
	return run_toggle or Input.is_action_pressed("sprint")


## Effective stick magnitude, with the run toggle pinning it to full.
func move_magnitude() -> float:
	var m := clampf(move_axis.length(), 0.0, 1.0)
	if is_running() and m > 0.05:
		return 1.0
	return m


func toggle_run() -> void:
	run_toggle = not run_toggle

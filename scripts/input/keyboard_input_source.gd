class_name KeyboardInputSource
extends InputSource
## Reads one player's action set, e.g. prefix "p1" -> p1_left/right/up/down/sprint.
## Two local players are just two prefixes; no special-casing anywhere else.

@export var action_prefix: String = "p1"
@export var enabled: bool = true


func get_move_vector() -> Vector2:
	if not enabled:
		return Vector2.ZERO
	var v := Input.get_vector(
		"%s_left" % action_prefix,
		"%s_right" % action_prefix,
		"%s_up" % action_prefix,
		"%s_down" % action_prefix
	)
	return v


func is_sprinting() -> bool:
	return enabled and Input.is_action_pressed("%s_sprint" % action_prefix)


func describe() -> String:
	return "keyboard:%s" % action_prefix

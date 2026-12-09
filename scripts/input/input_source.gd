class_name InputSource
extends Node
## Abstract source of movement intent for a Fighter.
##
## Keeps the fighter agnostic about whether it is driven by a keyboard, a pad,
## AI, a replay or (later) a network peer. Phase 5 needs two local players;
## the AI variant exists so the Sprint Clash can be tested solo.

## Desired movement direction in screen space, length <= 1.
func get_move_vector() -> Vector2:
	return Vector2.ZERO


## Is the sprint input held this frame?
func is_sprinting() -> bool:
	return false


func describe() -> String:
	return "none"

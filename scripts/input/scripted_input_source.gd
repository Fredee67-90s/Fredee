class_name ScriptedInputSource
extends InputSource
## Input driven by code. Used by the automated clash tests so trigger
## conditions can be reproduced exactly instead of by hand.

@export var enabled: bool = true
var vector: Vector2 = Vector2.ZERO
var sprint: bool = false


func get_move_vector() -> Vector2:
	return vector if enabled else Vector2.ZERO


func is_sprinting() -> bool:
	return enabled and sprint


func describe() -> String:
	return "scripted"

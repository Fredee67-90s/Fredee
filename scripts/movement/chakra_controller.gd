class_name ChakraController
extends Node
## The ninja's chakra pool.
##
## Milestone 2 uses it for one thing only: sprinting drains it and standing
## still refills it. The dash and chakra-jump abilities that will spend from
## this pool arrive in Milestone 3 — the reserve functions below are already
## here so those abilities only have to call spend(), not reshape this node.

signal chakra_changed(current: float, maximum: float)
signal depleted

@export var max_chakra: float = 100.0
## Drain per second while sprinting.
@export var sprint_drain: float = 14.0
@export var regen_rate: float = 22.0
## Regen pauses for this long after the pool is spent, so sprinting cannot be
## feathered on and off for free.
@export var regen_delay: float = 0.7
## Sprinting is blocked until the pool climbs back above this, which stops the
## stutter you get from re-sprinting at 1% chakra.
@export var sprint_unlock_threshold: float = 12.0

var current: float
var _regen_timer: float = 0.0
var _sprint_locked: bool = false


func _ready() -> void:
	current = max_chakra
	chakra_changed.emit(current, max_chakra)


func tick(delta: float, sprinting: bool) -> void:
	var before := current

	if sprinting and current > 0.0:
		current = maxf(current - sprint_drain * delta, 0.0)
		_regen_timer = regen_delay
		if current <= 0.0:
			_sprint_locked = true
			depleted.emit()
	else:
		if _regen_timer > 0.0:
			_regen_timer -= delta
		else:
			current = minf(current + regen_rate * delta, max_chakra)

	if _sprint_locked and current >= sprint_unlock_threshold:
		_sprint_locked = false

	if not is_equal_approx(before, current):
		chakra_changed.emit(current, max_chakra)


## True when the ninja is allowed to sprint right now.
func can_sprint() -> bool:
	return not _sprint_locked and current > 0.0


## Reserved for Milestone 3 abilities (chakra dash, chakra jump).
func can_spend(amount: float) -> bool:
	return current >= amount


func spend(amount: float) -> bool:
	if not can_spend(amount):
		return false
	current -= amount
	_regen_timer = regen_delay
	chakra_changed.emit(current, max_chakra)
	return true


func ratio() -> float:
	return current / max_chakra if max_chakra > 0.0 else 0.0

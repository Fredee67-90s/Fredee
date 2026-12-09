class_name FighterState
extends Node
## Base class for every fighter state.

var fighter: Fighter
var state_machine: FighterStateMachine


func setup(owner_fighter: Fighter, machine: FighterStateMachine) -> void:
	fighter = owner_fighter
	state_machine = machine


func enter(_msg: Dictionary = {}) -> void:
	pass


func exit() -> void:
	pass


func physics_update(_delta: float) -> void:
	pass


## Shared gate: a scripted sequence outranks every movement state.
func _is_locked() -> bool:
	return fighter.clash_locked

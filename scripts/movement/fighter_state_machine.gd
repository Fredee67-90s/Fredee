class_name FighterStateMachine
extends Node
## Minimal, explicit state machine. Each state is a child node that owns its own
## entry/exit and per-frame behaviour, so adding states (dash, guard, attack)
## later means adding a node — not growing an if/else in the fighter.

signal transitioned(previous: String, current: String)

@export var initial_state: String = "idle"

var fighter: Fighter
var _states: Dictionary = {}
var _current: FighterState
var _current_name: String = ""


func setup(owner_fighter: Fighter) -> void:
	fighter = owner_fighter
	for child in get_children():
		if child is FighterState:
			var key: String = child.name.to_lower()
			_states[key] = child
			child.setup(fighter, self)
	if _states.has(initial_state):
		_enter(initial_state, {})
	elif not _states.is_empty():
		_enter(_states.keys()[0], {})


func physics_update(delta: float) -> void:
	if _current != null:
		_current.physics_update(delta)


func transition_to(state_name: String, msg: Dictionary = {}) -> void:
	var key := state_name.to_lower()
	if not _states.has(key):
		push_warning("[StateMachine] Unknown state '%s'" % state_name)
		return
	if key == _current_name:
		return
	_enter(key, msg)


func _enter(key: String, msg: Dictionary) -> void:
	var previous := _current_name
	if _current != null:
		_current.exit()
	_current = _states[key]
	_current_name = key
	_current.enter(msg)
	transitioned.emit(previous, key)
	if fighter != null:
		fighter.state_changed.emit(previous, key)


func current_state_name() -> String:
	return _current_name


func has_state(state_name: String) -> bool:
	return _states.has(state_name.to_lower())

class_name AIInputSource
extends InputSource
## Deliberately simple test driver so one person can verify the Sprint Clash.
##
## It is a TEST HARNESS, not game AI: it closes distance, sprints when far
## enough to build real speed, and backs off after a clash. Nothing here should
## survive into the real game.

enum Behaviour { IDLE, APPROACH, RETREAT, CHARGE }

@export var enabled: bool = false
@export var target_path: NodePath
@export var charge_distance: float = 190.0
@export var comfortable_distance: float = 70.0

var behaviour: Behaviour = Behaviour.CHARGE
var _target: Node2D
var _owner_body: Node2D
var _retreat_timer: float = 0.0


func _ready() -> void:
	_owner_body = get_parent() as Node2D
	if not target_path.is_empty():
		_target = get_node_or_null(target_path) as Node2D


func set_target(node: Node2D) -> void:
	_target = node


func _process(delta: float) -> void:
	if _retreat_timer > 0.0:
		_retreat_timer -= delta
		if _retreat_timer <= 0.0:
			behaviour = Behaviour.CHARGE


func back_off(seconds: float) -> void:
	behaviour = Behaviour.RETREAT
	_retreat_timer = seconds


func _to_target() -> Vector2:
	if _target == null or _owner_body == null:
		return Vector2.ZERO
	return _target.global_position - _owner_body.global_position


func get_move_vector() -> Vector2:
	if not enabled:
		return Vector2.ZERO
	var delta := _to_target()
	if delta == Vector2.ZERO:
		return Vector2.ZERO
	match behaviour:
		Behaviour.RETREAT:
			return -delta.normalized()
		Behaviour.APPROACH, Behaviour.CHARGE:
			if delta.length() <= comfortable_distance and behaviour == Behaviour.APPROACH:
				return Vector2.ZERO
			return delta.normalized()
		_:
			return Vector2.ZERO


func is_sprinting() -> bool:
	if not enabled or behaviour != Behaviour.CHARGE:
		return false
	# Only sprint with room to actually reach clash speed, so the detector is
	# exercised honestly rather than by a standing-start lunge.
	return _to_target().length() > comfortable_distance


func describe() -> String:
	return "ai"

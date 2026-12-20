class_name Bullet
extends Area2D
##
## A fast-moving projectile. Uses a swept raycast each frame so it cannot
## tunnel through thin geometry at 2600 px/s.
##

var velocity := Vector2.ZERO
var damage := 20.0
var shooter: Node = null
var max_range := 1400.0
var headshot_multiplier := 2.5
var tint := Color(1.0, 0.92, 0.65)

var _travelled := 0.0


func setup(from: Vector2, dir: Vector2, speed: float, dmg: float, by: Node,
		hit_mask: int, range_px: float) -> void:
	global_position = from
	velocity = dir.normalized() * speed
	damage = dmg
	shooter = by
	max_range = range_px
	collision_layer = 0
	collision_mask = hit_mask
	rotation = velocity.angle()


func _ready() -> void:
	z_index = 90
	monitoring = false   # hits are resolved by the sweep, not by overlap
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(8, 2)
	shape.shape = rect
	add_child(shape)


func _physics_process(delta: float) -> void:
	var step := velocity * delta
	var from := global_position
	var to := from + step

	var space := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(from, to)
	query.collision_mask = collision_mask
	query.collide_with_areas = true
	query.collide_with_bodies = true
	if shooter != null and shooter is CollisionObject2D:
		query.exclude = [ (shooter as CollisionObject2D).get_rid() ]
	var hit := space.intersect_ray(query)

	if hit.is_empty():
		global_position = to
		_travelled += step.length()
		FX.tracer(from, to, tint)
		if _travelled >= max_range:
			queue_free()
		return

	var point: Vector2 = hit.position
	var normal: Vector2 = hit.get("normal", Vector2.UP)
	var collider: Object = hit.collider
	FX.tracer(from, point, tint)
	_resolve(collider, point, normal)
	queue_free()


func _resolve(collider: Object, point: Vector2, normal: Vector2) -> void:
	if collider != null and collider.has_method("take_damage"):
		var final := damage
		var crit := false
		# Upper fifth of the hitbox counts as a headshot.
		if collider is Node2D:
			var target := collider as Node2D
			if target.has_method("head_height"):
				var head_y: float = target.global_position.y - target.head_height()
				if point.y <= head_y:
					final *= headshot_multiplier
					crit = true
		collider.call("take_damage", final, velocity.normalized(), shooter, crit)
		FX.blood(point, -velocity.normalized().rotated(randf_range(-0.4, 0.4)))
		FX.damage_number(point, final, crit)
		if crit:
			FX.shake(3.0)
	else:
		FX.impact(point, normal)

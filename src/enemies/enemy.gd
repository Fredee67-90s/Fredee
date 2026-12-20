class_name Enemy
extends CharacterBody2D
##
## Hostile operative. A small, readable state machine: patrol until the
## player is seen, close to a preferred range, strafe and shoot in bursts,
## break off to reposition when hurt, and go to the last known position
## when line of sight is lost rather than cheating omniscience.
##
## It drives the same AnimController as the player, so any sheet you supply
## for an enemy works the same way.
##

signal died(enemy: Enemy)

enum State { PATROL, ALERT, CHASE, COMBAT, REPOSITION, HURT, DEAD }

@export var max_health: float = 60.0
@export var patrol_range: float = 220.0
@export var sight_range: float = 760.0
@export var preferred_range: float = 380.0
@export var move_speed: float = 120.0
@export var chase_speed: float = 215.0
@export var accuracy: float = 0.72          ## 0..1, scales aim error
@export var reaction_time: float = 0.35
@export var burst_min: int = 2
@export var burst_max: int = 4
@export var manifest_path: String = "res://assets/characters/enemy/animations.json"
@export var tint: Color = Color("#4a2f36")

var state: State = State.PATROL
var health: float = 60.0
var facing: int = 1

var anim: AnimController
var sprite: AnimatedSprite2D
var weapon: WeaponData

var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 1800.0)
var _home := Vector2.ZERO
var _patrol_dir := 1
var _player: Node2D = null
var _last_known := Vector2.ZERO
var _see_timer := 0.0
var _think := 0.0
var _shot_timer := 0.0
var _burst_left := 0
var _burst_gap := 0.0
var _mag := 0
var _reload_left := 0.0
var _strafe_dir := 1
var _strafe_timer := 0.0
var _state_time := 0.0

var muzzle: Marker2D
var gun: Node2D


func _ready() -> void:
	add_to_group("enemy")
	collision_layer = Game.L_ENEMY
	collision_mask = Game.L_WORLD
	floor_snap_length = 8.0
	health = max_health
	_home = global_position
	weapon = Arsenal.machine_pistol()
	_mag = weapon.mag_size

	var shape := CollisionShape2D.new()
	var cap := CapsuleShape2D.new()
	cap.radius = 13.0
	cap.height = 80.0
	shape.shape = cap
	shape.position = Vector2(0, -40)
	add_child(shape)

	# A separate hurtbox on the enemy layer is what bullets actually sweep
	# against, so body collision and damage stay independent.
	var hurt := Area2D.new()
	hurt.collision_layer = Game.L_ENEMY
	hurt.collision_mask = 0
	hurt.monitoring = false
	var hshape := CollisionShape2D.new()
	var hcap := CapsuleShape2D.new()
	hcap.radius = 15.0
	hcap.height = 86.0
	hshape.shape = hcap
	hshape.position = Vector2(0, -43)
	hurt.add_child(hshape)
	add_child(hurt)
	hurt.set_script(preload("res://src/enemies/hurtbox.gd"))
	hurt.set("owner_body", self)

	gun = Node2D.new()
	gun.position = Vector2(0, -50)
	add_child(gun)
	muzzle = Marker2D.new()
	muzzle.position = Vector2(30, 0)
	gun.add_child(muzzle)

	_build_animation()
	_player = get_tree().get_first_node_in_group("player")


func _build_animation() -> void:
	sprite = AnimatedSprite2D.new()
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2.ONE * Game.pixel_scale
	add_child(sprite)

	anim = AnimController.new()
	anim.sprite = sprite
	anim.verbose = false
	add_child(anim)
	anim.load_manifest(manifest_path)

	if anim.library == null or anim.library.frames.get_animation_names().is_empty():
		var sf := PlaceholderArt.build(tint)
		var lib := AnimLibrary.new()
		lib.frames = sf
		lib.fallbacks = {"walk_fire": "fire", "run_fire": "fire", "death": "hurt"}
		for n in sf.get_animation_names():
			lib.meta[n] = {"fps": sf.get_animation_speed(n), "loop": sf.get_animation_loop(n),
				"events": {}, "offset": Vector2.ZERO, "flip_h": false}
		anim.use_library(lib)

	var h := 0.0
	if sprite.sprite_frames and sprite.sprite_frames.get_animation_names().size() > 0:
		var f: String = sprite.sprite_frames.get_animation_names()[0]
		if sprite.sprite_frames.get_frame_count(f) > 0:
			h = sprite.sprite_frames.get_frame_texture(f, 0).get_height()
	sprite.position = Vector2(0, -h * 0.5 * Game.pixel_scale)


func is_alive() -> bool:
	return state != State.DEAD


func head_height() -> float:
	return 68.0


# --------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
		velocity.y += _gravity * delta
		move_and_slide()
		return

	_state_time += delta
	_shot_timer = maxf(0.0, _shot_timer - delta)
	_burst_gap = maxf(0.0, _burst_gap - delta)
	_strafe_timer -= delta
	if _reload_left > 0.0:
		_reload_left -= delta
		if _reload_left <= 0.0:
			_mag = weapon.mag_size
			anim.cancel_lock()

	if not is_on_floor():
		velocity.y += _gravity * delta

	_sense(delta)
	_think_about(delta)

	move_and_slide()
	_animate()


func _sense(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
		return
	var to: Vector2 = _player.global_position - global_position
	var dist := to.length()
	var in_front := signf(to.x) == signf(float(facing)) or dist < 120.0

	if dist <= sight_range and in_front and _has_line_of_sight():
		_see_timer += delta
		_last_known = _player.global_position
		if _see_timer >= reaction_time and state in [State.PATROL, State.ALERT]:
			_set_state(State.CHASE)
	else:
		_see_timer = maxf(0.0, _see_timer - delta * 0.5)
		if state in [State.CHASE, State.COMBAT] and _see_timer <= 0.0:
			_set_state(State.ALERT)


func _has_line_of_sight() -> bool:
	if _player == null:
		return false
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(
		global_position + Vector2(0, -50),
		(_player as Node2D).global_position + Vector2(0, -50))
	q.collision_mask = Game.L_WORLD
	q.exclude = [get_rid()]
	return space.intersect_ray(q).is_empty()


func _think_about(delta: float) -> void:
	_think -= delta
	match state:
		State.PATROL:
			_do_patrol()
		State.ALERT:
			_do_alert()
		State.CHASE:
			_do_chase()
		State.COMBAT:
			_do_combat(delta)
		State.REPOSITION:
			_do_reposition()
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _state_time > 0.3:
				_set_state(State.CHASE if _player != null else State.ALERT)


func _do_patrol() -> void:
	if _think <= 0.0:
		_think = randf_range(1.4, 3.0)
		if randf() < 0.35:
			_patrol_dir *= -1
	if absf(global_position.x - _home.x) > patrol_range:
		_patrol_dir = signi(int(_home.x - global_position.x))
	velocity.x = move_toward(velocity.x, _patrol_dir * move_speed * 0.55, 900.0 * get_physics_process_delta_time() * 60.0)
	facing = _patrol_dir if _patrol_dir != 0 else facing


func _do_alert() -> void:
	var to := _last_known.x - global_position.x
	if absf(to) < 40.0:
		if _state_time > 2.5:
			_set_state(State.PATROL)
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * get_physics_process_delta_time() * 60.0)
	else:
		velocity.x = move_toward(velocity.x, signf(to) * move_speed, 900.0 * get_physics_process_delta_time() * 60.0)
		facing = 1 if to > 0.0 else -1


func _do_chase() -> void:
	if _player == null:
		_set_state(State.ALERT)
		return
	var to: Vector2 = _player.global_position - global_position
	facing = 1 if to.x > 0.0 else -1
	if absf(to.x) <= preferred_range:
		_set_state(State.COMBAT)
		return
	velocity.x = move_toward(velocity.x, signf(to.x) * chase_speed, 1600.0 * get_physics_process_delta_time())


func _do_combat(delta: float) -> void:
	if _player == null or not _has_line_of_sight():
		_set_state(State.CHASE)
		return
	var to: Vector2 = _player.global_position - global_position
	facing = 1 if to.x > 0.0 else -1

	# Hold the preferred band: back off when crowded, close when too far.
	var dist := absf(to.x)
	var drift := 0.0
	if dist < preferred_range * 0.6:
		drift = -signf(to.x)
	elif dist > preferred_range * 1.25:
		drift = signf(to.x)
	else:
		if _strafe_timer <= 0.0:
			_strafe_timer = randf_range(0.5, 1.3)
			_strafe_dir = -_strafe_dir
		drift = _strafe_dir * 0.55
	velocity.x = move_toward(velocity.x, drift * move_speed, 1200.0 * delta)

	_aim_and_shoot(to)


func _do_reposition() -> void:
	velocity.x = move_toward(velocity.x, -facing * chase_speed * 0.8, 1400.0 * get_physics_process_delta_time())
	if _state_time > 0.7:
		_set_state(State.COMBAT)


func _aim_and_shoot(to: Vector2) -> void:
	var target: Vector2 = (_player as Node2D).global_position + Vector2(0, -46)
	var aim := (target - muzzle.global_position).angle()
	gun.rotation = aim
	gun.scale.y = 1.0 if cos(aim) >= 0.0 else -1.0

	if _reload_left > 0.0:
		return
	if _mag <= 0:
		_reload_left = weapon.reload_time
		anim.play_oneshot("reload")
		return
	if _burst_left <= 0:
		if _burst_gap > 0.0:
			return
		_burst_left = randi_range(burst_min, burst_max)
	if _shot_timer > 0.0:
		return

	_mag -= 1
	_burst_left -= 1
	if _burst_left <= 0:
		_burst_gap = randf_range(0.5, 1.1)
	_shot_timer = weapon.shot_interval()

	var err := deg_to_rad(lerpf(11.0, 1.2, clampf(accuracy, 0.0, 1.0)))
	var a := aim + randf_range(-err, err)
	var b := Bullet.new()
	b.tint = Color(1.0, 0.55, 0.42)
	get_tree().current_scene.add_child(b)
	b.setup(muzzle.global_position, Vector2.from_angle(a), weapon.bullet_speed * 0.8,
		weapon.damage, self, Game.L_WORLD | Game.L_PLAYER, weapon.range_px)
	FX.muzzle_flash(muzzle.global_position, a, 0.75)
	anim.play("fire", true)


func _set_state(s: State) -> void:
	if state == s:
		return
	state = s
	_state_time = 0.0
	_think = 0.0


func take_damage(amount: float, dir: Vector2, from: Node = null, crit: bool = false) -> void:
	if state == State.DEAD:
		return
	health -= amount
	velocity.x += signf(dir.x) * (90.0 if crit else 45.0)
	if from is Node2D:
		_last_known = (from as Node2D).global_position
		_see_timer = reaction_time
	if health <= 0.0:
		_die(dir)
		return
	if randf() < 0.35 and state == State.COMBAT:
		_set_state(State.REPOSITION)
	else:
		_set_state(State.HURT)
		anim.play_oneshot("hurt")


func _die(dir: Vector2) -> void:
	_set_state(State.DEAD)
	collision_layer = 0
	collision_mask = Game.L_WORLD
	for c in get_children():
		if c is Area2D:
			(c as Area2D).collision_layer = 0
	velocity.x = signf(dir.x) * 130.0
	anim.play_oneshot("death")
	FX.blood(global_position + Vector2(0, -46), dir)
	FX.hit_stop(0.045)
	died.emit(self)
	Game.enemy_died.emit(self)
	var tw := create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(sprite, "modulate:a", 0.0, 0.8)
	tw.tween_callback(queue_free)


func _animate() -> void:
	if state == State.DEAD or anim.locked:
		return
	anim.set_facing(facing)
	var speed := absf(velocity.x)
	if not is_on_floor():
		anim.play("fall")
	elif speed > move_speed * 1.3:
		anim.play("run")
	elif speed > 15.0:
		anim.play("walk")
	else:
		anim.play("idle")

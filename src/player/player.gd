class_name Player
extends CharacterBody2D
##
## The playable operative.
##
## Gameplay never names a clip directly. It computes a *stance* each frame
## and hands an ordered list of candidate state names to the AnimController,
## most specific first. So the moment a "pistol_run_fire" sheet appears in
## the manifest it starts being used, with no code change here.
##

signal died()

const WALK_SPEED := 190.0
const RUN_SPEED := 330.0
const CROUCH_SPEED := 95.0
const ACCEL := 2200.0
const FRICTION := 2600.0
const AIR_ACCEL := 900.0
const JUMP_VELOCITY := -620.0
const DODGE_SPEED := 560.0
const DODGE_TIME := 0.38
const DODGE_COOLDOWN := 0.55
const COYOTE := 0.1

@export var max_health: float = 100.0
@export var manifest_path: String = "res://assets/characters/player/animations.json"

var health: float = 100.0
var facing: int = 1
var aim_angle: float = 0.0           ## world-space, 0 = +X
var dual_mode: bool = false
var invulnerable: bool = false

var anim: AnimController
var sprite: AnimatedSprite2D
var input: PlayerInput

var weapons: Array[WeaponData] = []
var weapon_index: int = 0
var mag: Array[int] = []
var reserve: Array[int] = []

var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 1800.0)
var _shot_timer: float = 0.0
var _shot_timer_b: float = 0.0
var _reloading: bool = false
var _reload_left: float = 0.0
var _dodging: bool = false
var _dodge_left: float = 0.0
var _dodge_cd: float = 0.0
var _coyote: float = 0.0
var _recoil: float = 0.0
var _crouching: bool = false
var _dead: bool = false
var _firing_vis: float = 0.0         ## keeps the fire pose up briefly
var _fire_was_down: bool = false     ## so semi-auto needs a fresh pull
var _aim_b: float = 0.0              ## independent angle for the off-hand
var _target_b: Node2D = null

var gun_a: Node2D
var gun_b: Node2D
var muzzle_a: Marker2D
var muzzle_b: Marker2D
var body_shape: CollisionShape2D
var _stand_shape: CapsuleShape2D
var _crouch_shape: CapsuleShape2D


func _ready() -> void:
	add_to_group("player")
	collision_layer = Game.L_PLAYER
	collision_mask = Game.L_WORLD
	floor_snap_length = 8.0
	health = max_health

	_build_body()
	_build_animation()
	_build_guns()

	weapons = [Arsenal.pistol(), Arsenal.machine_pistol(), Arsenal.shotgun()]
	for w in weapons:
		mag.append(w.mag_size)
		reserve.append(w.reserve)
	_announce_weapon()
	Game.health_changed.emit(health, max_health)


func _build_body() -> void:
	_stand_shape = CapsuleShape2D.new()
	_stand_shape.radius = 13.0
	_stand_shape.height = 84.0
	_crouch_shape = CapsuleShape2D.new()
	_crouch_shape.radius = 13.0
	_crouch_shape.height = 52.0
	body_shape = CollisionShape2D.new()
	body_shape.shape = _stand_shape
	body_shape.position = Vector2(0, -42)
	add_child(body_shape)


func _build_animation() -> void:
	sprite = AnimatedSprite2D.new()
	sprite.name = "Body"
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2.ONE * Game.pixel_scale
	add_child(sprite)

	anim = AnimController.new()
	anim.name = "Anim"
	anim.sprite = sprite
	anim.autostart_state = "idle"
	add_child(anim)
	anim.frame_event.connect(_on_frame_event)
	anim.substitution_used.connect(_on_substitution)
	anim.load_manifest(manifest_path)

	# No manifest yet? Run on temporary geometry so the prototype still plays.
	if anim.library == null or anim.library.frames.get_animation_names().is_empty():
		var sf := PlaceholderArt.build()
		sprite.sprite_frames = sf
		var lib := AnimLibrary.new()
		lib.frames = sf
		lib.fallbacks = _default_fallbacks()
		for n in sf.get_animation_names():
			lib.meta[n] = {"fps": sf.get_animation_speed(n), "loop": sf.get_animation_loop(n),
				"events": {}, "offset": Vector2.ZERO, "flip_h": false}
		lib.report_lines.append("no manifest - using temporary placeholder geometry")
		anim.use_library(lib)
		Game.notice.emit("Placeholder art active - drop your sheets in assets/characters/player/")

	_align_sprite_feet()


## Sits the sprite so its feet land on the collision shape's base, whatever
## size the supplied frames happen to be.
func _align_sprite_feet() -> void:
	var h := 0.0
	if sprite.sprite_frames and sprite.sprite_frames.get_animation_names().size() > 0:
		var first: String = sprite.sprite_frames.get_animation_names()[0]
		if sprite.sprite_frames.get_frame_count(first) > 0:
			h = sprite.sprite_frames.get_frame_texture(first, 0).get_height()
	sprite.position = Vector2(0, -h * 0.5 * Game.pixel_scale)


func _default_fallbacks() -> Dictionary:
	return {
		"walk_aim": "walk", "run_aim": "run",
		"walk_fire": "fire", "run_fire": "fire", "crouch_fire": "fire",
		"crouch_walk": "crouch", "crouch_aim": "crouch",
		"dual_fire": "fire", "dual_idle": "idle",
		"jump": "fall", "fall": "jump",
		"hurt": "idle", "death": "hurt",
		"dodge": "run", "reload": "idle",
	}


func _build_guns() -> void:
	gun_a = Node2D.new()
	gun_a.name = "GunA"
	gun_a.position = Vector2(0, -52)
	add_child(gun_a)
	muzzle_a = Marker2D.new()
	muzzle_a.position = Vector2(34, 0)
	gun_a.add_child(muzzle_a)

	gun_b = Node2D.new()
	gun_b.name = "GunB"
	gun_b.position = Vector2(0, -44)
	add_child(gun_b)
	muzzle_b = Marker2D.new()
	muzzle_b.position = Vector2(30, 0)
	gun_b.add_child(muzzle_b)
	gun_b.visible = false


func bind_input(i: PlayerInput) -> void:
	input = i


func weapon() -> WeaponData:
	return weapons[weapon_index]


func head_height() -> float:
	return 70.0 if not _crouching else 44.0


# --------------------------------------------------------------------------
# main loop
# --------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _dead:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
		velocity.y += _gravity * delta
		move_and_slide()
		return

	_tick_timers(delta)
	if input != null:
		_handle_actions()
	_handle_aim(delta)
	_handle_movement(delta)
	_handle_shooting(delta)
	move_and_slide()
	_update_animation()


func _tick_timers(delta: float) -> void:
	_shot_timer = maxf(0.0, _shot_timer - delta)
	_shot_timer_b = maxf(0.0, _shot_timer_b - delta)
	_dodge_cd = maxf(0.0, _dodge_cd - delta)
	_firing_vis = maxf(0.0, _firing_vis - delta)
	_recoil = move_toward(_recoil, 0.0, 90.0 * delta)
	if is_on_floor():
		_coyote = COYOTE
	else:
		_coyote = maxf(0.0, _coyote - delta)

	if _dodging:
		_dodge_left -= delta
		if _dodge_left <= 0.0:
			_end_dodge()

	if _reloading:
		_reload_left -= delta
		if _reload_left <= 0.0:
			_finish_reload()


func _handle_actions() -> void:
	if input.dodge_pressed:
		_start_dodge()
	if input.reload_pressed:
		start_reload()
	if input.swap_pressed:
		swap_weapon()
	if input.dual_pressed:
		toggle_dual()
	if input.jump_pressed and _coyote > 0.0 and not _dodging and not _crouching:
		velocity.y = JUMP_VELOCITY
		_coyote = 0.0
		FX.dust(global_position, Vector2.UP)


func _handle_aim(delta: float) -> void:
	var want := aim_angle
	if input != null and input.aim_strength > 0.05:
		want = input.aim.angle()
		# The aim stick also turns the body.
		if absf(input.aim.x) > 0.25:
			facing = 1 if input.aim.x > 0.0 else -1
	elif absf(velocity.x) > 10.0:
		want = 0.0 if facing > 0 else PI
	else:
		want = 0.0 if facing > 0 else PI

	aim_angle = lerp_angle(aim_angle, want, clampf(delta * 18.0, 0.0, 1.0))
	var kick := deg_to_rad(_recoil) * (-1.0 if facing > 0 else 1.0)

	gun_a.rotation = aim_angle + kick
	gun_a.scale.y = 1.0 if cos(aim_angle) >= 0.0 else -1.0

	# Off-hand: independent target, so the two pistols genuinely aim apart.
	if dual_mode:
		_target_b = _nearest_enemy(aim_angle)
		var want_b := aim_angle
		if _target_b != null:
			want_b = (_target_b.global_position - muzzle_b.global_position).angle()
		_aim_b = lerp_angle(_aim_b, want_b, clampf(delta * 12.0, 0.0, 1.0))
		gun_b.rotation = _aim_b + kick * 0.6
		gun_b.scale.y = 1.0 if cos(_aim_b) >= 0.0 else -1.0

	anim.set_facing(facing)


func _handle_movement(delta: float) -> void:
	if not is_on_floor():
		velocity.y += _gravity * delta

	if _dodging:
		return

	var want_crouch: bool = input != null and input.crouch and is_on_floor()
	_set_crouch(want_crouch)

	var dir := input.move if input != null else 0.0
	if absf(dir) > 0.15 and not (input != null and input.aim_strength > 0.25):
		facing = 1 if dir > 0.0 else -1

	var speed := WALK_SPEED
	if _crouching:
		speed = CROUCH_SPEED
	elif input != null and input.sprint and absf(dir) > 0.3 and not input.fire:
		speed = RUN_SPEED
	elif input != null and input.sprint and absf(dir) > 0.3:
		speed = RUN_SPEED * 0.82     # running and shooting, with a penalty

	var accel := ACCEL if is_on_floor() else AIR_ACCEL
	if absf(dir) > 0.15:
		velocity.x = move_toward(velocity.x, dir * speed, accel * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)


func _set_crouch(on: bool) -> void:
	if on == _crouching:
		return
	if not on and _blocked_above():
		return
	_crouching = on
	body_shape.shape = _crouch_shape if on else _stand_shape
	body_shape.position = Vector2(0, -26 if on else -42)
	gun_a.position = Vector2(0, -32 if on else -52)
	gun_b.position = Vector2(0, -26 if on else -44)


func _blocked_above() -> bool:
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(
		global_position + Vector2(0, -50), global_position + Vector2(0, -86))
	q.collision_mask = Game.L_WORLD
	q.exclude = [get_rid()]
	return not space.intersect_ray(q).is_empty()


# --------------------------------------------------------------------------
# combat
# --------------------------------------------------------------------------

func _handle_shooting(_delta: float) -> void:
	if input == null:
		return
	var just_pulled := input.fire and not _fire_was_down
	_fire_was_down = input.fire
	if not input.fire or _dodging or _dead or _reloading:
		return
	var w := weapon()
	# Semi-automatic weapons fire once per trigger pull, not per frame.
	if not w.automatic and not just_pulled:
		return
	if mag[weapon_index] <= 0:
		if reserve[weapon_index] > 0:
			start_reload()
		else:
			Game.notice.emit("dry")
		return
	if _shot_timer > 0.0:
		return

	_fire_one(muzzle_a, gun_a.rotation, w)
	_shot_timer = w.shot_interval()

	if dual_mode and w.dual_capable and _shot_timer_b <= 0.0 and mag[weapon_index] > 0:
		_fire_one(muzzle_b, gun_b.rotation, w)
		# Stagger the off-hand so the pair sounds and reads as two guns.
		_shot_timer_b = w.shot_interval() * 1.15


func _fire_one(muzzle: Marker2D, angle: float, w: WeaponData) -> void:
	mag[weapon_index] -= 1
	var spread := w.spread_deg
	if _crouching:
		spread = w.spread_crouch
	elif absf(velocity.x) > WALK_SPEED * 0.6:
		spread = w.spread_moving

	for i in w.pellets:
		var a := angle + deg_to_rad(randf_range(-spread, spread))
		var b := Bullet.new()
		b.headshot_multiplier = w.headshot_multiplier
		get_tree().current_scene.add_child(b)
		b.setup(muzzle.global_position, Vector2.from_angle(a), w.bullet_speed,
			w.damage, self, Game.L_WORLD | Game.L_ENEMY, w.range_px)

	FX.muzzle_flash(muzzle.global_position, angle, 1.0 if w.pellets == 1 else 1.6)
	FX.shell(muzzle.global_position - Vector2.from_angle(angle) * 18.0, facing)
	FX.shake(w.shake * 1.4)
	_recoil = minf(_recoil + w.recoil, 14.0)
	_firing_vis = 0.16
	anim.play(_fire_state(), true)
	Game.ammo_changed.emit(mag[weapon_index], weapon().mag_size, reserve[weapon_index])


func _fire_state() -> String:
	var w := weapon()
	if dual_mode and w.dual_capable:
		return "%s_dual_fire" % w.animation_prefix
	if _crouching:
		return "%s_crouch_fire" % w.animation_prefix
	if absf(velocity.x) > WALK_SPEED * 0.6:
		return "%s_run_fire" % w.animation_prefix
	return "%s_fire" % w.animation_prefix


func start_reload() -> void:
	if _reloading or _dodging or _dead:
		return
	var w := weapon()
	if mag[weapon_index] >= w.mag_size or reserve[weapon_index] <= 0:
		return
	_reloading = true
	var state := "%s_reload" % w.animation_prefix
	# Match the timer to the artwork when a real reload clip exists.
	var art := anim.clip_duration(state)
	_reload_left = art if art > 0.05 and anim.has_state(state) else w.reload_time
	anim.play_oneshot(state)
	Game.notice.emit("reloading")


func _finish_reload() -> void:
	_reloading = false
	var w := weapon()
	var need := w.mag_size - mag[weapon_index]
	var take := mini(need, reserve[weapon_index])
	mag[weapon_index] += take
	reserve[weapon_index] -= take
	anim.cancel_lock()
	Game.ammo_changed.emit(mag[weapon_index], w.mag_size, reserve[weapon_index])


func swap_weapon() -> void:
	if _dodging or _dead:
		return
	_reloading = false
	weapon_index = (weapon_index + 1) % weapons.size()
	if not weapon().dual_capable:
		dual_mode = false
		gun_b.visible = false
	_shot_timer = 0.22
	anim.cancel_lock()
	_announce_weapon()


func toggle_dual() -> void:
	if not weapon().dual_capable:
		Game.notice.emit("%s cannot be dual wielded" % weapon().display_name)
		return
	dual_mode = not dual_mode
	gun_b.visible = dual_mode
	Game.notice.emit("dual wield %s" % ("on" if dual_mode else "off"))


func _announce_weapon() -> void:
	Game.weapon_changed.emit(weapon().display_name, weapon_index)
	Game.ammo_changed.emit(mag[weapon_index], weapon().mag_size, reserve[weapon_index])


func _start_dodge() -> void:
	if _dodging or _dodge_cd > 0.0 or _dead or not is_on_floor():
		return
	_dodging = true
	_reloading = false
	var art := anim.clip_duration("dodge")
	_dodge_left = art if art > 0.05 and anim.has_state("dodge") else DODGE_TIME
	_dodge_cd = _dodge_left + DODGE_COOLDOWN
	invulnerable = true
	var dir := facing
	if input != null and absf(input.move) > 0.2:
		dir = 1 if input.move > 0.0 else -1
	velocity.x = dir * DODGE_SPEED
	facing = dir
	anim.play_oneshot("dodge")
	FX.dust(global_position, Vector2.UP)


func _end_dodge() -> void:
	_dodging = false
	invulnerable = false
	anim.cancel_lock()
	velocity.x *= 0.35


func take_damage(amount: float, dir: Vector2, _from: Node = null, _crit: bool = false) -> void:
	if _dead or invulnerable:
		return
	health = maxf(0.0, health - amount)
	Game.health_changed.emit(health, max_health)
	FX.shake(4.0)
	velocity.x += signf(dir.x) * 60.0
	if health <= 0.0:
		_die()
	else:
		anim.play_oneshot("hurt")


func _die() -> void:
	_dead = true
	invulnerable = true
	anim.play_oneshot("death")
	died.emit()
	Game.player_died.emit()


func _nearest_enemy(exclude_angle: float = 0.0) -> Node2D:
	var best: Node2D = null
	var best_score := INF
	for e in get_tree().get_nodes_in_group("enemy"):
		if not (e is Node2D) or not e.has_method("is_alive") or not e.call("is_alive"):
			continue
		var n := e as Node2D
		var to := n.global_position - global_position
		if to.length() > 900.0:
			continue
		# Prefer a target the main hand is NOT already covering.
		var delta := absf(angle_difference(to.angle(), exclude_angle))
		var score := to.length() * (1.0 if delta > 0.35 else 3.0)
		if score < best_score:
			best_score = score
			best = n
	return best


# --------------------------------------------------------------------------
# animation selection
# --------------------------------------------------------------------------

func _update_animation() -> void:
	if _dead or _dodging or _reloading or anim.locked:
		return

	var prefix := weapon().animation_prefix
	var aiming: bool = input != null and input.aim_strength > 0.25
	var shooting := _firing_vis > 0.0
	var speed := absf(velocity.x)
	var running := speed > WALK_SPEED * 0.75
	var moving := speed > 18.0

	var c: Array = []

	if not is_on_floor():
		var air := "jump" if velocity.y < 0.0 else "fall"
		c = [prefix + "_" + air, air]
	elif _crouching:
		if shooting:
			c = [prefix + "_crouch_fire", "crouch_fire", prefix + "_crouch", "crouch"]
		elif moving:
			c = [prefix + "_crouch_walk", "crouch_walk", "crouch"]
		else:
			c = [prefix + "_crouch", "crouch"]
	elif running:
		if shooting:
			c = [prefix + "_run_fire", "run_fire", prefix + "_run", "run"]
		elif aiming:
			c = [prefix + "_run_aim", "run_aim", "run"]
		else:
			c = [prefix + "_run", "run"]
	elif moving:
		if shooting:
			c = [prefix + "_walk_fire", "walk_fire", prefix + "_walk", "walk"]
		elif aiming:
			c = [prefix + "_walk_aim", "walk_aim", "walk"]
		else:
			c = [prefix + "_walk", "walk"]
	else:
		if shooting:
			c = [prefix + "_fire", "fire", "idle"]
		elif dual_mode:
			c = [prefix + "_dual_idle", "dual_idle", prefix + "_idle", "idle"]
		elif aiming:
			c = [prefix + "_aim", "aim", "idle"]
		else:
			c = [prefix + "_idle", "idle"]

	anim.play(_first_available(c))


## Most specific state that actually has artwork; otherwise the broadest
## candidate, which the library's fallback chain will resolve.
func _first_available(candidates: Array) -> String:
	for s in candidates:
		if anim.has_state(String(s)):
			return String(s)
	return String(candidates[candidates.size() - 1])


func _on_frame_event(event_name: String, _frame: int) -> void:
	match event_name:
		"footstep":
			FX.dust(global_position, Vector2.UP)
		"shell":
			FX.shell(muzzle_a.global_position, facing)
		"muzzle":
			FX.muzzle_flash(muzzle_a.global_position, gun_a.rotation)
		"reload_done":
			if _reloading:
				_reload_left = minf(_reload_left, 0.05)


func _on_substitution(requested: String, used: String) -> void:
	Game.notice.emit("missing \"%s\" - using \"%s\"" % [requested, used])

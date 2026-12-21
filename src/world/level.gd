class_name Level
extends Node2D
##
## Builds a playable side-scrolling arena: ground, platforms, cover blocks,
## parallax depth planes, lighting and enemy spawns.
##
## It is deliberately generated in code so the prototype runs with no scene
## authoring. Replace it with a TileMap-based level whenever you like; the
## player and enemies make no assumptions about how the world is built.
##

const WORLD_WIDTH := 5200.0
const GROUND_Y := 0.0

var player: Player
var camera: Camera2D
var hud: HUD
var input: PlayerInput
var fx_layer: Node2D

var _enemies_alive := 0
var _wave := 0


func _ready() -> void:
	_build_background()
	_build_geometry()
	_build_fx_layer()
	_build_player()
	_build_camera()
	_build_hud()
	_maybe_build_demo_pilot()
	_spawn_wave()
	Game.enemy_died.connect(_on_enemy_died)


func _build_background() -> void:
	var bg := ParallaxLayers.new()
	add_child(bg)
	bg.build(WORLD_WIDTH)

	var ambient := CanvasModulate.new()
	ambient.color = Color(0.82, 0.84, 0.95)
	add_child(ambient)


func _build_fx_layer() -> void:
	fx_layer = Node2D.new()
	fx_layer.name = "FXLayer"
	fx_layer.z_index = 50
	add_child(fx_layer)


func _build_geometry() -> void:
	var world := StaticBody2D.new()
	world.name = "Geometry"
	world.collision_layer = Game.L_WORLD
	world.collision_mask = 0
	add_child(world)

	# ground slab
	_add_box(world, Rect2(-WORLD_WIDTH * 0.5, GROUND_Y, WORLD_WIDTH, 400.0), Color("#39415a"))

	# raised walkways and cover, hand-placed for readable sightlines
	var blocks := [
		Rect2(420, -150, 300, 30),
		Rect2(900, -280, 260, 30),
		Rect2(1340, -150, 320, 30),
		Rect2(1900, -240, 420, 30),
		Rect2(2600, -140, 260, 30),
		Rect2(3050, -300, 380, 30),
		Rect2(3700, -170, 300, 30),
		Rect2(-600, -180, 280, 30),
		Rect2(-1200, -300, 340, 30),
	]
	for b in blocks:
		_add_box(world, b, Color("#4a5472"))

	var cover := [
		Rect2(260, -90, 70, 90),
		Rect2(1180, -110, 90, 110),
		Rect2(1760, -80, 60, 80),
		Rect2(2380, -120, 100, 120),
		Rect2(2980, -90, 70, 90),
		Rect2(3560, -110, 90, 110),
		Rect2(-340, -100, 80, 100),
		Rect2(-980, -90, 70, 90),
	]
	for c in cover:
		_add_box(world, c, Color("#3f4863"))

	# side walls
	_add_box(world, Rect2(-WORLD_WIDTH * 0.5 - 60, -900, 60, 1300), Color("#2a3148"))
	_add_box(world, Rect2(WORLD_WIDTH * 0.5, -900, 60, 1300), Color("#2a3148"))


func _add_box(body: StaticBody2D, rect: Rect2, color: Color) -> void:
	var shape := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = rect.size
	shape.shape = rs
	shape.position = rect.position + rect.size * 0.5
	body.add_child(shape)

	var vis := _Box.new()
	vis.rect = rect
	vis.color = color
	vis.z_index = -5
	add_child(vis)


func _build_player() -> void:
	input = PlayerInput.new()
	input.name = "Input"
	add_child(input)

	player = Player.new()
	player.name = "Player"
	player.position = Vector2(0, GROUND_Y - 20)
	add_child(player)
	player.bind_input(input)
	player.died.connect(_on_player_died)


func _build_camera() -> void:
	camera = Camera2D.new()
	camera.name = "Camera"
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	camera.zoom = Vector2.ONE * 1.0
	camera.limit_left = int(-WORLD_WIDTH * 0.5)
	camera.limit_right = int(WORLD_WIDTH * 0.5)
	camera.limit_bottom = 420
	add_child(camera)
	camera.make_current()
	FX.bind(camera, fx_layer)


func _build_hud() -> void:
	hud = HUD.new()
	hud.name = "HUD"
	hud.setup(player, input)
	add_child(hud)


## Attract mode: launch with `godot -- --demo` to let the game play itself.
func _maybe_build_demo_pilot() -> void:
	if not OS.get_cmdline_user_args().has("--demo"):
		return
	var pilot := DemoPilot.new()
	pilot.name = "DemoPilot"
	pilot.setup(player, input)
	add_child(pilot)
	Game.notice.emit("demo mode")


func _process(delta: float) -> void:
	if camera == null or player == null or not is_instance_valid(player):
		return
	# Lead the camera toward where the player is heading and where they aim,
	# so the screen opens up in the direction of the action.
	var lead := Vector2(player.velocity.x * 0.22, -150.0)
	if input != null and input.aim_strength > 0.2:
		lead += input.aim * 90.0
	var target := player.global_position + lead
	camera.global_position = camera.global_position.lerp(target, clampf(delta * 5.0, 0.0, 1.0))


# --------------------------------------------------------------------------

func _spawn_wave() -> void:
	_wave += 1
	var count := 2 + _wave
	var spots := [700.0, 1500.0, 2200.0, 3000.0, 3600.0, -700.0, -1400.0]
	spots.shuffle()
	for i in mini(count, spots.size()):
		var e := Enemy.new()
		e.position = Vector2(spots[i], GROUND_Y - 20)
		e.accuracy = clampf(0.55 + _wave * 0.05, 0.0, 0.9)
		e.max_health = 55.0 + _wave * 8.0
		add_child(e)
		_enemies_alive += 1
	Game.notice.emit("wave %d - %d hostiles" % [_wave, _enemies_alive])


func _on_enemy_died(_e: Node2D) -> void:
	_enemies_alive -= 1
	if _enemies_alive <= 1 and _enemies_alive > 0:
		Game.slow_motion(0.35, 0.5)
	if _enemies_alive <= 0:
		Game.notice.emit("area clear")
		await get_tree().create_timer(2.5).timeout
		if is_inside_tree():
			_spawn_wave()


func _on_player_died() -> void:
	Game.slow_motion(0.25, 1.4)
	Game.notice.emit("down")
	await get_tree().create_timer(2.6).timeout
	if is_inside_tree():
		get_tree().reload_current_scene()


class _Box extends Node2D:
	var rect := Rect2()
	var color := Color.WHITE
	func _draw() -> void:
		draw_rect(rect, color)
		draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, 4.0), color.lightened(0.22))
		draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, rect.size.y), color.darkened(0.45), false, 2.0)

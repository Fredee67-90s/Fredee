extends SceneTree

## Records a scripted playthrough of the training ground to a sequence of
## frames, for watching the movement when there is no display to play on.
##
##   xvfb-run -a godot --path . --rendering-method gl_compatibility \
##       --rendering-driver opengl3 --script res://tools/capture_video.gd
##
## Frames land in user://video as JPEGs, two physics steps apart, so the
## sequence plays back at 30fps at real time. Encode with:
##   ffmpeg -framerate 30 -i frame_%05d.jpg -c:v libx264 -pix_fmt yuv420p out.mp4
##
## The ground is 60 x 60 centred on the origin and the boxes stand at
## x = -8.4, 0, +8.4 on z = -9. Every beat starts from a placed position
## rather than from wherever the last one finished: a turn early in the run
## otherwise aims the rest of the routine off the edge of the world, and the
## recording ends up being mostly of the void.

const OUT := "user://video"
const EVERY := 2  ## capture one frame per this many physics steps

const BOX_X := [-8.4, 0.0, 8.4]  ## the 1m, 2m and 4m boxes
const BOX_Z := -9.0

var _world: Node
var _player: PlayerController
var _camera: Node3D
var _n := 0
var _tick := 0
## Under --headless there is nothing to read frames from, so the routine runs
## as a dry run: same movement, no files. Use it to check the route before
## paying for a full software-rendered capture.
var _dry := false


func _initialize() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var packed := load("res://scenes/training_ground.tscn") as PackedScene
	_world = packed.instantiate()
	root.add_child(_world)
	_player = _world.get_node("Player")
	_camera = _world.get_node("CameraRig")
	await process_frame
	# One physics step per rendered frame, and no catch-up. Software
	# rendering takes seconds a frame, and by default Godot answers a slow
	# frame by running up to eight physics steps to keep up with the wall
	# clock. That silently stretches every beat by a factor it does not
	# report: the run-ups overshoot, the jumps sail past the boxes, and the
	# recording stops matching the dry run that was used to check the route.
	# Here wall-clock time means nothing and only the step count does.
	Engine.max_physics_steps_per_frame = 1
	Engine.time_scale = 1.0

	_dry = DisplayServer.get_name() == "headless"
	if _dry:
		print("headless: dry run, no frames written")
	else:
		DisplayServer.window_set_size(Vector2i(1280, 720))
		root.content_scale_size = Vector2i(1280, 720)

	var F := Vector2(0.0, -1.0)

	# Ground speeds, for working out how far a beat travels:
	# walk 2.5 m/s, run 9.0, naruto 14.0, at 60 steps a second.

	print("-- idle")
	await _place(Vector3(14.0, 0.05, 22.0))
	await _go(45, Vector2.ZERO, false)

	print("-- walk (half-magnitude stick), then run, same breath")
	await _go(100, Vector2(0.0, -0.35), false)   # 4.2m
	await _go(110, F, false)                     # 16.5m, ends near z = 1

	print("-- stop dead, no slide")
	await _go(45, Vector2.ZERO, false)

	print("-- run, turning: the model yaws and the direction follows at once")
	await _place(Vector3(0.0, 0.05, 22.0))
	await _go(60, F, false)                      # 9m
	await _arc(100, 0.0, PI * 0.9, false)        # 15m of arc, radius about 5

	print("-- naruto run, straight")
	await _place(Vector3(14.0, 0.05, 26.0))
	await _go(170, F, true)                      # 39.7m, ends near z = -14

	print("-- naruto run, fighting the turn: heavier, and it costs speed")
	await _place(Vector3(0.0, 0.05, 26.0))
	await _go(40, F, true)                       # 9.3m
	await _arc(110, 0.0, -PI * 0.6, true)        # 25.7m of arc, radius about 13

	print("-- release: drops back to run, then to idle")
	await _go(50, Vector2(0.0, 1.0), false)
	await _go(45, Vector2.ZERO, false)

	print("-- short hop: button released early")
	await _place(Vector3(14.0, 0.05, 10.0))
	_player.touch_jump_pressed()
	await _go(5, Vector2.ZERO, false)
	_player.touch_jump_released()
	await _go(55, Vector2.ZERO, false)

	print("-- full jump: held to the top. Same button, twice the air time.")
	_player.touch_jump_pressed()
	await _go(30, Vector2.ZERO, false)
	_player.touch_jump_released()
	await _go(60, Vector2.ZERO, false)

	print("-- double jump: front flip at the apex of the first")
	_player.touch_jump_pressed()
	await _go(26, Vector2.ZERO, false)
	_player.touch_jump_released()
	await _go(3, Vector2.ZERO, false)
	_player.touch_jump_pressed()
	await _go(8, Vector2.ZERO, false)
	_player.touch_jump_released()
	await _go(75, Vector2.ZERO, false)

	print("-- running jump, holding forward through the arc")
	await _place(Vector3(14.0, 0.05, 20.0))
	await _go(90, F, false)                      # 13.5m
	_player.touch_jump_pressed()
	await _go(30, F, false)
	_player.touch_jump_released()
	await _go(55, F, false)
	await _go(45, Vector2.ZERO, false)

	print("-- running jump onto the 1m box")
	await _box_hop(0, 8.85)

	print("-- running jump onto the 2m box")
	await _box_hop(1, 7.80)

	print("-- double jump onto the 4m box, which it clears by 23cm")
	await _box_hop(2, 8.70, true)

	print("frames written to ", ProjectSettings.globalize_path(OUT), " : ", _n)
	quit()


## Run at a box and land on top of it.
##
## `flight` is how far the character carries, horizontally, between leaving
## the ground and falling back to the height of that box: measured, not
## guessed, because a full jump at run speed covers nine and a half metres
## and the boxes are 2.4 deep, so being a metre out means sailing over or
## bouncing off the side. Both ends are driven by the world rather than by a
## step count — take off on reaching a mark, hold forward until grounded —
## so the beat survives any retune of the speeds.
func _box_hop(index: int, flight: float, double: bool = false) -> void:
	const LAND_Z := -8.7       ## just past the near edge, leaving room to slide
	const HOLD := 30           ## steps holding jump: past the rise, full height
	var F := Vector2(0.0, -1.0)
	var takeoff_z := LAND_Z + flight

	await _place(Vector3(BOX_X[index], 0.05, takeoff_z + 6.0))
	while _player.global_position.z > takeoff_z:
		await _go(1, F, false)

	_player.touch_jump_pressed()
	await _go(HOLD, F, false)
	_player.touch_jump_released()

	if double:
		# Pressed at the top of the first jump, which is where a player
		# reaching for height would press it.
		await _go(4, F, false)
		_player.touch_jump_pressed()
		await _go(10, F, false)
		_player.touch_jump_released()

	var airborne := 0
	while not _player.is_on_floor() and airborne < 150:
		await _go(1, F, false)
		airborne += 1

	await _go(40, Vector2.ZERO, false)
	_report("box %d (%.0fm)" % [index, [1.0, 2.0, 4.0][index]])


## Put the character somewhere known and let the camera catch up, without
## recording: teleports are not part of the playthrough.
##
## The camera yaw has to go back to zero as well. Movement is camera-relative
## and the rig auto-aligns behind the character, so after a beat that turns
## around, "forward" means the way the character now faces. Leave the yaw
## where the last beat left it and every later beat aims somewhere different
## from the one the route was planned for.
func _place(pos: Vector3) -> void:
	_player.global_position = pos
	_player.velocity = Vector3.ZERO
	_player.set("_facing_yaw", 0.0)
	_camera.set("_yaw", 0.0)
	for i in 40:
		_player.touch_move = Vector2.ZERO
		_player.touch_naruto_held = false
		await physics_frame


## Hold a direction for `count` physics steps, capturing as we go.
func _go(count: int, move: Vector2, naruto: bool) -> void:
	for i in count:
		_player.touch_move = move
		_player.touch_naruto_held = naruto
		await physics_frame
		_guard()
		await _maybe_capture()


## Sweep the stick from one heading to another, so the turn is a real turn
## and not a single-frame reversal.
func _arc(count: int, from_a: float, to_a: float, naruto: bool) -> void:
	for i in count:
		var t := float(i) / float(max(count - 1, 1))
		_player.touch_move = Vector2(0.0, -1.0).rotated(lerpf(from_a, to_a, t))
		_player.touch_naruto_held = naruto
		await physics_frame
		_guard()
		await _maybe_capture()


## Where the character finished a beat, so a landing that misses is visible
## in a dry run instead of in half an hour of rendered frames.
func _report(label: String) -> void:
	var p := _player.global_position
	print("  %s: ended at (%.1f, %.2f, %.1f), %s"
		% [label, p.x, p.y, p.z,
		   "on top" if p.y > 0.5 else "on the ground"])


## If a beat still manages to leave the plane, say so and put the character
## back, rather than recording a long fall through nothing.
func _guard() -> void:
	var p := _player.global_position
	if p.y > -3.0 and absf(p.x) < 31.0 and absf(p.z) < 31.0:
		return
	push_warning("left the plane at %v - check the routine" % p)
	print("  !! left the plane at ", p)
	_player.global_position = Vector3(0.0, 0.05, 10.0)
	_player.velocity = Vector3.ZERO


func _maybe_capture() -> void:
	_tick += 1
	if _dry or _tick % EVERY != 0:
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_jpg("%s/frame_%05d.jpg" % [OUT, _n], 0.88)
	_n += 1

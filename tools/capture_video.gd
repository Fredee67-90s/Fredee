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

const OUT := "user://video"
const EVERY := 2  ## capture one frame per this many physics steps

var _world: Node
var _player: PlayerController
var _n := 0
var _tick := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var packed := load("res://scenes/training_ground.tscn") as PackedScene
	_world = packed.instantiate()
	root.add_child(_world)
	_player = _world.get_node("Player")
	_player.global_position = Vector3(0.0, 0.05, 24.0)
	await process_frame
	DisplayServer.window_set_size(Vector2i(1280, 720))
	root.content_scale_size = Vector2i(1280, 720)

	# Let the camera settle before the first captured frame.
	await _warm(60)

	var F := Vector2(0.0, -1.0)

	print("-- idle")
	await _go(45, Vector2.ZERO, false)

	print("-- walk (half-magnitude stick)")
	await _go(100, Vector2(0.0, -0.35), false)

	print("-- run")
	await _go(110, F, false)

	print("-- run, turning: the model yaws, the direction follows at once")
	await _arc(100, 0.0, PI * 0.9, false)

	print("-- stop dead, no slide")
	await _go(40, Vector2.ZERO, false)

	print("-- naruto run, straight")
	await _go(170, F, true)

	print("-- naruto run, fighting the turn: heavier, and it costs speed")
	await _arc(130, 0.0, -PI * 0.75, true)
	await _go(50, Vector2(0.0, 1.0), true)

	print("-- release: drops back to run, then to idle")
	await _go(50, Vector2(0.0, 1.0), false)
	await _go(45, Vector2.ZERO, false)

	print("-- short hop: button released early")
	_player.touch_jump_pressed()
	await _go(5, Vector2.ZERO, false)
	_player.touch_jump_released()
	await _go(55, Vector2.ZERO, false)

	print("-- full jump: held to the top")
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

	print("-- running jump with air control")
	await _go(90, F, false)
	_player.touch_jump_pressed()
	await _go(30, F, false)
	_player.touch_jump_released()
	await _go(55, F, false)
	await _go(40, Vector2.ZERO, false)

	# Line up on the boxes, which sit at z = -9.
	print("-- approach the boxes")
	_player.global_position = Vector3(-4.0, 0.05, 2.0)
	await _warm(30)
	await _go(70, F, false)

	print("-- jump onto the 1m box, then the 2m box")
	_player.touch_jump_pressed()
	await _go(28, F, false)
	_player.touch_jump_released()
	await _go(70, F, false)
	await _go(30, Vector2.ZERO, false)

	print("-- double jump up to the 4m box")
	_player.global_position = Vector3(4.0, 0.05, -5.5)
	await _warm(30)
	await _go(20, F, false)
	_player.touch_jump_pressed()
	await _go(24, F, false)
	_player.touch_jump_released()
	await _go(4, F, false)
	_player.touch_jump_pressed()
	await _go(10, F, false)
	_player.touch_jump_released()
	await _go(90, F, false)
	await _go(60, Vector2.ZERO, false)

	print("frames written to ", ProjectSettings.globalize_path(OUT), " : ", _n)
	quit()


## Hold a direction for `count` physics steps, capturing as we go.
func _go(count: int, move: Vector2, naruto: bool) -> void:
	for i in count:
		_player.touch_move = move
		_player.touch_naruto_held = naruto
		await physics_frame
		await _maybe_capture()


## Sweep the stick from one heading to another, so the turn is a real turn
## and not a single-frame reversal.
func _arc(count: int, from_a: float, to_a: float, naruto: bool) -> void:
	for i in count:
		var t := float(i) / float(max(count - 1, 1))
		var a := lerpf(from_a, to_a, t)
		_player.touch_move = Vector2(0.0, -1.0).rotated(a)
		_player.touch_naruto_held = naruto
		await physics_frame
		await _maybe_capture()


## Settle without recording, for teleports and the opening frames.
func _warm(count: int) -> void:
	for i in count:
		_player.touch_move = Vector2.ZERO
		_player.touch_naruto_held = false
		await physics_frame


func _maybe_capture() -> void:
	_tick += 1
	if _tick % EVERY != 0:
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_jpg("%s/frame_%05d.jpg" % [OUT, _n], 0.88)
	_n += 1

extends SceneTree

## Screenshots of the running training ground, for the checks that are about
## how it looks rather than what it computes: camera framing against
## docs/reference/camera_framing.jpg, and whether the character visibly climbs
## in frame on a jump before the camera catches up.
##
##   xvfb-run -a godot --path . --rendering-method gl_compatibility \
##       --rendering-driver opengl3 --script res://tools/capture_frames.gd

const OUT := "user://shots"

var _world: Node
var _player: PlayerController


func _initialize() -> void:
	_run()


func _run() -> void:
	# Software rendering takes seconds a frame here, so without this Godot
	# runs up to eight catch-up physics steps per rendered frame and every
	# scripted beat below silently stretches.
	Engine.max_physics_steps_per_frame = 1
	DirAccess.make_dir_recursive_absolute(OUT)
	var packed := load("res://scenes/training_ground.tscn") as PackedScene
	_world = packed.instantiate()
	root.add_child(_world)
	_player = _world.get_node("Player")
	# Start well back from the boxes so the run and naruto run shots are not
	# taken with the character parked against one.
	_player.global_position = Vector3(0.0, 0.05, 26.0)
	await process_frame

	DisplayServer.window_set_size(Vector2i(1280, 720))
	root.content_scale_size = Vector2i(1280, 720)

	# Settle, then stand still: this is the framing shot.
	await _steps(90, Vector2.ZERO, false)
	await _shot("01_idle")

	# Run, so the distance and FOV have changed state.
	await _steps(75, Vector2(0.0, -1.0), false)
	await _shot("02_run")

	# Naruto run: the wide FOV and the dramatic lean.
	await _steps(80, Vector2(0.0, -1.0), true)
	await _shot("03_naruto_run")
	await _steps(6, Vector2(0.0, -1.0), true)
	await _shot("04_naruto_run_later")

	# Jump from a standstill, sampled through the arc. The point of the
	# sequence is the character climbing in frame before the camera settles.
	await _steps(60, Vector2.ZERO, false)
	_player.touch_jump_pressed()
	await _steps(3, Vector2.ZERO, false)
	await _shot("05_jump_t0")
	await _steps(6, Vector2.ZERO, false)
	await _shot("06_jump_t1")
	await _steps(8, Vector2.ZERO, false)
	_player.touch_jump_released()
	await _shot("07_jump_apex")
	await _steps(10, Vector2.ZERO, false)
	await _shot("08_jump_fall")
	await _steps(14, Vector2.ZERO, false)
	await _shot("09_jump_land")

	# Double jump, to see the flip. Taken at the apex of the first jump, which
	# is where a player would actually press it.
	await _steps(40, Vector2.ZERO, false)
	_player.touch_jump_pressed()
	await _steps(28, Vector2.ZERO, false)
	_player.touch_jump_released()
	await _steps(2, Vector2.ZERO, false)
	_player.touch_jump_pressed()
	await _steps(3, Vector2.ZERO, false)
	await _shot("10_flip_a")
	await _steps(4, Vector2.ZERO, false)
	await _shot("11_flip_b")
	await _steps(4, Vector2.ZERO, false)
	await _shot("12_flip_c")
	await _steps(4, Vector2.ZERO, false)
	await _shot("13_flip_d")
	await _steps(5, Vector2.ZERO, false)
	await _shot("14_flip_e")

	print("shots written to ", ProjectSettings.globalize_path(OUT))
	quit()


func _steps(count: int, move: Vector2, naruto: bool) -> void:
	for i in count:
		_player.touch_move = move
		_player.touch_naruto_held = naruto
		await physics_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png("%s/%s.png" % [OUT, name])
	print("  shot %s  state=%s  speed=%.2f  y=%.2f"
		% [name, _player.state_name(), _player.horizontal_speed(),
		   _player.global_position.y])

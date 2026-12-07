extends SceneTree

## Close-ups of the character's head and upper body in Godot, not in Blender.
##
## A VRoid face is built from layered alpha quads - iris, highlight, mouth,
## brows - sitting on top of the skin. Whether those read correctly depends
## entirely on the transparency the engine gives them, so judging the face
## from a Blender render says nothing about the game. This renders them with
## the shipping materials, at a size where you can actually see them.
##
##   xvfb-run -a godot --path . --rendering-method gl_compatibility \
##       --rendering-driver opengl3 --script res://tools/capture_portrait.gd

const OUT := "user://portrait"

var _world: Node
var _player: PlayerController
var _cam: Camera3D


func _initialize() -> void:
	_run()


func _run() -> void:
	Engine.max_physics_steps_per_frame = 1
	DirAccess.make_dir_recursive_absolute(OUT)
	_world = load("res://scenes/training_ground.tscn").instantiate()
	root.add_child(_world)
	_player = _world.get_node("Player")
	_player.global_position = Vector3(0.0, 0.05, 20.0)
	await process_frame

	# Our own camera, so the shot does not depend on the follow rig.
	_cam = Camera3D.new()
	_world.add_child(_cam)
	_cam.fov = 28.0
	_cam.current = true

	DisplayServer.window_set_size(Vector2i(900, 900))
	root.content_scale_size = Vector2i(900, 900)

	await _steps(60, Vector2.ZERO, false)
	await _shot("head_front", Vector3(0.0, 1.62, -1.15))
	await _shot("head_side", Vector3(1.15, 1.62, 0.0))
	await _shot("upper_front", Vector3(0.0, 1.30, -2.0))

	await _steps(70, Vector2(0.0, -1.0), false)
	await _shot("run_head", Vector3(0.9, 1.55, -0.9))

	await _steps(70, Vector2(0.0, -1.0), true)
	await _shot("naruto_head", Vector3(1.0, 1.25, -1.0))

	print("portraits in ", ProjectSettings.globalize_path(OUT))
	quit()


func _steps(count: int, move: Vector2, naruto: bool) -> void:
	for i in count:
		_player.touch_move = move
		_player.touch_naruto_held = naruto
		await physics_frame


func _shot(name: String, offset: Vector3) -> void:
	var head := _player.global_position + Vector3.UP * 1.45
	_cam.global_position = _player.global_position + offset
	_cam.look_at(head, Vector3.UP)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OUT, name])
	print("  ", name)

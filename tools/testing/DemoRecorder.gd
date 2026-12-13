extends Node
## Plays a scripted routine and writes one PNG per frame, for making a clip.
## Not part of the game: it lives under tools/ and is never loaded by the game.

const OUT := "/tmp/claude-0/s/911959872998/scratchpad/frames"
const FPS := 30

var stage: Stage
var _n := 0
var _recording := false


func _ready() -> void:
	# Run with --fixed-fps 30 so one rendered frame is exactly one physics tick
	# and the clip plays back at the speed it was simulated.
	Engine.physics_ticks_per_second = FPS
	DirAccess.make_dir_recursive_absolute(OUT)
	for f in DirAccess.get_files_at(OUT):
		DirAccess.remove_absolute("%s/%s" % [OUT, f])
	stage = preload("res://Scenes/TestStage.tscn").instantiate()
	stage.show_debug = false
	var who := fighters()
	if who.size() == 2:
		stage.left_character = who[0]
		stage.right_character = who[1]
	add_child(stage)
	await get_tree().process_frame
	_recording = true
	_capture_loop()
	await routine()
	_recording = false
	await get_tree().process_frame
	get_tree().quit()


func _capture_loop() -> void:
	while _recording:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/f_%05d.png" % [OUT, _n])
		_n += 1


func fighters() -> PackedStringArray:
	## A clip can put two particular fighters on the stage; by default the
	## stage's own pair is used.
	return PackedStringArray()


func hold(action: String, frames: int) -> void:
	Input.action_press(action)
	await wait(frames)
	Input.action_release(action)


func press(action: String) -> void:
	Input.action_press(action)
	await wait(2)
	Input.action_release(action)


func wait(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame


func routine() -> void:
	await wait(30)                       # idle
	await hold("p1_right", 10)           # walk
	await wait(8)
	await hold("p1_left", 10)
	await wait(14)
	await hold("p1_right", 55)           # walk into run
	await wait(20)
	await press("p1_jump")               # jump
	await wait(12)
	await press("p1_jump")               # double jump
	await wait(45)
	Input.action_press("p1_right")       # dash forward
	await wait(2)
	await press("p1_dash")
	await wait(18)
	Input.action_release("p1_right")
	await wait(16)
	Input.action_press("p1_left")        # back dash
	await wait(2)
	await press("p1_dash")
	await wait(26)
	Input.action_release("p1_left")
	await wait(14)
	await press("p1_jump")               # air dash
	await wait(10)
	Input.action_press("p1_right")
	await wait(2)
	await press("p1_dash")
	await wait(30)
	Input.action_release("p1_right")
	await wait(20)
	await hold("p1_guard", 40)           # guard
	await wait(10)
	# Sasuke takes a turn so both characters are seen moving
	await hold("p2_left", 40)
	await press("p2_jump")
	await wait(14)
	await press("p2_jump")
	await wait(40)
	Input.action_press("p2_left")
	await wait(2)
	await press("p2_dash")
	await wait(30)
	Input.action_release("p2_left")
	await wait(40)

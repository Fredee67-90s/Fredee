extends Node
## The whole game as it stands: the select screen with all seven fighters,
## then three matches picked from it.  Not part of the game - it lives under
## tools/ and is never loaded by the game.

const OUT := "/tmp/claude-0/s/911959872998/scratchpad/frames"
const FPS := 30

var _n := 0
var _recording := false


func _ready() -> void:
	Engine.physics_ticks_per_second = FPS
	DirAccess.make_dir_recursive_absolute(OUT)
	for f in DirAccess.get_files_at(OUT):
		DirAccess.remove_absolute("%s/%s" % [OUT, f])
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
		get_viewport().get_texture().get_image().save_png("%s/f_%05d.png" % [OUT, _n])
		_n += 1


func wait(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame


func press(action: String) -> void:
	Input.action_press(action)
	await wait(2)
	Input.action_release(action)
	await wait(2)


func _release_all() -> void:
	for p in ["p1", "p2"]:
		for a in ["left", "right", "up", "down", "jump", "dash", "attack",
				  "guard", "special"]:
			Input.action_release("%s_%s" % [p, a])


func _select() -> CharacterSelect:
	var sel: CharacterSelect = preload("res://Scenes/CharacterSelect.tscn").instantiate()
	get_tree().root.add_child(sel)
	await get_tree().process_frame
	return sel


func _stage() -> Stage:
	for n in get_tree().root.get_children():
		if n is Stage:
			return n
	return null


func _step_to(sel: CharacterSelect, side: int, want: String, dwell: int) -> void:
	## Walk a cursor along the roster to a named fighter, pausing on each so
	## the preview has time to animate and the name can be read.
	var p := "p1" if side == 0 else "p2"
	var guard := 0
	while sel.roster[sel.picks[side]] != want and guard < 12:
		await press("%s_right" % p)
		await wait(dwell)
		guard += 1


func _match(a: String, b: String, first: bool) -> void:
	var sel := await _select()
	await wait(20 if first else 10)
	# P1 walks the whole roster the first time, so every fighter is seen
	if first:
		for i in sel.roster.size() - 1:
			await press("p1_right")
			await wait(26)
	await _step_to(sel, 0, a, 20)
	await press("p1_attack")
	await wait(14)
	await _step_to(sel, 1, b, 20)
	await press("p2_attack")
	await wait(26)

	var st := _stage()
	if st == null:
		return
	await wait(16)
	# a short exchange: walk in, chain, then a special each way
	await _hold("p1_right", 22)
	await wait(4)
	for i in 3:
		await press("p1_attack")
		await wait(11)
	await wait(36)
	st.p1.health = st.p1.max_health
	st.p2.health = st.p2.max_health
	st.p1.global_position = Vector2(620.0, st.ground_y)
	st.p2.global_position = Vector2(800.0, st.ground_y)
	st.p1._set_state(Fighter.S.IDLE, true)
	st.p2._set_state(Fighter.S.IDLE, true)
	await wait(14)
	Input.action_press("p1_right")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_right")
	await wait(70)
	st.p1.health = st.p1.max_health
	st.p2.health = st.p2.max_health
	st.p1.global_position = Vector2(640.0, st.ground_y)
	st.p2.global_position = Vector2(760.0, st.ground_y)
	st.p1._set_state(Fighter.S.IDLE, true)
	await wait(12)
	Input.action_press("p1_up")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_up")
	await wait(80)
	_release_all()
	st.queue_free()
	await get_tree().process_frame


func _hold(action: String, frames: int) -> void:
	Input.action_press(action)
	await wait(frames)
	Input.action_release(action)


func routine() -> void:
	await _match("Superman", "Boruto", true)
	await _match("SasukeAdult", "Itadori", false)
	await _match("Naruto", "SasukeCloak", false)

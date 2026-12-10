extends Node
## Automated movement test: drives the fighters with synthetic input, checks
## what actually happened, and writes screenshots.  Run with:
##   xvfb-run godot --path . --script-scene res://tools/testing/MovementTest.tscn

const SHOT_DIR := "/tmp/claude-0/s/911959872998/scratchpad/shots"

var stage: Stage
var results: Array[String] = []
var failures := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SHOT_DIR)
	stage = preload("res://Scenes/TestStage.tscn").instantiate()
	add_child(stage)
	await get_tree().process_frame
	run_tests()


func _press(a: String) -> void:
	Input.action_press(a)

func _release(a: String) -> void:
	Input.action_release(a)

func _release_all() -> void:
	for a in ["p1_left", "p1_right", "p1_up", "p1_down", "p1_jump", "p1_dash", "p1_guard"]:
		Input.action_release(a)


func _steps(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(name: String, ok: bool, detail: String) -> void:
	results.append("%s  %-34s %s" % ["PASS" if ok else "FAIL", name, detail])
	if not ok:
		failures += 1


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [SHOT_DIR, name])


func run_tests() -> void:
	var p1 := stage.p1
	var p2 := stage.p2
	await _steps(20)

	# --- idle ---------------------------------------------------------
	_check("idle state", p1.state_name() == "idle", "state=%s" % p1.state_name())
	_check("idle on floor", p1.is_on_floor(), "y=%.1f" % p1.global_position.y)
	await _shot("01_idle")

	# --- walk then run (hold direction) --------------------------------
	var x0 := p1.global_position.x
	_press("p1_right")
	await _steps(6)
	var walking := p1.state_name()
	await _steps(40)
	var running := p1.state_name()
	var x1 := p1.global_position.x
	_release_all()
	_check("walk on tap-hold", walking in ["walk", "run"], "state=%s" % walking)
	_check("run after hold", running == "run", "state=%s" % running)
	_check("moved right", x1 > x0 + 40.0, "dx=%.1f" % (x1 - x0))
	await _shot("02_run")

	# --- deceleration ---------------------------------------------------
	await _steps(25)
	_check("decelerates to idle", p1.state_name() == "idle" and absf(p1.velocity.x) < 1.0,
		"state=%s vx=%.2f" % [p1.state_name(), p1.velocity.x])

	# --- facing follows movement ----------------------------------------
	_press("p1_left")
	await _steps(8)
	var face_moving_left := p1.facing
	var flipped_left: bool = p1.get_node("Sprite").flip_h
	_release_all()
	_check("turns left when running left", face_moving_left == -1 and flipped_left,
		"facing=%d flip_h=%s" % [face_moving_left, str(flipped_left)])
	await _shot("02b_run_left")
	_press("p1_right")
	await _steps(8)
	_check("turns right when running right", p1.facing == 1 and not p1.get_node("Sprite").flip_h,
		"facing=%d" % p1.facing)
	_release_all()
	await _steps(30)

	# --- squares up to the opponent once standing still -------------------
	var keep := p2.global_position.x
	p2.global_position.x = p1.global_position.x - 150.0
	await _steps(6)
	var face_idle := p1.facing
	p2.global_position.x = keep
	await _steps(6)
	_check("squares up when idle", face_idle == -1, "facing=%d" % face_idle)

	# --- jump -----------------------------------------------------------
	var y_ground := p1.global_position.y
	_press("p1_jump")
	await _steps(2)
	_release("p1_jump")
	await _steps(14)
	var apex_state := p1.state_name()
	var y_air := p1.global_position.y
	_check("jump leaves the floor", y_air < y_ground - 40.0, "dy=%.1f" % (y_ground - y_air))
	_check("jump animation", apex_state in ["jump_rise", "jump_fall"], "state=%s" % apex_state)
	await _shot("03_jump")

	# --- double jump ----------------------------------------------------
	var y_before_dj := p1.global_position.y
	var vy_before := p1.velocity.y
	_press("p1_jump")
	await _steps(2)
	_release("p1_jump")
	await _steps(2)
	_check("double jump re-launches", p1.velocity.y < vy_before - 100.0,
		"vy %.0f -> %.0f" % [vy_before, p1.velocity.y])

	# --- landing --------------------------------------------------------
	var guard := 0
	while not p1.is_on_floor() and guard < 400:
		await get_tree().physics_frame
		guard += 1
	await _steps(1)
	_check("lands back on the floor", p1.is_on_floor() and absf(p1.global_position.y - y_ground) < 1.5,
		"y=%.1f (ground %.1f)" % [p1.global_position.y, y_ground])
	var landed := p1.state_name()
	_check("landing animation", landed in ["land", "idle"], "state=%s" % landed)
	await _steps(30)
	_check("recovers to idle", p1.state_name() == "idle", "state=%s" % p1.state_name())

	# --- ground dash ----------------------------------------------------
	var dx0 := p1.global_position.x
	_press("p1_right")
	await _steps(1)
	_press("p1_dash")
	await _steps(2)
	var dash_state := p1.state_name()
	await _steps(10)
	_release_all()
	var dx1 := p1.global_position.x
	_check("ground dash plays dash", dash_state == "dash", "state=%s" % dash_state)
	_check("ground dash covers ground", dx1 > dx0 + 45.0, "dx=%.1f" % (dx1 - dx0))
	await _shot("04_dash")
	await _steps(30)

	# --- back dash ------------------------------------------------------
	var bx0 := p1.global_position.x
	_press("p1_left")
	await _steps(1)
	_press("p1_dash")
	await _steps(12)
	_release_all()
	_check("back dash moves backwards", p1.global_position.x < bx0 - 40.0,
		"dx=%.1f" % (p1.global_position.x - bx0))
	await _steps(30)

	# --- air dash -------------------------------------------------------
	_press("p1_jump")
	await _steps(2)
	_release("p1_jump")
	await _steps(8)
	var ax0 := p1.global_position.x
	_press("p1_right")
	await _steps(1)
	_press("p1_dash")
	await _steps(8)
	var air_dx := p1.global_position.x - ax0
	_release_all()
	_check("air dash moves in the air", air_dx > 30.0 and not p1.is_on_floor(), "dx=%.1f" % air_dx)
	await _shot("05_airdash")
	guard = 0
	while not p1.is_on_floor() and guard < 400:
		await get_tree().physics_frame
		guard += 1
	await _steps(30)

	# --- guard ----------------------------------------------------------
	_press("p1_guard")
	await _steps(4)
	var guard_state := p1.state_name()
	_check("guard holds", guard_state == "guard", "state=%s" % guard_state)
	await _shot("06_guard")
	_release_all()
	await _steps(6)
	_check("guard releases", p1.state_name() == "idle", "state=%s" % p1.state_name())

	# --- Sasuke uses his own animations ----------------------------------
	_check("p2 is Sasuke", p2.character_name == "Sasuke", p2.character_name)
	_check("p2 has no invented walk", not p2.lib.has_state("walk"),
		"states=%s" % str(p2.lib.sprite_frames.get_animation_names()))
	_check("p1 and p2 differ", p1.lib.sprite_frames != p2.lib.sprite_frames, "separate SpriteFrames")

	# --- camera keeps both framed ----------------------------------------
	p1.global_position.x = 300.0
	p2.global_position.x = 1100.0
	await _steps(120)
	await _shot("07_camera_wide")
	var cam := stage.get_node("Camera") as Camera2D
	var half := 640.0 / (cam.zoom.x * 2.0)
	var l := cam.global_position.x - half
	var r := cam.global_position.x + half
	_check("camera frames both fighters",
		p1.global_position.x > l - 1.0 and p2.global_position.x < r + 1.0,
		"view %.0f..%.0f  p1=%.0f p2=%.0f" % [l, r, p1.global_position.x, p2.global_position.x])
	_check("screen edge keeps the pair together",
		p2.global_position.x - p1.global_position.x < 640.0 / cam.min_zoom,
		"separation=%.0f" % (p2.global_position.x - p1.global_position.x))

	# --- pushboxes --------------------------------------------------------
	p1.global_position.x = 700.0
	p2.global_position.x = 706.0
	await _steps(6)
	var sep := absf(p2.global_position.x - p1.global_position.x)
	_check("fighters push apart", sep >= stage.push_width - 1.0, "separation=%.1f" % sep)
	await _shot("08_pushbox")

	print("\n==== MOVEMENT TEST ====")
	for r2 in results:
		print(r2)
	print("==== %d checks, %d failed ====" % [results.size(), failures])
	get_tree().quit(1 if failures > 0 else 0)

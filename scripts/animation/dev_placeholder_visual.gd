extends Node2D
## TEMPORARY development stand-in. Not character art, not a design proposal.
##
## It exists only so movement, collision, depth sorting and the clash detector
## can be tuned and verified before artwork is in the project. It is an abstract
## marker — a capsule body, a facing arrow and a state label. It is NOT a
## substitute for Naruto or Sasuke and it vanishes automatically the moment a
## FighterSpriteSet with real SpriteFrames is assigned.

var tint: Color = Color(0.75, 0.75, 0.78)
var label_text: String = ""
var speed_ratio: float = 1.0

const BODY_HEIGHT := 34.0
const BODY_WIDTH := 14.0

var _pose: String = "idle"
var _dir_bucket: int = 0
var _phase: float = 0.0
var _font: Font


func _ready() -> void:
	_font = ThemeDB.fallback_font
	z_index = 0


func set_pose(logical_key: String, dir_bucket: int) -> void:
	_pose = logical_key
	_dir_bucket = dir_bucket


func _process(delta: float) -> void:
	# Cadence differs per state so walk/run/clash are distinguishable at a glance
	# while tuning. Purely diagnostic motion.
	var cadence := 0.0
	match _pose:
		"walk":
			cadence = 6.0
		"run":
			cadence = 11.0
		"clash_windup", "clash_strike", "clash_block", "clash_deflect", \
		"clash_counter", "clash_clinch", "clash_win", "clash_lose":
			cadence = 16.0
		"knockback":
			cadence = 0.0
		_:
			cadence = 1.6
	_phase += delta * cadence * speed_ratio
	queue_redraw()


func _draw() -> void:
	var bob := 0.0
	var lean := 0.0
	if _pose == "walk":
		bob = sin(_phase) * 1.5
	elif _pose == "run":
		bob = sin(_phase) * 2.5
		lean = 3.0
	elif _pose.begins_with("clash"):
		bob = sin(_phase) * 1.0

	var feet := Vector2(0.0, 0.0)
	var head := Vector2(lean, -BODY_HEIGHT + bob)

	# Ground shadow — also a visual check that depth sorting is working.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2(0, 0), BODY_WIDTH * 0.72, Color(0, 0, 0, 0.30))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Capsule body.
	var body_col := tint
	if _pose == "knockback":
		body_col = tint.lerp(Color(1, 0.3, 0.3), 0.5)
	draw_line(feet + Vector2(0, -4), head, body_col, BODY_WIDTH, true)
	draw_circle(head, BODY_WIDTH * 0.52, body_col.lightened(0.18))

	# Facing arrow, drawn in the 8-way bucket the movement code resolved.
	var ang := float(_dir_bucket) * TAU / 8.0
	var dir := Vector2(cos(ang), sin(ang) * 0.6)
	var origin := Vector2(0, -BODY_HEIGHT * 0.55)
	var tip := origin + dir * 20.0
	draw_line(origin, tip, Color(1, 1, 1, 0.9), 2.0, true)
	var perp := dir.orthogonal() * 4.0
	draw_colored_polygon(
		PackedVector2Array([tip + dir * 5.0, tip + perp, tip - perp]),
		Color(1, 1, 1, 0.9)
	)

	if _font == null:
		return
	# State readout + the standing reminder that art is missing.
	draw_string(_font, Vector2(-30, -BODY_HEIGHT - 14), "%s" % _pose,
		HORIZONTAL_ALIGNMENT_CENTER, 60, 8, Color(1, 1, 1, 0.85))
	if not label_text.is_empty():
		draw_string(_font, Vector2(-40, -BODY_HEIGHT - 24), label_text,
			HORIZONTAL_ALIGNMENT_CENTER, 80, 8, tint.lightened(0.3))
	draw_string(_font, Vector2(-40, 14), "[no sprites]",
		HORIZONTAL_ALIGNMENT_CENTER, 80, 7, Color(1, 0.55, 0.55, 0.8))

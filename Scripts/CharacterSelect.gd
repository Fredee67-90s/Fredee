extends Control
class_name CharacterSelect
## Pick a fighter for each side, then start the match.
##
## The roster is whatever is on disk: CharacterLibrary.list_characters() scans
## res://Characters, so a new fighter appears here the moment its folder does.
## No name is written into this script.

const STAGE := "res://Scenes/TestStage.tscn"
const CELL := Vector2(84, 112)

var roster: PackedStringArray = []
var picks: Array[int] = [0, 1]       ## left, right
var locked: Array[bool] = [false, false]
## On a phone there is only one on-screen pad, so one pad picks both sides in
## turn: it starts on P1, moves to P2 when P1 locks, and goes back on guard.
var _solo := false
var _hot := 0
var _previews: Array[AnimatedSprite2D] = []
var _cells: Array[Panel] = []
var _name_labels: Array[Label] = []
var _hint: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	roster = CharacterLibrary.list_characters()
	if roster.is_empty():
		push_error("CharacterSelect: no fighters under res://Characters")
		return
	picks[1] = 1 % roster.size()
	_solo = DisplayServer.is_touchscreen_available()
	_build()
	_refresh()
	## The pad hides itself on desktop, so this costs nothing there.
	add_child(preload("res://Scripts/TouchControls.gd").new())


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.08, 0.12)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var title := Label.new()
	title.text = "CHOOSE YOUR FIGHTER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 10)
	title.size = Vector2(640, 20)
	add_child(title)

	# the roster strip, centred
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.position = Vector2(320 - roster.size() * (CELL.x + 6) * 0.5, 120)
	add_child(row)
	for who in roster:
		var cell := Panel.new()
		cell.custom_minimum_size = CELL
		row.add_child(cell)
		_cells.append(cell)

		var sprite := AnimatedSprite2D.new()
		var lib := CharacterLibrary.load_character(who)
		sprite.sprite_frames = lib.sprite_frames
		if lib.sprite_frames.has_animation("idle"):
			sprite.animation = "idle"
			sprite.play("idle")
		var sc := float(lib.config.get("sprite_scale", 1.0))
		sprite.scale = Vector2(sc, sc)
		sprite.position = Vector2(CELL.x * 0.5, CELL.y - 20)
		sprite.centered = false
		var tex := lib.sprite_frames.get_frame_texture("idle", 0)
		if tex != null:
			sprite.offset = Vector2(-tex.get_size().x * 0.5,
									-tex.get_size().y + 2)
		cell.add_child(sprite)
		_previews.append(sprite)

		var nm := Label.new()
		nm.text = String(lib.config.get("display_name", who))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.position = Vector2(0, CELL.y - 16)
		nm.size = Vector2(CELL.x, 14)
		## A long name must not bleed into the next cell, and the strip gets
		## tighter with every fighter added, so it is clipped to its own cell.
		nm.clip_text = true
		nm.add_theme_font_size_override("font_size", 9)
		cell.add_child(nm)

	for i in 2:
		var lab := Label.new()
		lab.size = Vector2(300, 18)
		lab.position = Vector2(14 + i * 312, 56)
		lab.horizontal_alignment = (HORIZONTAL_ALIGNMENT_LEFT if i == 0
			else HORIZONTAL_ALIGNMENT_RIGHT)
		add_child(lab)
		_name_labels.append(lab)

	_hint = Label.new()
	_hint.size = Vector2(640, 40)
	_hint.position = Vector2(0, 250)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.text = ("< >  to choose, A to lock in - P1 first, then P2\nG goes back"
		if _solo
		else "P1  A / D  then  J to lock\nP2  arrows  then  KP 1 to lock")
	add_child(_hint)


func _refresh() -> void:
	for i in _cells.size():
		var on_left: bool = picks[0] == i and (not _solo or _hot == 0 or locked[0])
		var on_right: bool = picks[1] == i
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.13, 0.14, 0.20)
		sb.border_color = Color(0.30, 0.55, 1.0) if on_left else Color(1.0, 0.45, 0.25)
		sb.set_border_width_all(2 if (on_left or on_right) else 0)
		if on_left and on_right:
			sb.border_color = Color(0.75, 0.55, 1.0)
		_cells[i].add_theme_stylebox_override("panel", sb)
	for i in 2:
		_name_labels[i].text = "%s: %s%s" % ["P1" if i == 0 else "P2",
			roster[picks[i]], "  READY" if locked[i] else ""]


func _move(side: int, step: int) -> void:
	if locked[side]:
		return
	picks[side] = wrapi(picks[side] + step, 0, roster.size())
	_refresh()


func _unhandled_input(_e: InputEvent) -> void:
	pass


func _pad(p: String, side: int) -> void:
	if Input.is_action_just_pressed("%s_left" % p):
		_move(side, -1)
	if Input.is_action_just_pressed("%s_right" % p):
		_move(side, 1)
	if Input.is_action_just_pressed("%s_attack" % p) and not locked[side]:
		locked[side] = true
		if _solo and side == 0:
			_hot = 1
		_refresh()
	if Input.is_action_just_pressed("%s_guard" % p):
		if locked[side]:
			locked[side] = false
			_refresh()
		elif _solo and side == 1:
			_hot = 0
			locked[0] = false
			_refresh()


func _process(_d: float) -> void:
	if _solo:
		_pad("p1", _hot)
	else:
		for side in 2:
			_pad("p1" if side == 0 else "p2", side)
	if locked[0] and locked[1]:
		_start()


func _start() -> void:
	set_process(false)
	var stage: Stage = load(STAGE).instantiate()
	## This is the game's own way into a match, so the debug read-out stays
	## off; the test scenes load the stage directly and keep it.
	stage.show_debug = false
	stage.left_character = roster[picks[0]]
	stage.right_character = roster[picks[1]]
	get_tree().root.add_child(stage)
	queue_free()

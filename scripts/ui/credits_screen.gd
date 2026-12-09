extends Control
## Attribution screen shown before the arena loads.
##
## The supplied sprite sheet carries the author's own term, "GIVE CREDITS IF
## USE". This is where that is honoured, so the credit ships with the build
## rather than living only in a .tres comment.
##
## Entries are data: adding an artist later is one line in `credits`, not a
## code change.

@export_multiline var credits: Array[String] = [
	"SPRITE ARTWORK",
	"Naruto sprite sheet by PedronickMugen",
	"Used under the author's stated terms: \"Give credits if use\"",
]
## Seconds before the arena loads on its own. Any key skips ahead.
@export var auto_advance_after: float = 6.0
@export var next_scene: String = "res://scenes/arena/test_arena.tscn"

var _elapsed: float = 0.0
var _advancing: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.06, 0.09)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	add_child(box)

	_line(box, "FREDEE", 22, Color(1, 0.78, 0.25))
	_line(box, "Movement Prototype", 10, Color(0.65, 0.68, 0.78))
	_spacer(box, 18)

	for entry in credits:
		var is_heading: bool = entry == entry.to_upper() and entry.length() < 30
		_line(box, entry, 11 if is_heading else 9,
			Color(0.95, 0.95, 1.0) if is_heading else Color(0.74, 0.77, 0.85))

	_spacer(box, 18)
	_line(box, "Naruto and its characters are the property of their respective rights holders.",
		8, Color(0.55, 0.58, 0.66))
	_line(box, "Non-commercial prototype.", 8, Color(0.55, 0.58, 0.66))
	_spacer(box, 16)
	_line(box, "press any key", 9, Color(0.5, 0.53, 0.62))


func _line(parent: Node, text: String, size: int, colour: Color) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	parent.add_child(l)


func _spacer(parent: Node, height: int) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	parent.add_child(c)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= auto_advance_after:
		_advance()


func _unhandled_input(event: InputEvent) -> void:
	# Ignore the first few frames so a held key from launch does not skip it.
	if _elapsed < 0.3:
		return
	if event is InputEventKey and event.pressed and not event.is_echo():
		_advance()
	elif event is InputEventJoypadButton and event.pressed:
		_advance()


func _advance() -> void:
	if _advancing:
		return
	_advancing = true
	get_tree().change_scene_to_file(next_scene)

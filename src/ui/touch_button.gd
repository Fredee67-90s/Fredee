class_name TouchButton
extends Control
##
## Round action button. Tracks its own finger so it works while both sticks
## are already held, and supports hold-to-repeat for automatic fire.
##

signal pressed()
signal released()

@export var label: String = ""
@export var glyph: String = ""
@export var radius: float = 52.0
@export var color: Color = Color(1, 1, 1, 0.14)
@export var active_color: Color = Color("#e8c15a")
@export var toggle_mode: bool = false
@export var font_size: int = 16

var held: bool = false
var toggled_on: bool = false

var _finger: int = -1
var _label_node: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2.ONE * radius * 2.0
	_label_node = Label.new()
	_label_node.text = glyph if glyph != "" else label
	_label_node.add_theme_font_size_override("font_size", font_size)
	_label_node.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	_label_node.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_label_node.add_theme_constant_override("outline_size", 4)
	_label_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label_node)


func set_text(t: String) -> void:
	if _label_node:
		_label_node.text = t


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if _finger == -1 and _inside(t.position):
				_finger = t.index
				held = true
				if toggle_mode:
					toggled_on = not toggled_on
				pressed.emit()
				queue_redraw()
				accept_event()
		elif t.index == _finger:
			_finger = -1
			held = false
			released.emit()
			queue_redraw()
			accept_event()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		# Sliding off the button releases it, sliding back on re-presses.
		if d.index == _finger and not _inside(d.position):
			_finger = -1
			held = false
			released.emit()
			queue_redraw()


func _inside(global_pos: Vector2) -> bool:
	var center := global_position + size * 0.5
	return global_pos.distance_to(center) <= radius * 1.1


func _draw() -> void:
	var center := size * 0.5
	var lit := held or (toggle_mode and toggled_on)
	var fill := active_color if lit else color
	draw_circle(center, radius, Color(fill.r, fill.g, fill.b, 0.85 if lit else fill.a))
	draw_arc(center, radius, 0, TAU, 40,
		Color(1, 1, 1, 0.5 if lit else 0.2), 2.0, true)
	if lit:
		draw_arc(center, radius + 4.0, 0, TAU, 40, Color(active_color.r, active_color.g, active_color.b, 0.35), 3.0, true)

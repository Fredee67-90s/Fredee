extends Control
class_name CameraDragArea

## The right half of the screen is a drag area for camera look.
##
## The jump and sprint buttons are siblings drawn after this node, so Godot's
## control input order gives them the touch first and this node never sees it.
## That is the rect exclusion the spec asks for — there is no rect maths to
## keep in sync with the layout.

signal dragged(delta_pixels: Vector2)

var _touch_index: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _touch_index == -1:
			_touch_index = touch.index
			accept_event()
		elif not touch.pressed and touch.index == _touch_index:
			_touch_index = -1
			accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			dragged.emit(drag.relative)
			accept_event()

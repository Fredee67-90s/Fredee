class_name CameraTouchArea
extends Control
## Right-hand swipe region that rotates the camera.
##
## Accumulates drag deltas and hands them to PlayerInput, which the camera
## consumes once per frame. Only follows the finger that started inside it, so
## the movement stick and the action buttons keep working at the same time.

signal look_delta(delta: Vector2)

var _touch_index: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
			accept_event()
		elif not event.pressed and event.index == _touch_index:
			_touch_index = -1
			accept_event()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		look_delta.emit(event.relative)
		accept_event()

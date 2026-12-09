extends Node
## Global hit-stop / impact freeze (autoload: HitStop).
##
## Scales Engine.time_scale down for a short REAL-TIME window so impacts read
## as contact rather than as a pause. Timing uses Time.get_ticks_msec(), which
## is unaffected by time_scale — a scaled SceneTreeTimer would never expire at
## time_scale = 0.

var _active: bool = false
var _ends_at_msec: int = 0
var _restore_scale: float = 1.0


func _ready() -> void:
	# Must keep ticking while the rest of the tree is effectively frozen.
	process_mode = Node.PROCESS_MODE_ALWAYS


## duration: real seconds to hold. scale: 0.0 = hard freeze, 0.05 = crawl.
func freeze(duration: float, scale: float = 0.0) -> void:
	if duration <= 0.0:
		return
	var requested_end: int = Time.get_ticks_msec() + int(duration * 1000.0)
	if _active:
		# Overlapping impacts extend rather than cut each other short.
		_ends_at_msec = maxi(_ends_at_msec, requested_end)
		return
	_active = true
	_restore_scale = Engine.time_scale
	_ends_at_msec = requested_end
	Engine.time_scale = clampf(scale, 0.0, 1.0)


func is_active() -> bool:
	return _active


func cancel() -> void:
	if not _active:
		return
	_active = false
	Engine.time_scale = _restore_scale


func _process(_delta: float) -> void:
	if _active and Time.get_ticks_msec() >= _ends_at_msec:
		cancel()

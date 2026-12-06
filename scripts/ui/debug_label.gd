extends Label
class_name MovementDebugLabel

## Required by section 1 — tuning movement blind is how this goes wrong.
## F1 toggles it.

@export var player_path: NodePath
@export var camera_rig_path: NodePath

var _player: PlayerController
var _rig: CameraRig


func _ready() -> void:
	_player = get_node_or_null(player_path) as PlayerController
	_rig = get_node_or_null(camera_rig_path) as CameraRig


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"toggle_debug"):
		visible = not visible
	if not visible or _player == null:
		return

	var anim := _player.get_node_or_null(_player.animation_tree_path) as PlayerAnimator
	var lines := [
		"state       %s" % _player.state_name(),
		"h speed     %5.2f m/s" % _player.horizontal_speed(),
		"v velocity  %5.2f m/s" % _player.velocity.y,
		"grounded    %s" % ("yes" if _player.is_on_floor() else "no"),
		"air jumps   %d" % _player.air_jumps_remaining(),
	]
	if anim:
		lines.append("clip        %s" % anim.current_clip())
	if _rig:
		lines.append("cam fov     %5.1f" % _rig.get_camera().fov)
	lines.append("")
	lines.append("WASD move · Shift naruto run · Alt walk · Space jump · F1 hide")
	text = "\n".join(lines)

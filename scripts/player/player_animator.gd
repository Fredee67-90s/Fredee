extends AnimationTree
class_name PlayerAnimator

## Thin driver over the AnimationTree state machine.
##
## Section 4 of the spec requires an AnimationTree state machine rather than
## direct AnimationPlayer calls, so nothing here touches the AnimationPlayer.
## Blend times live on the transitions inside player_anim_tree.tres:
## 0.15s everywhere, 0.2s into and out of naruto_run.
##
## The tree root is a blend tree: locomotion (state machine) -> speed
## (time scale) -> output. The time scale does two jobs:
##   * on the ground it matches the clip's authored stride to the real speed,
##     so the feet do not skate at any point on the walk/run/naruto ramp
##   * during the flip it compresses the 24-frame double_jump clip into
##     double_jump_flip_duration, which is what guarantees the rotation is
##     finished before touchdown

const PLAYBACK := "parameters/locomotion/playback"
const TIME_SCALE := "parameters/speed/scale"

const LOCOMOTION := {
	"idle": true, "walk": true, "run": true, "naruto_run": true,
}

@export_group("Clip stride speeds")
## Ground speed each looping clip was authored at, in m/s: how fast the
## character would travel if the feet never slipped. Measured from the clip
## and the body, not guessed — hip-to-ankle 0.853 m on the shipping avatar,
## two steps per cycle, so a cycle covers 4 * leg * sin(thigh):
##
##   walk        +-34 deg thigh, 32 frames -> 1.91 m per cycle -> 1.43 m/s
##   run         +-58 deg thigh, 20 frames -> 2.90 m per cycle -> 3.47 m/s
##   naruto_run  +-72 deg thigh, 18 frames -> 3.25 m per cycle -> 4.33 m/s
##
## These move with the body. `make_vrm_art.py` prints the right values for
## whatever avatar it bakes, because a taller character covers more ground per
## cycle and leaving these at a shorter body's numbers makes the legs race.
##
## The animator divides the real speed by these to get the playback rate, so
## the contact foot travels backwards at exactly the speed the body travels
## forwards and nothing skates. That only holds while the result is inside
## the clamp below.
@export var walk_clip_speed: float = 1.43
@export var run_clip_speed: float = 3.47
@export var naruto_clip_speed: float = 4.33
@export var min_time_scale: float = 0.5
## High enough that the spec's speeds never clamp: run needs 9.0/3.47 = 2.59
## and naruto_run needs 14.0/4.33 = 3.23. It used to sit at 2.0, which looks
## sane and is the reason the feet skated 39% in run and 47% in naruto_run —
## the clamp silently threw away the speed matching exactly when it was
## needed most. Lower this and the feet start sliding again.
@export var max_time_scale: float = 3.6

var _playback: AnimationNodeStateMachinePlayback
var _current: String = "idle"
var _flip_scale: float = 1.0
var _flipping: bool = false
var _ready_ok: bool = false


func _ready() -> void:
	# The imported glb decides what its AnimationPlayer is called, so find it
	# rather than hard-coding a path that a re-export could rename.
	if anim_player == NodePath() or get_node_or_null(anim_player) == null:
		var found := _find_animation_player(get_parent())
		if found:
			anim_player = get_path_to(found)
	active = true
	# Root motion stays off. All clips are in place; code owns the movement.
	root_motion_track = NodePath()
	_playback = get(PLAYBACK) as AnimationNodeStateMachinePlayback
	_ready_ok = _playback != null
	if not _ready_ok:
		push_warning("PlayerAnimator: no state machine playback. "
			+ "Is art/ninja.glb imported and the tree root assigned?")


## Called every physics frame by the controller.
func update(player: PlayerController, _delta: float) -> void:
	if not _ready_ok:
		return
	# Read the state machine rather than trusting a local copy: jump_start and
	# double_jump advance themselves at the end of their clip, so the tree
	# moves on without anybody calling travel.
	var actual := _playback.get_current_node()
	if actual != "":
		_current = actual

	_update_time_scale(player)
	var wanted := _wanted_state(player)
	if wanted != "" and wanted != _current:
		_playback.travel(wanted)
		_current = wanted


func _wanted_state(player: PlayerController) -> String:
	if player.is_landing():
		return "jump_land"
	if _flipping:
		return ""  # the flip owns the tree until it finishes
	match player.state:
		PlayerController.State.IDLE:
			return "idle"
		PlayerController.State.WALK:
			return "walk"
		PlayerController.State.RUN:
			return "run"
		PlayerController.State.NARUTO_RUN:
			return "naruto_run"
		PlayerController.State.JUMP:
			if _current == "jump_start":
				# jump_start auto-advances into jump_rise at the end of the
				# clip; cutting it short would lose the push-off.
				return ""
			return "jump_rise" if player.velocity.y > 0.0 else "jump_fall"
		PlayerController.State.DOUBLE_JUMP:
			return "double_jump"
	return ""


func _update_time_scale(player: PlayerController) -> void:
	if _flipping:
		set(TIME_SCALE, _flip_scale)
		return
	var scale := 1.0
	if not player.is_airborne_state():
		var speed := player.horizontal_speed()
		var clip_speed := run_clip_speed
		match player.state:
			PlayerController.State.WALK:
				clip_speed = walk_clip_speed
			PlayerController.State.NARUTO_RUN:
				clip_speed = naruto_clip_speed
			PlayerController.State.IDLE:
				clip_speed = 0.0
		if clip_speed > 0.0 and speed > 0.05:
			scale = clampf(speed / clip_speed, min_time_scale, max_time_scale)
	set(TIME_SCALE, scale)


func on_jump_start() -> void:
	if not _ready_ok:
		return
	_flipping = false
	_current = "jump_start"
	_playback.travel("jump_start")


## The clip is authored at 24 frames / 24 fps = 1.0s and squeezed into
## `duration`. The 360° finishes on frame 18, i.e. at 0.75 × duration.
func on_double_jump(duration: float) -> void:
	if not _ready_ok:
		return
	_flip_scale = 1.0 / maxf(duration, 0.05)
	_flipping = true
	_current = "double_jump"
	_playback.travel("double_jump")
	get_tree().create_timer(duration, false, true).timeout.connect(_end_flip)


func _end_flip() -> void:
	_flipping = false


func on_land() -> void:
	if not _ready_ok:
		return
	_flipping = false
	_current = "jump_land"
	_playback.travel("jump_land")


## 0..1 position through the current looping locomotion clip, or -1 when the
## current clip is not one of them. Used to put footfall dust under a foot.
func get_locomotion_phase() -> float:
	if not _ready_ok or not LOCOMOTION.has(_current):
		return -1.0
	var length := _playback.get_current_length()
	if length <= 0.0:
		return -1.0
	return fposmod(_playback.get_current_play_position() / length, 1.0)


func current_clip() -> String:
	return _current


static func _find_animation_player(node: Node) -> AnimationPlayer:
	if node == null:
		return null
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found:
			return found
	return null

class_name SprintClashDetector
extends Node
## Watches two fighters and reports the one moment that satisfies EVERY
## condition in README section 6. There is no clash button; this is the only
## way the sequence can start.
##
## All geometry is evaluated in ARENA space (perspective removed). In screen
## space the depth axis is foreshortened, which would distort every angle test
## and make a head-on vertical charge look like a glancing one.

signal clash_detected(a: Fighter, b: Fighter, contact_point: Vector2)
## Emitted when geometry qualified but the once-per-match flag was already spent.
signal clash_suppressed(reason: String)

@export var fighter_a_path: NodePath
@export var fighter_b_path: NodePath

@export_group("Trigger geometry")
## Contact range, in arena units.
@export var trigger_distance: float = 46.0
## Both must be heading within this cone of the opponent. Stops a fighter that
## is sprinting PAST the opponent from triggering a head-on clash.
@export_range(0.0, 90.0) var approach_cone_degrees: float = 38.0
## Their headings must be this close to directly opposed.
@export_range(0.0, 90.0) var opposition_tolerance_degrees: float = 46.0
## Perpendicular miss distance allowed at contact. A larger value lets glancing
## passes qualify, which section 6 forbids.
@export var max_lateral_offset: float = 26.0
## Distance must be closing by at least this much per second.
@export var min_closing_speed: float = 60.0

@export_group("Debug")
@export var debug_logging: bool = false

var fighter_a: Fighter
var fighter_b: Fighter

var _previous_distance: float = INF
var _armed: bool = true
## Set while a sequence runs or after a refusal, to stop re-evaluating.
var _suspended: bool = false
var _last_failure: String = "not evaluated"


func _ready() -> void:
	fighter_a = get_node_or_null(fighter_a_path) as Fighter
	fighter_b = get_node_or_null(fighter_b_path) as Fighter
	if fighter_a == null or fighter_b == null:
		push_warning("[SprintClashDetector] Both fighter paths must be set; detector disabled.")
		set_physics_process(false)


func suspend() -> void:
	_suspended = true


func resume() -> void:
	_suspended = false
	_previous_distance = INF


func last_failure_reason() -> String:
	return _last_failure


func _physics_process(_delta: float) -> void:
	if _suspended:
		return

	var distance := _arena_distance()
	var closing_speed := 0.0
	if _previous_distance < INF:
		closing_speed = (_previous_distance - distance) / maxf(get_physics_process_delta_time(), 0.0001)
	var previous := _previous_distance
	_previous_distance = distance

	if previous == INF:
		return  # need two frames to know whether distance is decreasing

	var reason := _evaluate(distance, previous, closing_speed)
	_last_failure = reason
	if not reason.is_empty():
		return

	# Geometry qualifies. The once-per-match rule is enforced by the sequence,
	# which is the only thing allowed to consume the flag.
	if not MatchState.can_trigger_special_sprint_clash():
		clash_suppressed.emit("already used this match")
		return

	var contact := _contact_point()
	if debug_logging:
		print("[SprintClashDetector] Conditions met at %s (closing %.1f px/s)" % [contact, closing_speed])
	clash_detected.emit(fighter_a, fighter_b, contact)


## Returns "" when every condition holds, otherwise the first failing reason.
## Written as a readable checklist deliberately: these are gameplay rules, and
## the debug overlay shows this string live while tuning.
func _evaluate(distance: float, previous_distance: float, closing_speed: float) -> String:
	# 1 & 3. Both running, under their own power, at genuine speed.
	if fighter_a.clash_locked or fighter_b.clash_locked:
		return "a fighter is already in a scripted sequence"
	if not fighter_a.is_running():
		return "%s is not running" % _name_of(fighter_a)
	if not fighter_b.is_running():
		return "%s is not running" % _name_of(fighter_b)

	var speed_a := fighter_a.arena_speed()
	var speed_b := fighter_b.arena_speed()
	if speed_a < fighter_a.movement_profile.clash_speed_threshold():
		return "%s too slow (%.0f)" % [_name_of(fighter_a), speed_a]
	if speed_b < fighter_b.movement_profile.clash_speed_threshold():
		return "%s too slow (%.0f)" % [_name_of(fighter_b), speed_b]

	# 4. Distance is decreasing, and meaningfully so.
	if distance >= previous_distance:
		return "distance not decreasing"
	if closing_speed < min_closing_speed:
		return "closing too slowly (%.0f)" % closing_speed

	# 5. Collide within an appropriate angle and distance.
	if distance > trigger_distance:
		return "out of range (%.0f)" % distance

	var pos_a := fighter_a.arena_position()
	var pos_b := fighter_b.arena_position()
	var a_to_b := (pos_b - pos_a)
	if a_to_b == Vector2.ZERO:
		return "degenerate positions"
	var axis := a_to_b.normalized()

	var dir_a := fighter_a.arena_velocity().normalized()
	var dir_b := fighter_b.arena_velocity().normalized()

	# 2. Moving TOWARDS each other: each heading points at the opponent.
	var cone := cos(deg_to_rad(approach_cone_degrees))
	if dir_a.dot(axis) < cone:
		return "%s not charging at opponent" % _name_of(fighter_a)
	if dir_b.dot(-axis) < cone:
		return "%s not charging at opponent" % _name_of(fighter_b)

	# Headings must be roughly opposed — rules out both running the same way.
	var opposition := cos(deg_to_rad(180.0 - opposition_tolerance_degrees))
	if dir_a.dot(dir_b) > opposition:
		return "not a head-on approach"

	# Lateral miss distance: would they actually collide, or pass by?
	var lateral: float = absf(a_to_b.dot(dir_a.orthogonal()))
	if lateral > max_lateral_offset:
		return "running past (lateral %.0f)" % lateral

	return ""


func _arena_distance() -> float:
	return fighter_a.arena_position().distance_to(fighter_b.arena_position())


func _contact_point() -> Vector2:
	return (fighter_a.global_position + fighter_b.global_position) * 0.5


func _name_of(f: Fighter) -> String:
	if f.sprite_set != null and not f.sprite_set.display_name.is_empty():
		return f.sprite_set.display_name
	return str(f.name)

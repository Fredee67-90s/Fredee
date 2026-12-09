extends Node2D
## Simple test arena. Deliberately plain — section 5 says not to spend time on
## environment art yet. Its jobs: draw a readable ground plane, keep fighters
## inside it, share one perspective value, and own match reset.

@export var perspective_y_scale: float = 0.62
@export var arena_size: Vector2 = Vector2(760.0, 420.0)
@export var floor_colour: Color = Color(0.17, 0.18, 0.23)
@export var floor_edge_colour: Color = Color(0.30, 0.32, 0.40)
@export var grid_colour: Color = Color(0.22, 0.23, 0.29)

@onready var _fighters_root: Node2D = $YSort

var _ai_enabled: bool = false


func _ready() -> void:
	# One perspective for every body, so movement, the clash detector and the
	# FX all agree about what "towards the camera" means.
	for f in get_tree().get_nodes_in_group("fighters"):
		if f is Fighter:
			f.perspective_y_scale = perspective_y_scale
	# Depth sorting for the angled view: whoever is lower on screen draws in front.
	_fighters_root.y_sort_enabled = true
	_build_bounds()
	queue_redraw()


## Containing wall matching the drawn floor plane, generated rather than
## hand-placed so the arena stays one editable number (arena_size).
func _build_bounds() -> void:
	if has_node("Bounds"):
		return
	var body := StaticBody2D.new()
	body.name = "Bounds"
	body.collision_layer = 1
	body.collision_mask = 0
	var poly := CollisionPolygon2D.new()
	poly.build_mode = CollisionPolygon2D.BUILD_SEGMENTS
	var radius: float = arena_size.x * 0.5
	var points := PackedVector2Array()
	var segments := 36
	for i in range(segments):
		var a: float = float(i) / float(segments) * TAU
		points.append(Vector2(cos(a) * radius, sin(a) * radius * perspective_y_scale))
	poly.polygon = points
	body.add_child(poly)
	add_child(body)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action("debug_reset_match"):
		reset_match()
	elif event.is_action("debug_toggle_ai"):
		toggle_ai_opponent()


## Lets one person verify the Sprint Clash: hands player 2's body to the AI.
func toggle_ai_opponent() -> void:
	_ai_enabled = not _ai_enabled
	var fighters := get_tree().get_nodes_in_group("fighters")
	if fighters.size() < 2:
		return
	var second := fighters[1] as Fighter
	if second != null:
		second.set_input_mode(_ai_enabled)
		print("[Arena] AI control for %s: %s" % [second.name, str(_ai_enabled)])


## A completely new match: the ONLY thing allowed to clear the clash flag.
func reset_match() -> void:
	MatchState.start_new_match()
	var i := 0
	for f in get_tree().get_nodes_in_group("fighters"):
		if f is Fighter:
			f.velocity = Vector2.ZERO
			f.set_clash_locked(false)
			f.global_position = _spawn_point(i)
			f.state_machine.transition_to("idle")
			i += 1
	for d in get_tree().get_nodes_in_group("clash_detectors"):
		if d is SprintClashDetector:
			d.resume()


func _spawn_point(index: int) -> Vector2:
	var offset: float = arena_size.x * 0.28
	return Vector2(-offset if index == 0 else offset, 0.0)


func _draw() -> void:
	var half := arena_size * 0.5
	# Ground plane, flattened to suggest the angled, elevated viewpoint.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, perspective_y_scale))
	draw_circle(Vector2.ZERO, half.x, floor_colour)
	draw_arc(Vector2.ZERO, half.x, 0.0, TAU, 72, floor_edge_colour, 2.0, true)
	draw_arc(Vector2.ZERO, half.x * 0.62, 0.0, TAU, 56, grid_colour, 1.0, true)
	# Sparse grid: makes speed, direction and depth movement readable while tuning.
	var step: float = 80.0
	var x: float = -half.x
	while x <= half.x:
		var h: float = sqrt(maxf(half.x * half.x - x * x, 0.0))
		draw_line(Vector2(x, -h), Vector2(x, h), grid_colour, 1.0)
		x += step
	var y: float = -half.x
	while y <= half.x:
		var w: float = sqrt(maxf(half.x * half.x - y * y, 0.0))
		draw_line(Vector2(-w, y), Vector2(w, y), grid_colour, 1.0)
		y += step
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

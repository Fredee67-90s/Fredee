class_name ClashSequence
extends Node
## Plays the special Naruto vs Sasuke Sprint Clash, and enforces section 7.
##
## Two hard rules are implemented here and nowhere else:
##
##   1. ONCE PER MATCH. The flag is claimed atomically from MatchState the
##      instant the sequence actually starts, and is never cleared on
##      completion — only MatchState.start_new_match() clears it.
##
##   2. NEVER FAKE IT. Before starting, both characters' artwork is checked
##      against the keys the choreography needs. If frames are missing the
##      sequence REFUSES to run, names the missing keys, and does not consume
##      the once-per-match flag. It will not dress up idle frames as a clash.

signal sequence_started(a: Fighter, b: Fighter)
signal sequence_finished(winner: Fighter, loser: Fighter)
signal sequence_refused(missing: Dictionary)
signal beat_impact(position: Vector2, strength: float)

@export var detector_path: NodePath
@export var camera_path: NodePath
@export var impact_fx_scene: PackedScene
## Leave null to use ClashChoreography.create_default().
@export var choreography: ClashChoreography
## When artwork is incomplete, still freeze and annotate so DETECTION can be
## verified during development. This is a diagnostic, never a stand-in for the
## real sequence, and it never consumes the once-per-match flag.
@export var diagnostic_on_missing_frames: bool = true
## Camera zoom held during the exchange. The reference footage pushes in hard
## at contact rather than staying wide.
@export var clash_zoom: float = 1.9

var _detector: SprintClashDetector
var _camera: Node
var _running: bool = false
var _refusal_cooldown: float = 0.0

const REFUSAL_COOLDOWN_SECONDS := 2.0


func _ready() -> void:
	if choreography == null:
		choreography = ClashChoreography.create_default()
	_detector = get_node_or_null(detector_path) as SprintClashDetector
	_camera = get_node_or_null(camera_path)
	if _detector != null:
		_detector.clash_detected.connect(_on_clash_detected)


func _process(delta: float) -> void:
	if _refusal_cooldown > 0.0:
		_refusal_cooldown -= delta
		if _refusal_cooldown <= 0.0 and _detector != null:
			_detector.resume()


func _on_clash_detected(a: Fighter, b: Fighter, contact: Vector2) -> void:
	if _running or _refusal_cooldown > 0.0:
		return

	# Verify BOTH characters can actually perform the exchange before claiming
	# the once-per-match flag.
	var required := choreography.required_keys()
	var missing := {
		_label(a): _gaps_for(a, required),
		_label(b): _gaps_for(b, required),
	}
	var has_gaps: bool = (missing[_label(a)] as PackedStringArray).size() > 0 \
		or (missing[_label(b)] as PackedStringArray).size() > 0

	if has_gaps:
		_refuse(a, b, contact, missing)
		return

	if not MatchState.consume_special_sprint_clash():
		return  # lost the race; another caller already claimed it

	_run_sequence(a, b, contact)


## Which required keys a fighter cannot honestly perform.
##
## A fighter with artwork but missing specific keys BLOCKS the sequence — that
## is the case where a clash would have to be faked from unrelated frames.
##
## A fighter with no artwork at all is a different situation: it renders the
## dev stand-in, which names each pose on screen as it plays. That is visibly
## unfinished rather than a disguised substitution, so it does not block a
## fighter who does have real frames from performing the exchange properly.
func _gaps_for(f: Fighter, required: Array) -> PackedStringArray:
	if f.sprite_set == null or f.sprite_set.is_placeholder():
		return PackedStringArray()
	return f.animation_driver.missing_from(required)


func _refuse(a: Fighter, b: Fighter, contact: Vector2, missing: Dictionary) -> void:
	push_warning(
		"[ClashSequence] Sprint Clash conditions were met, but the sequence will NOT play: "
		+ "required animation frames are missing. "
		+ "Missing for %s: %s | Missing for %s: %s"
		% [
			_label(a), ", ".join(missing[_label(a)]),
			_label(b), ", ".join(missing[_label(b)]),
		]
	)
	sequence_refused.emit(missing)
	_refusal_cooldown = REFUSAL_COOLDOWN_SECONDS
	if _detector != null:
		_detector.suspend()
	if diagnostic_on_missing_frames:
		_play_detection_diagnostic(a, b, contact)


## Developer feedback ONLY: proves the trigger conditions fired, without
## pretending to be the clash. No character animation is substituted.
func _play_detection_diagnostic(a: Fighter, b: Fighter, contact: Vector2) -> void:
	HitStop.freeze(0.12, 0.0)
	_shake(5.0)
	beat_impact.emit(contact, 1.0)
	a.set_clash_locked(true)
	b.set_clash_locked(true)
	a.face_point(b.global_position)
	b.face_point(a.global_position)
	await get_tree().create_timer(0.45).timeout
	a.set_clash_locked(false)
	b.set_clash_locked(false)


func _run_sequence(a: Fighter, b: Fighter, contact: Vector2) -> void:
	_running = true
	if _detector != null:
		_detector.suspend()

	# Decide the winner from the state at contact, before anything is modified.
	var winner: Fighter = _pick_winner(a, b)
	var loser: Fighter = b if winner == a else a

	# 2. Stop normal movement.
	a.set_clash_locked(true)
	b.set_clash_locked(true)
	a.state_machine.transition_to("clash")
	b.state_machine.transition_to("clash")
	sequence_started.emit(a, b)
	_focus(contact, true)

	# 3. Position and orient both characters correctly.
	var axis := _contact_axis(a, b)
	await _settle(a, b, contact, axis)

	# 4-6. The exchange.
	var initiator: Fighter = a
	var responder: Fighter = b
	for beat in choreography.beats:
		if beat == null:
			continue
		if beat.swap_roles:
			var tmp := initiator
			initiator = responder
			responder = tmp
		await _play_beat(beat, initiator, responder, contact, axis)

	# 7. A clear winner. 8. The loser is knocked backwards.
	await _finish(winner, loser, contact, axis)

	_running = false
	if _detector != null:
		_detector.resume()
	sequence_finished.emit(winner, loser)
	# NOTE: MatchState.special_sprint_clash_used stays true. Deliberate.


func _pick_winner(a: Fighter, b: Fighter) -> Fighter:
	match choreography.winner_rule:
		ClashChoreography.WinnerRule.ALWAYS_A:
			return a
		ClashChoreography.WinnerRule.ALWAYS_B:
			return b
		ClashChoreography.WinnerRule.RANDOM:
			return a if randf() < 0.5 else b
		_:
			var sa := a.arena_speed()
			var sb := b.arena_speed()
			if is_equal_approx(sa, sb):
				return a if randf() < 0.5 else b
			return a if sa > sb else b


func _contact_axis(a: Fighter, b: Fighter) -> Vector2:
	var axis := (b.arena_position() - a.arena_position())
	if axis == Vector2.ZERO:
		axis = Vector2.RIGHT
	return axis.normalized()


## Eases both bodies onto a clean, symmetrical contact line and squares them up.
func _settle(a: Fighter, b: Fighter, contact: Vector2, axis: Vector2) -> void:
	var half: float = choreography.beats[0].separation * 0.5 if not choreography.beats.is_empty() else 20.0
	var target_a := _arena_to_screen(a, _screen_to_arena(a, contact) - axis * half)
	var target_b := _arena_to_screen(b, _screen_to_arena(b, contact) + axis * half)
	var from_a := a.global_position
	var from_b := b.global_position
	var elapsed := 0.0
	var dur: float = maxf(choreography.settle_duration, 0.001)
	while elapsed < dur:
		var t: float = ease(clampf(elapsed / dur, 0.0, 1.0), 0.4)
		a.global_position = from_a.lerp(target_a, t)
		b.global_position = from_b.lerp(target_b, t)
		a.face_point(b.global_position)
		b.face_point(a.global_position)
		elapsed += get_process_delta_time()
		await get_tree().process_frame
	a.global_position = target_a
	b.global_position = target_b
	a.face_point(b.global_position)
	b.face_point(a.global_position)


func _play_beat(beat: ClashBeat, initiator: Fighter, responder: Fighter,
		contact: Vector2, axis: Vector2) -> void:
	initiator.play_animation(beat.initiator_key, true)
	responder.play_animation(beat.responder_key, true)

	# Keep the pair locked to the contact line at this beat's separation, so the
	# two animations stay in physical contact rather than drifting apart.
	_place_pair(initiator, responder, contact, axis, beat.separation)
	initiator.face_point(responder.global_position)
	responder.face_point(initiator.global_position)

	if beat.is_impact:
		beat_impact.emit(contact, beat.camera_shake)
		_spawn_impact(contact)
		_shake(beat.camera_shake)
		if beat.sfx != null:
			_play_sfx(beat.sfx, contact)
		if beat.hit_stop > 0.0:
			HitStop.freeze(beat.hit_stop, 0.0)

	await get_tree().create_timer(beat.duration).timeout


func _finish(winner: Fighter, loser: Fighter, contact: Vector2, axis: Vector2) -> void:
	winner.play_animation(AnimKeys.CLASH_WIN, true)
	loser.play_animation(AnimKeys.CLASH_LOSE, true)
	beat_impact.emit(contact, choreography.finish_camera_shake)
	_spawn_impact(contact)
	_shake(choreography.finish_camera_shake)
	HitStop.freeze(choreography.finish_hit_stop, 0.0)
	await get_tree().create_timer(choreography.knockback_hold).timeout

	# Loser is driven backwards along the contact line.
	var away: Vector2 = axis if loser.arena_position().dot(axis) > winner.arena_position().dot(axis) else -axis
	loser.set_clash_locked(false)
	winner.set_clash_locked(false)
	loser.launch_knockback(away)
	winner.state_machine.transition_to("idle")
	_focus(contact, false)


func _place_pair(a: Fighter, b: Fighter, contact: Vector2, axis: Vector2, separation: float) -> void:
	var half := separation * 0.5
	a.global_position = _arena_to_screen(a, _screen_to_arena(a, contact) - axis * half)
	b.global_position = _arena_to_screen(b, _screen_to_arena(b, contact) + axis * half)


func _screen_to_arena(f: Fighter, p: Vector2) -> Vector2:
	return Vector2(p.x, p.y / maxf(f.perspective_y_scale, 0.001))


func _arena_to_screen(f: Fighter, p: Vector2) -> Vector2:
	return Vector2(p.x, p.y * f.perspective_y_scale)


func _spawn_impact(at: Vector2) -> void:
	if impact_fx_scene == null:
		return
	var fx := impact_fx_scene.instantiate()
	get_tree().current_scene.add_child(fx)
	(fx as Node2D).global_position = at


## Push the camera in at contact and release it once the clash resolves.
func _focus(point: Vector2, engaged: bool) -> void:
	if _camera == null:
		return
	if engaged and _camera.has_method("focus_on"):
		_camera.call("focus_on", point, clash_zoom, 1.0)
	elif not engaged and _camera.has_method("release_focus"):
		_camera.call("release_focus")


func _shake(strength: float) -> void:
	if _camera != null and _camera.has_method("shake"):
		_camera.call("shake", strength)


func _play_sfx(stream: AudioStream, at: Vector2) -> void:
	var player := AudioStreamPlayer2D.new()
	player.stream = stream
	player.global_position = at
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)


func is_running() -> bool:
	return _running


func _label(f: Fighter) -> String:
	if f.sprite_set != null and not f.sprite_set.display_name.is_empty():
		return f.sprite_set.display_name
	return str(f.name)

class_name Stage
extends Node2D
## Wires the two fighters to each other and to the camera, and holds the
## stage's own bounds.  One stage scene, any two characters.

@export var left_character := "Naruto"
@export var right_character := "Sasuke"
@export var stage_left := 40.0
@export var stage_right := 1560.0
@export var ground_y := 300.0
@export var show_debug := true
@export var screen_edge_margin := 26.0
@export var push_width := 34.0      ## fighters' pushbox width
@export var push_height := 58.0
@export var clash_width := 42.0     ## how close a head-on sprint has to get
## A sprint clash is a one-off moment, not a move: it can happen a single
## time per match.  reset_clash() re-arms it when a new match starts.
@export var clash_once_per_match := true
## Attack trade: matching attacks meeting cancel each other out.  Unlike the
## sprint clash this has no limit - it repeats for as long as the two keep
## throwing the same move at each other.
@export var rapid_clash_enabled := true
## The clash is a rhythm contest.  Each beat both players have to hit the
## attack button inside the window; the beat then shortens, so an exchange
## gets harder the longer it runs and someone eventually slips.
@export var beat_start := 26        ## ticks in the first beat
@export var beat_min := 13          ## it never gets tighter than this
@export var beat_step := 2          ## ticks removed per exchange
@export var beat_open := 0.40       ## pressing before this fraction is early

const FIGHTER := preload("res://Scenes/Fighter.tscn")
const HIT_SPARK := preload("res://Scripts/HitSpark.gd")
const RAPID_SPARK := preload("res://Scripts/RapidClashSpark.gd")
const CLASH_BURST := preload("res://Scripts/ClashBurst.gd")

var p1: Fighter
var p2: Fighter
var _cam: FightCamera
var _debug: Label
var _hud: Hud
var _hitstop := 0
var _clash_tremble := 0
var _clash_spent := false
var _rapid_streak := 0
var _rapid_cool := 0
var _beat_on := false   ## a rapid clash is running
var _beat_len := 0
var _beat_tick := 0
var _hit_beat := {1: false, 2: false}
var _missed_beat := {1: false, 2: false}

signal clashed(at: Vector2)
signal rapid_clashed(at: Vector2, streak: int)
signal rapid_clash_broken(winner: Fighter)


func _ready() -> void:
	p1 = _spawn(left_character, "p1", Vector2(620.0, ground_y), 1)
	p2 = _spawn(right_character, "p2", Vector2(820.0, ground_y), -1)
	p1.opponent = p2
	p2.opponent = p1
	p1.clash_broke.connect(_on_clash_broke)

	_cam = $Camera
	_cam.stage_left = stage_left
	_cam.stage_right = stage_right
	_cam.ground_y = ground_y
	_cam.fighters = [p1.get_path(), p2.get_path()]
	_cam._ready()

	_debug = $UI/Debug
	_debug.visible = show_debug
	_hud = $UI/Hud
	_hud.bind(p1, p2)


func _spawn(character: String, prefix: String, pos: Vector2, face: int) -> Fighter:
	var f: Fighter = FIGHTER.instantiate()
	f.character_name = character
	f.input_prefix = prefix
	f.start_facing = face
	f.position = pos
	add_child(f)
	return f


func _physics_process(_delta: float) -> void:
	# Fighters stay inside the stage and inside what the camera shows, so the
	# pair can never drift apart far enough to lose one of them off-screen.
	var view := _cam.view_bounds() if _cam else Vector2(stage_left, stage_right)
	var lo := maxf(stage_left, view.x + screen_edge_margin)
	var hi := minf(stage_right, view.y - screen_edge_margin)
	if hi < lo:
		lo = stage_left
		hi = stage_right
	if _beat_on:
		_tick_rapid_beat()
	elif not _resolve_rapid_clash():
		_resolve_hits()
	# The two clash systems never overlap: while a rapid clash is running the
	# sprint clash is not evaluated at all.
	if _beat_on or not _resolve_clash():
		_resolve_pushboxes(lo, hi)
	if _clash_tremble > 0:
		_clash_tremble -= 1
		if _cam and _clash_tremble % 4 == 0:
			_cam.shake(1.1, 0.09)
	for f in [p1, p2]:
		if f:
			f.global_position.x = clampf(f.global_position.x, lo, hi)
	if _debug and _debug.visible:
		_debug.text = "%s  %s hp=%d gd=%d  |  %s  %s hp=%d gd=%d" % [
			p1.character_name, p1.state_name(), p1.health, int(p1.guard_meter),
			p2.character_name, p2.state_name(), p2.health, int(p2.guard_meter)]


func _resolve_rapid_clash() -> bool:
	## Both swinging the same move, both in range: the attacks cancel out.
	## Nobody is hurt, both are nudged back, and both can swing again almost
	## at once - so a pair mashing the same button keep clashing.
	if _rapid_cool > 0:
		_rapid_cool -= 1
	if not rapid_clash_enabled or p1 == null or p2 == null:
		return false
	if p1.attack_id == "" or p1.attack_id != p2.attack_id:
		return false
	# Both have to be mid-attack, but NOT both active on the same tick: the
	# two characters have different startups, so the faster move would always
	# land first and knock the other out of his swing before they could meet.
	# It is a clash when either blade reaches while the other is still
	# committed to the same move.
	if p1.state != Fighter.S.ATTACK or p2.state != Fighter.S.ATTACK:
		return false
	if p1.hit_consumed or p2.hit_consumed:
		return false
	var h1 := p1.active_hitbox()
	var h2 := p2.active_hitbox()
	var reaches: bool = (h1.size != Vector2.ZERO
			and (h1.intersects(p2.hurtbox()) or (h2.size != Vector2.ZERO and h1.intersects(h2))))
	if not reaches:
		reaches = h2.size != Vector2.ZERO and h2.intersects(p1.hurtbox())
	if not reaches:
		return false

	_rapid_streak = 1
	_beat_on = true
	_beat_len = beat_start
	_beat_tick = 0
	_hit_beat = {1: false, 2: false}
	_missed_beat = {1: false, 2: false}
	var toward := signf(p2.global_position.x - p1.global_position.x)
	if is_zero_approx(toward):
		toward = 1.0
	p1.enter_rapid_clash(-toward, _beat_len)
	p2.enter_rapid_clash(toward, _beat_len)
	_mark_rapid_beat()
	return true


func _tick_rapid_beat() -> void:
	## One exchange of the lock.  Each player has to press attack inside the
	## window; pressing early counts against them just as missing does.
	_beat_tick += 1
	var opens := int(float(_beat_len) * beat_open)
	for who in [1, 2]:
		var f: Fighter = p1 if who == 1 else p2
		if f.rapid_press:
			f.rapid_press = false
			if _beat_tick >= opens:
				_hit_beat[who] = true
			else:
				_missed_beat[who] = true
	if _beat_tick < _beat_len:
		return

	var p1_kept: bool = _hit_beat[1] and not _missed_beat[1]
	var p2_kept: bool = _hit_beat[2] and not _missed_beat[2]
	if p1_kept and p2_kept:
		# Both held the rhythm: clash again, a little faster this time.
		_rapid_streak += 1
		_beat_len = maxi(beat_min, _beat_len - beat_step)
		_beat_tick = 0
		_hit_beat = {1: false, 2: false}
		_missed_beat = {1: false, 2: false}
		var toward2 := signf(p2.global_position.x - p1.global_position.x)
		if is_zero_approx(toward2):
			toward2 = 1.0
		p1.rapid_beat_again(-toward2, _beat_len)
		p2.rapid_beat_again(toward2, _beat_len)
		_mark_rapid_beat()
		return

	_beat_on = false
	_rapid_cool = 40
	if p1_kept == p2_kept:
		# Neither of them kept it: the lock just breaks, nobody punished.
		p1.rapid_win()
		p2.rapid_win()
		rapid_clash_broken.emit(null)
		return
	var winner: Fighter = p1 if p1_kept else p2
	var loser: Fighter = p2 if p1_kept else p1
	winner.rapid_win()
	loser.rapid_lose()
	if _cam:
		_cam.shake(4.0, 0.2)
	if _hud:
		_hud.note_rapid_won(winner.character_name)
	rapid_clash_broken.emit(winner)


func _mark_rapid_beat() -> void:
	## The marker for one exchange: it reads louder the longer the run goes.
	var step: float = minf(float(_rapid_streak), 6.0) / 6.0
	var mid := Vector2((p1.global_position.x + p2.global_position.x) * 0.5,
		(p1.global_position.y + p2.global_position.y) * 0.5 - 34.0)
	var spark := RAPID_SPARK.new()
	spark.global_position = mid
	spark.z_index = 21
	add_child(spark)
	spark.setup(0.4 + 0.6 * step, _rapid_streak)
	if _cam:
		# A sharp kick that alternates side to side, so a run of exchanges
		# rocks the frame.  The sprint clash's long tremble is not used.
		var side := 1.0 if _rapid_streak % 2 == 0 else -1.0
		_cam.kick(Vector2(side, -0.25), 3.0 + 5.0 * step)
	if _hud:
		_hud.note_rapid(_rapid_streak)
	rapid_clashed.emit(mid, _rapid_streak)


func beat_active() -> bool:
	return _beat_on


func beat_tick() -> int:
	return _beat_tick


func beat_len() -> int:
	return _beat_len


func beat_opens_at() -> int:
	return int(float(_beat_len) * beat_open)


func rapid_streak() -> int:
	return _rapid_streak


func _resolve_hits() -> void:
	## One pass per physics tick: an active hitbox against the other fighter's
	## hurtbox.  Each attack can only connect once.
	for pair in [[p1, p2, "left"], [p2, p1, "right"]]:
		var attacker: Fighter = pair[0]
		var defender: Fighter = pair[1]
		if attacker == null or defender == null:
			continue
		var hb := attacker.active_hitbox()
		if hb.size == Vector2.ZERO:
			continue
		if not hb.intersects(defender.hurtbox()):
			continue
		attacker.hit_consumed = true
		var res := defender.receive_hit(attacker, attacker.attack_data)
		attacker.hitstop = int(round(float(attacker.attack_data.get("hitstop", 3))
			* attacker.hitstop_scale * attacker.attacker_hitstop_scale))
		var centre := hb.intersection(defender.hurtbox()).get_center()
		_spawn_spark(centre, res)
		if _cam:
			if res["knockdown"] or res["broke_guard"]:
				_cam.shake(5.0, 0.22)
			elif res["blocked"]:
				_cam.shake(1.2, 0.10)
			else:
				_cam.shake(2.6, 0.14)
		if _hud and not res["blocked"]:
			_hud.note_combo(pair[2], defender.combo_hits)


func _spawn_spark(at: Vector2, res: Dictionary) -> void:
	var spark := HIT_SPARK.new()
	spark.global_position = at
	spark.z_index = 20
	add_child(spark)
	var strength := 0.35
	if res["knockdown"] or res["broke_guard"] or res["launched"]:
		strength = 1.0
	elif not res["blocked"]:
		strength = 0.6
	spark.setup(strength, res["blocked"])


func _resolve_clash() -> bool:
	## Both fighters sprinting straight into each other: they brace, the
	## impact throws them apart, and neither one simply walks through.
	if p1 == null or p2 == null:
		return false
	if clash_once_per_match and _clash_spent:
		return false
	if absf(p1.global_position.y - p2.global_position.y) >= push_height:
		return false
	var gap := p2.global_position.x - p1.global_position.x
	if absf(gap) > clash_width:
		return false
	var toward := signf(gap)            # from p1 towards p2
	if is_zero_approx(toward):
		return false
	# Each has to be sprinting at the other - a walk-in or a one-sided run
	# is just a shove, handled by the pushboxes.
	if p1.sprint_dir() != toward or p2.sprint_dir() != -toward:
		return false
	if not (p1.can_clash() and p2.can_clash()):
		return false

	var mid := Vector2((p1.global_position.x + p2.global_position.x) * 0.5,
		(p1.global_position.y + p2.global_position.y) * 0.5 - 30.0)
	p1.enter_clash(-toward)
	p2.enter_clash(toward)
	_clash_spent = true
	var hold := float(p1.clash_freeze) / 60.0
	var burst := CLASH_BURST.new()
	burst.global_position = mid
	burst.z_index = 21
	add_child(burst)
	burst.setup(hold)
	_clash_tremble = p1.clash_freeze
	if _cam:
		_cam.shake(7.0, 0.34)
	clashed.emit(mid)
	return true


func _on_clash_broke(_dir: float) -> void:
	## The lock snaps: mark the break with its own burst and a hard shake,
	## so the two are thrown apart on a beat rather than drifting out of it.
	var mid := Vector2((p1.global_position.x + p2.global_position.x) * 0.5,
		(p1.global_position.y + p2.global_position.y) * 0.5 - 30.0)
	var burst := CLASH_BURST.new()
	burst.global_position = mid
	burst.z_index = 21
	add_child(burst)
	burst.setup(0.0)
	_clash_tremble = 0
	if _cam:
		_cam.shake(9.0, 0.3)


func reset_clash() -> void:
	## Called when a new match starts, so the one clash is available again.
	_clash_spent = false
	if p1:
		p1.clash_lock = 0
	if p2:
		p2.clash_lock = 0


func has_clashed() -> bool:
	return _clash_spent


func _resolve_pushboxes(lo: float, hi: float) -> void:
	## Fighters have bodies: they shove each other instead of overlapping.
	## Characters at clearly different heights pass by, as in any 2D fighter.
	if p1 == null or p2 == null:
		return
	if absf(p1.global_position.y - p2.global_position.y) >= push_height:
		return
	var gap := p2.global_position.x - p1.global_position.x
	var overlap := push_width - absf(gap)
	if overlap <= 0.0:
		return
	var dir := 1.0 if gap >= 0.0 else -1.0
	var p1_pinned := p1.global_position.x <= lo + 0.5 or p1.global_position.x >= hi - 0.5
	var p2_pinned := p2.global_position.x <= lo + 0.5 or p2.global_position.x >= hi - 0.5
	if p1_pinned and not p2_pinned:
		p2.global_position.x += dir * overlap
	elif p2_pinned and not p1_pinned:
		p1.global_position.x -= dir * overlap
	else:
		p1.global_position.x -= dir * overlap * 0.5
		p2.global_position.x += dir * overlap * 0.5


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_F1:
		_debug.visible = not _debug.visible

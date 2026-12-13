class_name Fighter
extends CharacterBody2D
## Data-driven fighter body and state machine.
##
## Everything a character can do comes from its own character.json, so two
## fighters never share a moveset by accident and a third can be added without
## touching this script.

signal clash_broke(dir: float)
signal state_changed(new_state: String)
signal took_hit(damage: int, blocked: bool)
signal attack_started(attack_id: String)

enum S { IDLE, WALK, RUN, JUMP, FALL, LAND, DASH, AIR_DASH, GUARD, ATTACK, HURT, KNOCKDOWN, GUARD_BREAK, CLASH }

const STATE_ANIM := {
	S.IDLE: "idle", S.WALK: "walk", S.RUN: "run",
	S.JUMP: "jump_rise", S.FALL: "jump_fall", S.LAND: "land",
	S.DASH: "dash", S.AIR_DASH: "air_dash", S.GUARD: "guard",
	S.CLASH: "guard",
}

@export var character_name: String = "Naruto"
@export var input_prefix: String = "p1"
@export var start_facing: int = 1
## MOVEMENT: always turn the way you move.  OPPONENT: always square up to the
## other fighter.  HYBRID: turn the way you move, and square up once you stop.
@export_enum("MOVEMENT", "OPPONENT", "HYBRID") var facing_mode: int = 2

var lib: CharacterLibrary
var state: int = S.IDLE
var facing: int = 1
var opponent: Fighter = null

# movement tuning (from character.json)
var walk_speed := 90.0
var run_speed := 190.0
var accel := 1400.0
var decel := 2000.0
var air_accel := 700.0
var gravity := 1500.0
var max_fall := 620.0
var jump_velocity := -470.0
var double_jump_velocity := -420.0
var max_air_jumps := 1
var dash_speed := 420.0
var dash_time := 0.18
var air_dash_speed := 400.0
var air_dash_time := 0.16
var max_air_dashes := 1
var run_hold := 0.18

# combat
var max_health := 1000
var health := 1000
var max_guard := 100.0
var guard_meter := 100.0
var guard_regen := 14.0            ## guard points regained per second
var counter_window := 12           ## ticks after a block in which a counter fires
var hitstop_scale := 1.0           ## freeze on the fighter being hit
var attacker_hitstop_scale := 0.5  ## shorter freeze for the one landing it

var attacks: Dictionary = {}
var attack_id := ""
var attack_data: Dictionary = {}
var attack_tick := 0
var attack_total := 0
var hit_consumed := false
var hitstop := 0
## Sprint clash: two fighters sprinting into each other brace and bounce off.
## The brace pose is the character's own guard animation.
var clash_push := 430.0            ## how hard each fighter is thrown back
var clash_lift := 250.0            ## and how far up, so the break is an arc
var clash_recoil := 26             ## ticks of recoil before they can act
var clash_freeze := 110            ## ticks locked still before breaking apart
var clash_lock := 0                ## cooldown so one run-in clashes once
var _clash_dir := 0.0              ## which way this fighter gets thrown
var state_ticks := 0
var combo_hits := 0                ## hits taken in the current combo

var _sprite: AnimatedSprite2D
var _air_jumps := 0
var _air_dashes := 0
var _timer := 0.0
var _hold_time := 0.0
var _dash_dir := 1
var _was_on_floor := true
var _current_anim := ""
var _since_block := 999
var _launched := false
var _buffered_attack := 0          ## ticks left on a buffered attack press
var _buffered_special := 0         ## ticks left on a buffered special press
var _fx: AnimatedSprite2D = null   ## the move's own effect from the sheet
var _holds: PackedInt32Array = []  ## tick each attack frame ends on, when the
                                   ## move sets its own per-frame timing

## --- transformations -------------------------------------------------------
## A form is a timed mode the fighter enters with a move off its own sheet.
## While it lasts the fighter hits harder, moves faster, and some specials are
## swapped for the ones that only exist in that form.  Everything is read from
## character.json, so a fighter whose sheet has no transformation simply has
## no forms and nothing changes.
signal form_changed(form: String)
var forms: Dictionary = {}         ## id -> the form's entry from character.json
var form := ""                     ## "" is the fighter's base form
var form_ticks := 0                ## physics ticks left in the current form
var damage_scale := 1.0            ## the current form's damage multiplier
var _base_run := 0.0
var _base_walk := 0.0


func _ready() -> void:
	_sprite = $Sprite
	facing = start_facing
	lib = CharacterLibrary.load_character(character_name)
	if lib.sprite_frames:
		_sprite.sprite_frames = lib.sprite_frames
	_load_tuning()
	# Sheets are drawn at different sizes.  A fighter can say how much to
	# scale its own art so it stands the right height next to the others;
	# the scale is uniform, so nothing is stretched out of proportion.
	var sc := float(lib.config.get("sprite_scale", 1.0))
	if not is_equal_approx(sc, 1.0):
		_sprite.scale = Vector2(sc, sc)
	attacks = lib.config.get("attacks", {})
	forms = lib.config.get("forms", {})
	_base_walk = walk_speed
	_base_run = run_speed
	health = max_health
	guard_meter = max_guard
	_set_state(S.IDLE, true)


func _load_tuning() -> void:
	walk_speed = lib.move_cfg("walk_speed", walk_speed)
	run_speed = lib.move_cfg("run_speed", run_speed)
	accel = lib.move_cfg("accel", accel)
	decel = lib.move_cfg("decel", decel)
	air_accel = lib.move_cfg("air_accel", air_accel)
	gravity = lib.move_cfg("gravity", gravity)
	max_fall = lib.move_cfg("max_fall", max_fall)
	jump_velocity = lib.move_cfg("jump_velocity", jump_velocity)
	double_jump_velocity = lib.move_cfg("double_jump_velocity", double_jump_velocity)
	max_air_jumps = int(lib.move_cfg("max_air_jumps", max_air_jumps))
	dash_speed = lib.move_cfg("dash_speed", dash_speed)
	dash_time = lib.move_cfg("dash_time", dash_time)
	air_dash_speed = lib.move_cfg("air_dash_speed", air_dash_speed)
	air_dash_time = lib.move_cfg("air_dash_time", air_dash_time)
	max_air_dashes = int(lib.move_cfg("max_air_dashes", max_air_dashes))
	run_hold = lib.move_cfg("run_hold", run_hold)
	var c: Dictionary = lib.config.get("combat", {})
	max_health = int(c.get("health", max_health))
	max_guard = float(c.get("guard", max_guard))
	guard_regen = float(c.get("guard_regen", guard_regen))
	counter_window = int(c.get("counter_window", counter_window))
	hitstop_scale = float(c.get("hitstop_scale", hitstop_scale))
	attacker_hitstop_scale = float(c.get("attacker_hitstop_scale", attacker_hitstop_scale))


# --------------------------------------------------------------------- input
func _axis() -> float:
	return Input.get_axis("%s_left" % input_prefix, "%s_right" % input_prefix)

func _pressed(action: String) -> bool:
	return Input.is_action_just_pressed("%s_%s" % [input_prefix, action])

func _held(action: String) -> bool:
	return Input.is_action_pressed("%s_%s" % [input_prefix, action])


# ------------------------------------------------------------------- physics
func _physics_process(delta: float) -> void:
	if _pressed("attack"):
		_buffered_attack = 12
	if _pressed("special"):
		_buffered_special = 12

	if hitstop > 0:
		# Freeze during hit-stop: the input buffer and the counter window do not
		# tick away while the game is held still.
		# Freeze in place: skip movement and gravity for these ticks, but keep
		# the velocity the hit imparted so a launcher still launches afterwards.
		hitstop -= 1
		_sprite.speed_scale = 0.0
		return

	_since_block += 1
	if _buffered_attack > 0:
		_buffered_attack -= 1
	if _buffered_special > 0:
		_buffered_special -= 1
	if clash_lock > 0:
		clash_lock -= 1
	if form_ticks > 0:
		form_ticks -= 1
		if form_ticks == 0:
			enter_form("")
	if _sprite.speed_scale == 0.0:
		_restore_speed()

	state_ticks += 1
	_update_facing()
	if state != S.GUARD and guard_meter < max_guard:
		guard_meter = minf(max_guard, guard_meter + guard_regen * delta)

	match state:
		S.DASH, S.AIR_DASH:
			_tick_dash(delta)
		S.LAND:
			_tick_land(delta)
		S.GUARD:
			_tick_guard(delta)
		S.ATTACK:
			_tick_attack(delta)
		S.HURT, S.GUARD_BREAK:
			_tick_hurt(delta)
		S.KNOCKDOWN:
			_tick_knockdown(delta)
		S.CLASH:
			_tick_clash(delta)
		_:
			_tick_free(delta)

	if state != S.DASH:
		velocity.y = minf(velocity.y + gravity * delta, max_fall)
	move_and_slide()

	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor:
		_land()
	elif not on_floor and _was_on_floor and state in [S.IDLE, S.WALK, S.RUN]:
		_set_state(S.FALL)
	_was_on_floor = on_floor


func _tick_free(delta: float) -> void:
	var dir := _axis()
	var on_floor := is_on_floor()

	if _buffered_special > 0:
		_buffered_special = 0
		var sp := _pick_special(dir)
		if sp != "" and start_attack(sp):
			return

	if _buffered_attack > 0:
		_buffered_attack = 0
		if _try_attack(dir, on_floor):
			return

	if _held("guard") and on_floor:
		_set_state(S.GUARD)
		velocity.x = 0.0
		return

	if _pressed("dash"):
		_start_dash(dir)
		return

	if _pressed("jump"):
		if on_floor:
			velocity.y = jump_velocity
			_air_jumps = 0
			_air_dashes = 0
			_set_state(S.JUMP)
		elif _air_jumps < max_air_jumps:
			_air_jumps += 1
			velocity.y = double_jump_velocity
			_set_state(S.JUMP, true)
		return

	if is_zero_approx(dir):
		_hold_time = 0.0
		velocity.x = move_toward(velocity.x, 0.0, decel * delta)
	else:
		_hold_time += delta
		var target := walk_speed if _hold_time < run_hold else run_speed
		var a := accel if on_floor else air_accel
		velocity.x = move_toward(velocity.x, dir * target, a * delta)

	if not on_floor:
		_set_state(S.JUMP if velocity.y < 0.0 else S.FALL)
	elif is_zero_approx(dir) and absf(velocity.x) < 8.0:
		_set_state(S.IDLE)
	elif _hold_time >= run_hold and lib.has_state("run"):
		_set_state(S.RUN)
	else:
		_set_state(S.WALK if lib.has_state("walk") else S.RUN)


# -------------------------------------------------------------------- attacks
func _try_attack(dir: float, on_floor: bool) -> bool:
	var want := _pick_attack(dir, on_floor)
	if want == "":
		return false
	return start_attack(want)


func _pick_attack(dir: float, on_floor: bool) -> String:
	## No separate heavy button: direction + attack selects the strong variants.
	if not on_floor:
		if _held("down") and attacks.has("strong_air"):
			return "strong_air"
		return "air_attack" if attacks.has("air_attack") else ""
	if _held("up") and attacks.has("strong_up"):
		return "strong_up"
	if _held("down") and attacks.has("strong_down"):
		return "strong_down"
	if not is_zero_approx(dir):
		var forward := int(signf(dir)) == facing
		if forward and attacks.has("strong_forward"):
			return "strong_forward"
		if not forward and attacks.has("strong_back"):
			return "strong_back"
		if attacks.has("strong"):
			return "strong"
	return "light1" if attacks.has("light1") else ""


func start_attack(id: String) -> bool:
	if not attacks.has(id):
		return false
	var data: Dictionary = attacks[id]
	var anim: String = data.get("anim", id)
	if not lib.has_state(anim):
		push_warning("%s: attack '%s' has no animation '%s'" % [character_name, id, anim])
		return false
	attack_id = id
	attack_data = data
	attack_tick = 0
	attack_total = int(data.get("startup", 4)) + int(data.get("active", 3)) + int(data.get("recovery", 10))
	hit_consumed = false
	state = S.ATTACK
	state_ticks = 0
	_current_anim = anim
	_sprite.play(anim)
	_apply_offset(anim)
	# A move whose phases need different speeds - a slow charge, a quick thrust -
	# lists a tick count per frame instead of being stretched evenly.
	_holds = PackedInt32Array()
	var holds: Array = data.get("holds", [])
	if holds.size() > 0:
		var at := 0
		for h in holds:
			at += int(h)
			_holds.append(at)
		attack_total = at
		_sprite.speed_scale = 1.0
		_sprite.pause()
		_sprite.frame = 0
	else:
		_fit_animation_to(anim, attack_total)
	var adv := float(data.get("advance", 0.0))
	velocity.x = facing * adv
	if not is_on_floor():
		velocity.y = minf(velocity.y, float(data.get("air_rise", velocity.y)))
	attack_started.emit(id)
	state_changed.emit(anim)
	return true


func _tick_attack(delta: float) -> void:
	attack_tick += 1
	if not _holds.is_empty():
		var f := 0
		while f < _holds.size() - 1 and attack_tick >= _holds[f]:
			f += 1
		_sprite.frame = f
	if hit_consumed and attack_tick < attack_total:
		# Landing a hit cancels the tail of the recovery, so a connected combo
		# flows instead of pausing between every hit.
		var startup := int(attack_data.get("startup", 4))
		var active := int(attack_data.get("active", 3))
		var cancel_at := startup + active + int(attack_data.get("hit_recovery", 4))
		if attack_tick >= cancel_at:
			attack_total = attack_tick
	# "drive" holds the move to a speed per phase, so a charge-in actually
	# covers ground while its run frames play instead of coasting to a stop.
	var driven := false
	for step in attack_data.get("drive", []):
		if attack_tick >= int(step[0]):
			velocity.x = facing * float(step[1])
			driven = true
	if is_on_floor() and not driven:
		velocity.x = move_toward(velocity.x, 0.0, decel * 0.7 * delta)

	if _fx == null and attack_data.has("fx") \
			and attack_tick >= int(attack_data.get("fx_from", 0)):
		_spawn_fx(attack_data)
	if _fx != null:
		# The sphere is carried in a hand that moves a long way between the
		# charge, the run and the thrust, so it follows the hand.
		for step in attack_data.get("fx_track", []):
			if attack_tick >= int(step[0]):
				_fx.position = Vector2(facing * float(step[1]), float(step[2]))
		if attack_data.has("fx_until") and attack_tick >= int(attack_data["fx_until"]):
			_clear_fx()

	# Landing a hit also lets you leave the ground, so a launcher carries
	# straight into an air combo instead of ending the exchange.
	if hit_consumed and is_on_floor() and _pressed("jump") \
			and bool(attack_data.get("jump_cancel", true)):
		_restore_speed()
		attack_id = ""
		attack_data = {}
		velocity.y = jump_velocity
		_air_jumps = 0
		_air_dashes = 0
		_set_state(S.JUMP, true)
		return

	# A landed attack cancels into the special, which outranks every normal.
	if hit_consumed and _buffered_special > 0:
		var sp := _pick_special(_axis())
		if sp != "" and sp != attack_id \
				and _cancel_level(sp) > _cancel_level(attack_id):
			_buffered_special = 0
			start_attack(sp)
			return

	var chain_from := int(attack_data.get("startup", 4))
	if _buffered_attack > 0 and attack_tick >= chain_from:
		var next := _next_attack()
		if next != "":
			_buffered_attack = 0
			start_attack(next)
			return

	if attack_tick >= attack_total:
		_end_attack()


func enter_form(id: String) -> void:
	## Switch to a form off this fighter's own sheet, or back to base with "".
	## Only the numbers change here - the look comes from the transformation
	## animation the move itself plays, which is the artist's own art.
	if id != "" and not forms.has(id):
		push_warning("%s: no form '%s' in character.json" % [character_name, id])
		return
	form = id
	if id == "":
		form_ticks = 0
		damage_scale = 1.0
		walk_speed = _base_walk
		run_speed = _base_run
	else:
		var f: Dictionary = forms[id]
		form_ticks = int(f.get("duration", 600))
		damage_scale = float(f.get("damage_scale", 1.0))
		var sp := float(f.get("speed_scale", 1.0))
		walk_speed = _base_walk * sp
		run_speed = _base_run * sp
	form_changed.emit(form)


func _form_allows(id: String) -> bool:
	## A move can be limited to one form ("requires_form": "kyuubi"), or to the
	## base form ("requires_form": "").  Absent, it is available in every form.
	var data: Dictionary = attacks[id]
	if not data.has("requires_form"):
		return true
	var need = data["requires_form"]
	if need is Array:
		return form in need
	return form == String(need)


func _pick_special(dir: float = 0.0) -> String:
	## The character's specials, as marked in character.json.  Nothing is
	## hardcoded here, so a new fighter only needs the data.  A direction held
	## with the button picks that variant - the same direction-plus-button rule
	## the strong attacks already use, so no new button is needed, and a
	## character simply has fewer specials if its sheet has fewer moves.
	## Guard held with the button is the transformation - no extra key, the
	## same two buttons the pad already has.
	if _held("guard"):
		for id in attacks:
			if String(attacks[id].get("input", "")) == "transform" \
					and _form_allows(id):
				return id
		return ""
	## Facing follows the stick, so "back" never reads as back - the air is
	## the extra slot instead, the way the air normals already work.
	if not is_on_floor():
		for id in attacks:
			if String(attacks[id].get("input", "")) == "special_air" \
					and _form_allows(id):
				return id
	var want := ""
	if _held("up"):
		want = "special_up"
	elif _held("down"):
		want = "special_down"
	elif not is_zero_approx(dir):
		want = "special_forward" if int(signf(dir)) == facing else "special_back"
	if want != "":
		for id in attacks:
			if String(attacks[id].get("input", "")) == want and _form_allows(id):
				return id
	for id in attacks:
		if String(attacks[id].get("input", "")) == "special" and _form_allows(id):
			return id
	return ""


func _spawn_fx(data: Dictionary) -> void:
	## The effect comes off the same sheet as the move - the sphere drawn on
	## the Rasengan's own FX row - not from anything invented here.
	_clear_fx()
	var anim := String(data.get("fx", ""))
	if anim == "" or not lib.has_state(anim):
		return
	_fx = AnimatedSprite2D.new()
	_fx.sprite_frames = lib.sprite_frames
	_fx.animation = anim
	_fx.z_index = 1
	var off: Array = data.get("fx_offset", [24, -40])
	_fx.position = Vector2(facing * float(off[0]), float(off[1]))
	add_child(_fx)
	_fx.play(anim)


func _clear_fx() -> void:
	if _fx != null and is_instance_valid(_fx):
		_fx.queue_free()
	_fx = null


func _cancel_level(id: String) -> int:
	## Attacks cancel upwards only: a light can become a strong, never the
	## other way round.  A character.json entry may set its own level.
	if attacks.has(id) and attacks[id].has("cancel_level"):
		return int(attacks[id]["cancel_level"])
	if id.begins_with("strong"):
		return 1
	return 0


func _next_attack() -> String:
	## What the attack button does while an attack is already running.
	## The string link always works.  Branching into a different, stronger
	## attack needs the current one to have connected, so whiffing does not
	## hand out free routes.
	if hit_consumed:
		var want := _pick_attack(_axis(), is_on_floor())
		if want != "" and want != attack_id \
				and _cancel_level(want) > _cancel_level(attack_id):
			return want
	var link := String(attack_data.get("chain", ""))
	if link != "" and attacks.has(link):
		return link
	return ""


func _end_attack() -> void:
	_clear_fx()
	if attack_data.has("enters_form"):
		enter_form(String(attack_data["enters_form"]))
	attack_id = ""
	attack_data = {}
	_holds = PackedInt32Array()
	_restore_speed()
	_set_state(S.IDLE if is_on_floor() else S.FALL, true)


func active_hitbox() -> Rect2:
	## Empty rect means nothing can connect this tick.
	if state != S.ATTACK or hit_consumed:
		return Rect2()
	var startup := int(attack_data.get("startup", 4))
	var active := int(attack_data.get("active", 3))
	if attack_tick < startup or attack_tick >= startup + active:
		return Rect2()
	var hb: Array = attack_data.get("hitbox", [40, -40, 44, 30])
	## A travelling move (a thrown shuriken, a sphere carried forward) moves its
	## hitbox with the effect: each step is [tick, cx, cy, w, h] and the last one
	## reached wins, exactly like "drive" and "fx_track".
	for step in attack_data.get("hitbox_track", []):
		if attack_tick >= int(step[0]):
			hb = [step[1], step[2], step[3], step[4]]
	var cx := global_position.x + facing * float(hb[0])
	var cy := global_position.y + float(hb[1])
	return Rect2(cx - float(hb[2]) * 0.5, cy - float(hb[3]) * 0.5, float(hb[2]), float(hb[3]))


func hurtbox() -> Rect2:
	var w := 30.0
	var h := 62.0
	if state == S.KNOCKDOWN:
		w = 60.0
		h = 26.0
	return Rect2(global_position.x - w * 0.5, global_position.y - h, w, h)


func is_blocking_against(attacker: Fighter) -> bool:
	if state != S.GUARD:
		return false
	var attacker_side := 1 if attacker.global_position.x >= global_position.x else -1
	return attacker_side == facing


# ---------------------------------------------------------------- taking hits
func receive_hit(attacker: Fighter, data: Dictionary) -> Dictionary:
	var blocked := is_blocking_against(attacker)
	var dmg := int(round(float(data.get("damage", 40)) * attacker.damage_scale))
	var dir := 1.0 if global_position.x >= attacker.global_position.x else -1.0
	var result := {"blocked": blocked, "damage": 0, "broke_guard": false,
		"knockdown": false, "launched": false}

	if blocked:
		var chip := int(round(dmg * float(data.get("chip", 0.12))))
		health = maxi(0, health - chip)
		guard_meter -= float(data.get("guard_damage", 18.0))
		velocity.x = dir * float(data.get("block_push", 120.0))
		result["damage"] = chip
		_since_block = 0
		if guard_meter <= 0.0:
			guard_meter = max_guard
			result["broke_guard"] = true
			_enter_guard_break()
		else:
			hitstop = int(round(float(data.get("hitstop", 3)) * hitstop_scale))
		took_hit.emit(chip, true)
		return result

	health = maxi(0, health - dmg)
	combo_hits += 1
	var kb: Array = data.get("knockback", [150, -60])
	velocity.x = dir * float(kb[0])
	velocity.y = float(kb[1])
	hitstop = int(round(float(data.get("hitstop", 3)) * hitstop_scale))
	result["damage"] = dmg

	var reaction: String = String(data.get("reaction", "light"))
	if reaction == "launch":
		# Sent into the air: tumble until the floor comes back, then go down.
		result["launched"] = true
		_launched = true
		_enter_hurt("heavy", int(data.get("hitstun", 30)))
	elif reaction == "knockdown" or health <= 0:
		result["knockdown"] = true
		_enter_knockdown()
	else:
		_launched = false
		_enter_hurt(reaction, int(data.get("hitstun", 16)))
	took_hit.emit(dmg, false)
	return result


func _enter_hurt(reaction: String, hitstun: int) -> void:
	_clear_fx()
	var anim := "hurt"
	match reaction:
		"heavy": anim = "hurt_heavy" if lib.has_state("hurt_heavy") else "hurt"
		"special": anim = "hurt_special" if lib.has_state("hurt_special") else "hurt"
		_: anim = "hurt"
	attack_id = ""
	state = S.HURT
	state_ticks = 0
	_timer = float(hitstun) / 60.0
	_current_anim = anim
	_sprite.play(anim)
	_apply_offset(anim)
	_fit_animation_to(anim, hitstun)
	state_changed.emit(anim)


func _enter_guard_break() -> void:
	var anim := "hurt_heavy3" if lib.has_state("hurt_heavy3") else "hurt"
	attack_id = ""
	state = S.GUARD_BREAK
	state_ticks = 0
	_timer = 0.55
	_current_anim = anim
	_sprite.play(anim)
	_apply_offset(anim)
	_fit_animation_to(anim, 33)
	state_changed.emit(anim)


func _enter_knockdown() -> void:
	_clear_fx()
	var anim := "knockdown" if lib.has_state("knockdown") else "hurt"
	attack_id = ""
	state = S.KNOCKDOWN
	state_ticks = 0
	_timer = float(lib.move_cfg("knockdown_time", 1.1))
	_current_anim = anim
	_sprite.play(anim)
	_apply_offset(anim)
	_fit_animation_to(anim, int(_timer * 60.0))
	state_changed.emit(anim)


func _tick_hurt(delta: float) -> void:
	if _launched and not is_on_floor():
		return          # stay in the tumble for the whole arc
	_timer -= delta
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, decel * 0.6 * delta)
	if _timer <= 0.0:
		combo_hits = 0
		_restore_speed()
		_set_state(S.IDLE if is_on_floor() else S.FALL, true)


func _tick_knockdown(delta: float) -> void:
	if is_on_floor():
		_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, decel * delta)
	if _timer <= 0.0 and is_on_floor():
		_launched = false
		combo_hits = 0
		_restore_speed()
		_set_state(S.IDLE, true)


# --------------------------------------------------------------- sprint clash
func sprint_dir() -> float:
	## Which way this fighter is sprinting, or 0 if it is not a sprint.
	## Only a committed run on the ground counts - walking in does nothing.
	if state != S.RUN or not is_on_floor():
		return 0.0
	if absf(velocity.x) < run_speed * 0.8:
		return 0.0
	return signf(velocity.x)


func can_clash() -> bool:
	return clash_lock == 0 and not is_busy() and state != S.CLASH


func enter_clash(push: float) -> void:
	## Brace on impact, then get thrown back.  The pose is the guard animation.
	var anim := "guard" if lib.has_state("guard") else "idle"
	attack_id = ""
	state = S.CLASH
	state_ticks = 0
	_hold_time = 0.0
	clash_lock = 40
	hitstop = clash_freeze
	_clash_dir = push
	# Dead still for the lock.  The throw is applied when it ends, not now,
	# so nothing drifts while the two are braced against each other.
	velocity = Vector2.ZERO
	facing = int(-push)             # square up to whoever you just ran into
	_sprite.flip_h = facing < 0
	_current_anim = anim
	_restore_speed()
	_sprite.play(anim)
	_apply_offset(anim)
	state_changed.emit(anim)


func _tick_clash(_delta: float) -> void:
	## The lock has ended: the impact throws this fighter back in an arc.
	## It is a recoil, not a hit - no damage, and they land on their feet.
	_launched = false
	velocity.x = _clash_dir * clash_push
	velocity.y = -clash_lift
	_restore_speed()
	_enter_hurt("heavy", clash_recoil)
	clash_broke.emit(_clash_dir)


# ------------------------------------------------------------------ defensive
func _tick_guard(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, decel * delta)
	guard_meter = maxf(0.0, guard_meter - 2.0 * delta)
	if _buffered_special > 0:
		# Guard plus the special button is the transformation, from a block too.
		_buffered_special = 0
		var sp := _pick_special(_axis())
		if sp != "" and start_attack(sp):
			return
	if _buffered_attack > 0 and _since_block <= counter_window:
		# Defensive counter: answer a block inside the counter window.
		_buffered_attack = 0
		var id := "counter" if attacks.has("counter") else "strong"
		if start_attack(id):
			return
	if not _held("guard"):
		_set_state(S.IDLE)


func _start_dash(dir: float) -> void:
	_dash_dir = int(signf(dir)) if not is_zero_approx(dir) else facing
	if is_on_floor():
		_timer = dash_time
		velocity.x = _dash_dir * dash_speed
		velocity.y = 0.0
		_set_state(S.DASH, true)
	elif _air_dashes < max_air_dashes:
		_air_dashes += 1
		_timer = air_dash_time
		velocity.x = _dash_dir * air_dash_speed
		velocity.y = 0.0
		_set_state(S.AIR_DASH, true)


func _tick_dash(delta: float) -> void:
	_timer -= delta
	velocity.x = _dash_dir * (dash_speed if state == S.DASH else air_dash_speed)
	if state == S.DASH:
		velocity.y = 0.0
	if _timer <= 0.0:
		velocity.x *= 0.35
		_set_state(S.IDLE if is_on_floor() else S.FALL)


func _tick_land(delta: float) -> void:
	_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, decel * delta)
	if _timer <= 0.0:
		_set_state(S.IDLE)


func _land() -> void:
	_air_jumps = 0
	_air_dashes = 0
	_hold_time = 0.0
	if state == S.HURT and _launched:
		_launched = false
		_enter_knockdown()
		return
	if state in [S.HURT, S.KNOCKDOWN, S.GUARD_BREAK, S.ATTACK]:
		return
	if lib.has_state("land"):
		_timer = lib.move_cfg("land_recovery", 0.10)
		_set_state(S.LAND, true)
	else:
		_set_state(S.IDLE)


# ------------------------------------------------------------------- visuals
func _restore_speed() -> void:
	_sprite.speed_scale = 1.0


func _fit_animation_to(anim: String, ticks: int) -> void:
	## Make the animation last exactly as long as its gameplay timing.
	var count := lib.sprite_frames.get_frame_count(anim)
	var fps := lib.sprite_frames.get_animation_speed(anim)
	if count <= 0 or fps <= 0.0 or ticks <= 0:
		return
	var natural := float(count) / fps
	var wanted := float(ticks) / 60.0
	_sprite.speed_scale = clampf(natural / wanted, 0.1, 8.0)


func _update_facing() -> void:
	if state in [S.ATTACK, S.HURT, S.KNOCKDOWN, S.GUARD_BREAK, S.CLASH]:
		_sprite.flip_h = facing < 0
		return
	var want := facing
	var dir := _axis()

	match facing_mode:
		0:
			if not is_zero_approx(dir):
				want = int(signf(dir))
			elif state in [S.DASH, S.AIR_DASH]:
				want = _dash_dir
		1:
			if opponent != null:
				want = 1 if opponent.global_position.x >= global_position.x else -1
		_:
			if state in [S.DASH, S.AIR_DASH]:
				want = _dash_dir
			elif not is_zero_approx(dir):
				want = int(signf(dir))
			elif state in [S.IDLE, S.GUARD, S.LAND] and opponent != null:
				want = 1 if opponent.global_position.x >= global_position.x else -1

	facing = want
	_sprite.flip_h = facing < 0


func _set_state(new_state: int, restart := false) -> void:
	if state == new_state and not restart:
		return
	state = new_state
	state_ticks = 0
	var anim: String = STATE_ANIM.get(new_state, "idle")
	if not lib.has_state(anim):
		anim = _fallback_for(new_state)
	if anim == "":
		return
	if anim != _current_anim or restart:
		_current_anim = anim
		_restore_speed()
		_sprite.play(anim)
		_apply_offset(anim)
	state_changed.emit(anim)


func _fallback_for(new_state: int) -> String:
	## Only ever falls back onto an animation the character really has.
	match new_state:
		S.WALK: return "run" if lib.has_state("run") else "idle"
		S.RUN: return "walk" if lib.has_state("walk") else "idle"
		S.JUMP, S.FALL: return "jump" if lib.has_state("jump") else "idle"
		S.LAND: return "idle"
		S.AIR_DASH: return "dash" if lib.has_state("dash") else "jump"
		_: return "idle"


func _apply_offset(anim: String) -> void:
	## Feet sit on this node's origin, whatever canvas the animation uses.
	var tex := lib.sprite_frames.get_frame_texture(anim, 0)
	if tex == null:
		return
	var size := tex.get_size()
	var below_floor: int = lib.ground_offsets.get(anim, 2)
	_sprite.centered = false
	_sprite.offset = Vector2(-size.x * 0.5, -(size.y - below_floor))


func sprite_frame() -> int:
	return _sprite.frame


func fx_active() -> bool:
	return _fx != null and is_instance_valid(_fx)


func state_name() -> String:
	return _current_anim


func is_busy() -> bool:
	return state in [S.ATTACK, S.HURT, S.KNOCKDOWN, S.GUARD_BREAK, S.CLASH]

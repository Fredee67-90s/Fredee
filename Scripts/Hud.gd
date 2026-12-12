class_name Hud
extends Control
## Health, guard and combo readout.  Drawn in code so it scales with the
## 640x360 design resolution.

var p1: Fighter
var p2: Fighter
var _combo := {"left": 0, "right": 0}
var _combo_timer := {"left": 0.0, "right": 0.0}
var _trade := 0
var _trade_timer := 0.0
var _won := ""
var _won_timer := 0.0

const BAR_W := 248.0
const BAR_H := 12.0
const GUARD_H := 4.0


func bind(a: Fighter, b: Fighter) -> void:
	p1 = a
	p2 = b


func note_combo(side: String, hits: int) -> void:
	if hits <= 1:
		_combo[side] = hits
	else:
		_combo[side] = hits
	_combo_timer[side] = 1.4


func note_rapid(streak: int) -> void:
	_trade = streak
	_trade_timer = 0.9


func note_rapid_won(name: String) -> void:
	_won = name
	_won_timer = 1.1


func _process(delta: float) -> void:
	if _won_timer > 0.0:
		_won_timer -= delta
		if _won_timer <= 0.0:
			_won = ""
	if _trade_timer > 0.0:
		_trade_timer -= delta
		if _trade_timer <= 0.0:
			_trade = 0
	for k in _combo_timer:
		if _combo_timer[k] > 0.0:
			_combo_timer[k] -= delta
			if _combo_timer[k] <= 0.0:
				_combo[k] = 0
	queue_redraw()


func _draw() -> void:
	if p1 == null or p2 == null:
		return
	_draw_side(p1, Vector2(16, 14), false)
	_draw_side(p2, Vector2(640 - 16 - BAR_W, 14), true)
	_draw_combo("left", Vector2(24, 54), false)
	_draw_combo("right", Vector2(616, 54), true)
	_draw_trade()
	_draw_clash_won()


func _draw_side(f: Fighter, pos: Vector2, mirror: bool) -> void:
	var frame := Rect2(pos - Vector2(2, 2), Vector2(BAR_W + 4, BAR_H + GUARD_H + 6))
	draw_rect(frame, Color(0.05, 0.06, 0.09, 0.85))
	draw_rect(frame, Color(0.75, 0.78, 0.86, 0.9), false, 1.0)

	var hp := float(f.health) / float(f.max_health)
	var hw := BAR_W * hp
	var hx := pos.x + (BAR_W - hw) if mirror else pos.x
	draw_rect(Rect2(pos, Vector2(BAR_W, BAR_H)), Color(0.16, 0.05, 0.07))
	var col := Color(0.95, 0.80, 0.25) if hp > 0.3 else Color(0.90, 0.28, 0.22)
	draw_rect(Rect2(Vector2(hx, pos.y), Vector2(hw, BAR_H)), col)
	draw_rect(Rect2(Vector2(hx, pos.y), Vector2(hw, 3)), col.lightened(0.35))

	var gy := pos.y + BAR_H + 2
	var gw := BAR_W * (f.guard_meter / f.max_guard)
	var gx := pos.x + (BAR_W - gw) if mirror else pos.x
	draw_rect(Rect2(Vector2(pos.x, gy), Vector2(BAR_W, GUARD_H)), Color(0.08, 0.10, 0.16))
	draw_rect(Rect2(Vector2(gx, gy), Vector2(gw, GUARD_H)), Color(0.35, 0.68, 0.95))

	var font := ThemeDB.fallback_font
	var name_pos := Vector2(pos.x, pos.y + BAR_H + GUARD_H + 16)
	if mirror:
		var w := font.get_string_size(f.character_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		name_pos.x = pos.x + BAR_W - w
	draw_string(font, name_pos, f.character_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.92, 0.94, 1.0))


func _draw_combo(side: String, pos: Vector2, mirror: bool) -> void:
	var n: int = _combo[side]
	if n < 2:
		return
	var font := ThemeDB.fallback_font
	var txt := "%d HITS" % n
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var p := Vector2(pos.x - w if mirror else pos.x, pos.y)
	draw_string(font, p + Vector2(1, 1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0, 0, 0, 0.7))
	draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.85, 0.3))


func _draw_trade() -> void:
	## Centre of the screen, growing with the streak, so a long exchange
	## reads as one escalating thing rather than a row of identical pops.
	if _trade < 1:
		return
	var font := ThemeDB.fallback_font
	var txt := "RAPID CLASH" if _trade < 2 else "RAPID CLASH x%d" % _trade
	var grow: float = minf(float(_trade), 6.0) / 6.0
	var size := int(16 + 10 * grow)
	var fade: float = clampf(_trade_timer / 0.9, 0.0, 1.0)
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := Vector2(320 - w * 0.5, 44 - 6 * grow)
	draw_string(font, p + Vector2(1, 1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size,
		Color(0, 0, 0, 0.65 * fade))
	draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size,
		Color(1.0, 0.97, 0.75, fade))


func _draw_clash_won() -> void:
	if _won == "":
		return
	var font := ThemeDB.fallback_font
	var txt := "%s BREAKS THROUGH" % _won.to_upper()
	var fade: float = clampf(_won_timer / 1.1, 0.0, 1.0)
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var p := Vector2(320 - w * 0.5, 50)
	draw_string(font, p + Vector2(1, 1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
		Color(0, 0, 0, 0.7 * fade))
	draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
		Color(1.0, 0.55, 0.35, fade))

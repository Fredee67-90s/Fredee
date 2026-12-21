class_name PlaceholderArt
extends RefCounted
##
## TEMPORARY ART ONLY.
##
## Draws a plain geometric operative - a blocky articulated figure - purely
## so the prototype is playable before real sprite sheets are dropped in.
## It is deliberately crude and anonymous. The moment a manifest resolves,
## none of this is used.
##
## Nothing here ever overwrites artwork on disk.
##

const W := 44
const H := 60
const HIP := Vector2(22, 38)
const SHOULDER := Vector2(22, 20)
const HEAD := Vector2(22, 13)

const C_COAT := Color("#2b303c")
const C_COAT_HI := Color("#3a4152")
const C_SKIN := Color("#c69a76")
const C_HAIR := Color("#1c1a1c")
const C_SHIRT := Color("#d8dce4")
const C_ACCENT := Color("#e8c15a")
const C_STEEL := Color("#6f7682")
const C_OUTLINE := Color("#0b0c10")

const NEIGHBOURS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## Returns a SpriteFrames covering every state the controller may ask for.
static func build(tint: Color = C_COAT) -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	_add(sf, "idle", _cycle(8, "idle", tint), 8.0, true)
	_add(sf, "walk", _cycle(8, "walk", tint), 11.0, true)
	_add(sf, "run", _cycle(8, "run", tint), 15.0, true)
	_add(sf, "crouch", _cycle(4, "crouch", tint), 6.0, true)
	_add(sf, "crouch_walk", _cycle(6, "crouch_walk", tint), 9.0, true)
	_add(sf, "jump", _cycle(2, "jump", tint), 6.0, true)
	_add(sf, "fall", _cycle(2, "fall", tint), 6.0, true)
	_add(sf, "fire", _cycle(3, "fire", tint), 18.0, false)
	_add(sf, "reload", _cycle(6, "reload", tint), 9.0, false)
	_add(sf, "dodge", _cycle(5, "dodge", tint), 16.0, false)
	_add(sf, "hurt", _cycle(2, "hurt", tint), 10.0, false)
	_add(sf, "death", _cycle(5, "death", tint), 9.0, false)
	return sf


static func _add(sf: SpriteFrames, name: String, imgs: Array, fps: float, loop: bool) -> void:
	sf.add_animation(name)
	sf.set_animation_speed(name, fps)
	sf.set_animation_loop(name, loop)
	for img in imgs:
		sf.add_frame(name, ImageTexture.create_from_image(img))


static func _cycle(count: int, kind: String, tint: Color) -> Array:
	var out: Array = []
	for i in count:
		out.append(_frame(float(i) / float(maxi(1, count)), i, count, kind, tint))
	return out


static func _frame(t: float, idx: int, count: int, kind: String, tint: Color) -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var ph := t * TAU
	var hip := HIP
	var sho := SHOULDER
	var head := HEAD
	var swing := 0.0
	var lift := 0.0
	var lean := 0.0
	var crouch := 0.0
	var arm_fwd := 0.55

	match kind:
		"idle":
			var b := sin(ph) * 0.6
			sho.y += b
			head.y += b
			swing = 0.08 * sin(ph)
		"walk":
			swing = 0.75 * sin(ph)
			lift = 1.5 * absf(sin(ph))
			sho.y -= lift * 0.6
			head.y -= lift * 0.6
			lean = 0.05
		"run":
			swing = 1.15 * sin(ph)
			lift = 3.0 * absf(sin(ph))
			sho.y -= lift * 0.7
			head.y -= lift * 0.7
			lean = 0.22
		"crouch":
			crouch = 11.0
			swing = 0.25
			lean = 0.3
			sho.y += sin(ph) * 0.4
		"crouch_walk":
			crouch = 11.0
			swing = 0.5 * sin(ph)
			lean = 0.3
		"jump":
			swing = -0.5 if idx == 0 else -0.25
			lean = 0.1
			sho.y -= 2.0
		"fall":
			swing = 0.45
			lean = 0.15
		"fire":
			lean = -0.06 * float(idx)
			swing = 0.3
			arm_fwd = 0.62 - 0.04 * float(idx)
		"reload":
			swing = 0.2
			arm_fwd = lerpf(0.6, 0.15, sin(float(idx) / float(count) * PI))
		"dodge":
			var k := float(idx) / float(maxi(1, count - 1))
			lean = lerpf(0.3, 1.25, k)
			crouch = 14.0 * sin(k * PI)
			swing = 1.0 - k
			arm_fwd = 0.2
		"hurt":
			lean = -0.35
			swing = 0.2
			sho.x -= 2.0
		"death":
			var k2 := float(idx) / float(maxi(1, count - 1))
			lean = lerpf(-0.2, -1.45, k2)
			crouch = 22.0 * k2
			swing = 0.3 * (1.0 - k2)
			arm_fwd = 0.1

	hip.y += crouch
	sho.y += crouch * 0.85
	head.y += crouch * 0.85
	sho.x += lean * 7.0
	head.x += lean * 9.0

	var knee_a := hip + Vector2(sin(swing) * 7.0, 9.0 - absf(swing) * 1.5)
	var foot_a := knee_a + Vector2(sin(swing * 0.4) * 5.0, 11.0 - lift)
	var knee_b := hip + Vector2(sin(-swing) * 7.0, 9.0 - absf(swing) * 1.5)
	var foot_b := knee_b + Vector2(sin(-swing * 0.4) * 5.0, 11.0 - lift * 0.4)
	foot_a.y = minf(foot_a.y, float(H - 3))
	foot_b.y = minf(foot_b.y, float(H - 3))

	# back leg, then coat, then front leg - cheap depth
	_limb(img, hip, knee_b, foot_b, 4.0, C_COAT.darkened(0.3))
	_boot(img, foot_b, C_OUTLINE)

	# coat body
	var coat := Rect2i(int(sho.x) - 7, int(sho.y) - 1, 14, int(hip.y - sho.y) + 9)
	_rect(img, coat, tint)
	_rect(img, Rect2i(coat.position.x + 1, coat.position.y, 3, coat.size.y), C_COAT_HI)
	_rect(img, Rect2i(int(sho.x) - 2, int(sho.y), 4, 9), C_SHIRT)
	_rect(img, Rect2i(int(sho.x) - 1, int(sho.y) + 1, 2, 8), C_ACCENT)

	_limb(img, hip, knee_a, foot_a, 4.0, C_COAT)
	_boot(img, foot_a, C_OUTLINE)

	# head
	_disc(img, head, 5.0, C_SKIN)
	_disc(img, head + Vector2(0, -2.0), 5.0, C_HAIR)
	_rect(img, Rect2i(int(head.x) - 5, int(head.y) + 2, 10, 3), C_HAIR.lightened(0.05))

	# arms + sidearm, held toward the facing direction
	var elbow := sho + Vector2(6.0 * arm_fwd, 5.0)
	var hand := sho + Vector2(13.0 * arm_fwd, 4.0)
	_limb(img, sho, elbow, hand, 3.0, tint.lightened(0.05))
	if kind != "death" and kind != "dodge":
		_rect(img, Rect2i(int(hand.x), int(hand.y) - 1, 8, 3), C_STEEL)
		_rect(img, Rect2i(int(hand.x) + 1, int(hand.y) + 2, 3, 3), C_OUTLINE)

	_outline(img, C_OUTLINE)
	return img


static func _rect(img: Image, r: Rect2i, c: Color) -> void:
	var clipped := r.intersection(Rect2i(0, 0, W, H))
	if clipped.size.x <= 0 or clipped.size.y <= 0:
		return
	img.fill_rect(clipped, c)


static func _disc(img: Image, center: Vector2, radius: float, c: Color) -> void:
	var r2 := radius * radius
	for y in range(maxi(0, int(center.y - radius)), mini(H, int(center.y + radius) + 1)):
		for x in range(maxi(0, int(center.x - radius)), mini(W, int(center.x + radius) + 1)):
			if Vector2(x, y).distance_squared_to(center) <= r2:
				img.set_pixel(x, y, c)


static func _seg(img: Image, a: Vector2, b: Vector2, thickness: float, c: Color) -> void:
	var steps := int(maxf(1.0, a.distance_to(b)))
	for i in steps + 1:
		var p := a.lerp(b, float(i) / float(steps))
		_disc(img, p, thickness * 0.5, c)


static func _limb(img: Image, a: Vector2, b: Vector2, c2: Vector2, thickness: float, c: Color) -> void:
	_seg(img, a, b, thickness, c)
	_seg(img, b, c2, thickness * 0.9, c)


static func _boot(img: Image, foot: Vector2, c: Color) -> void:
	_rect(img, Rect2i(int(foot.x) - 2, int(foot.y) - 1, 7, 3), c)


## 1px dark outline around the silhouette, so the figure reads at small size.
static func _outline(img: Image, c: Color) -> void:
	var src := Image.new()
	src.copy_from(img)
	for y in H:
		for x in W:
			if src.get_pixel(x, y).a > 0.05:
				continue
			var touching := false
			for d in NEIGHBOURS:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx < 0 or ny < 0 or nx >= W or ny >= H:
					continue
				if src.get_pixel(nx, ny).a > 0.05:
					touching = true
					break
			if touching:
				img.set_pixel(x, y, c)

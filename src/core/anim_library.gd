class_name AnimLibrary
extends RefCounted
##
## Reads an animations.json manifest, slices every sheet it names, and
## produces a single SpriteFrames plus per-animation metadata.
##
## The manifest is the only thing you edit when you hand me new artwork.
## Nothing about a character is hard-coded in the controller, so adding a
## "vault" or "execute" sheet later is a manifest entry, not a code change.
##

const DEFAULTS := {
	"fps": 12.0,
	"loop": true,
	"align": "bottom_center",
	"layout": "auto",
	"padding": 2,
	"gap": 2,
	"min_frame_width": 6,
	"alpha_threshold": 0.08,
	"trim_to_content": true,
}

## Per-animation metadata, keyed by animation name.
## { fps, loop, order, events:{int:String}, offset:Vector2, flip_h:bool,
##   frame_size:Vector2i, source:String, frame_count:int }
var meta: Dictionary = {}
var frames: SpriteFrames = null
var fallbacks: Dictionary = {}          ## requested name -> substitute name
var missing: PackedStringArray = PackedStringArray()
var report_lines: PackedStringArray = PackedStringArray()
var manifest_path: String = ""
var sprite_dir: String = ""


func has_anim(n: String) -> bool:
	return frames != null and frames.has_animation(n)


## Resolve a requested state to something that actually exists.
## Returns "" when nothing in the fallback chain is available.
func resolve(n: String) -> String:
	if has_anim(n):
		return n
	var seen := {}
	var cur := n
	while fallbacks.has(cur) and not seen.has(cur):
		seen[cur] = true
		cur = String(fallbacks[cur])
		if has_anim(cur):
			return cur
	if has_anim("idle"):
		return "idle"
	if frames != null and frames.get_animation_names().size() > 0:
		return frames.get_animation_names()[0]
	return ""


func anim_meta(n: String) -> Dictionary:
	return meta.get(n, {})


## Human-readable summary: what loaded, what is missing, what got substituted.
func report() -> String:
	var out := "[AnimLibrary] %s" % manifest_path
	for l in report_lines:
		out += "\n  " + l
	if missing.size() > 0:
		out += "\n  MISSING SHEETS (using temporary substitutes):"
		for m in missing:
			var sub := resolve(m)
			out += "\n    - \"%s\" -> playing \"%s\" instead" % [m, sub if sub != "" else "<nothing>"]
	return out


static func load_from(path: String) -> AnimLibrary:
	var lib := AnimLibrary.new()
	lib._load(path)
	return lib


func _load(path: String) -> void:
	manifest_path = path
	frames = SpriteFrames.new()
	# SpriteFrames always ships with a "default" animation; drop it so the
	# animation list is exactly what the manifest declares.
	if frames.has_animation("default"):
		frames.remove_animation("default")

	if not FileAccess.file_exists(path):
		report_lines.append("manifest not found - running on placeholder art")
		return

	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("AnimLibrary: %s is not valid JSON" % path)
		report_lines.append("manifest is not valid JSON")
		return
	var data: Dictionary = parsed

	sprite_dir = String(data.get("sprite_dir", path.get_base_dir()))
	if not sprite_dir.ends_with("/"):
		sprite_dir += "/"
	fallbacks = data.get("fallbacks", {})

	var defaults := DEFAULTS.duplicate()
	for k in data.get("defaults", {}):
		defaults[k] = data["defaults"][k]

	var anims: Dictionary = data.get("animations", {})
	for name in anims.keys():
		var cfg: Dictionary = defaults.duplicate()
		for k in anims[name]:
			cfg[k] = anims[name][k]
		_build_animation(String(name), cfg)

	# Anything named in `fallbacks` but never built is reported as missing.
	for want in fallbacks.keys():
		if not has_anim(String(want)) and not missing.has(String(want)):
			missing.append(String(want))


func _build_animation(name: String, cfg: Dictionary) -> void:
	var file := String(cfg.get("file", ""))
	if file == "":
		report_lines.append("\"%s\": no 'file' given" % name)
		missing.append(name)
		return
	var full := file if file.begins_with("res://") or file.begins_with("user://") else sprite_dir + file

	var img := _load_image(full)
	if img == null:
		report_lines.append("\"%s\": cannot read %s" % [name, full])
		missing.append(name)
		return

	var result := SheetSlicer.slice(img, cfg)
	if not result.ok or result.frames.is_empty():
		report_lines.append("\"%s\": slice failed (%s)" % [name, ", ".join(result.warnings)])
		missing.append(name)
		return

	# Explicit frame order, e.g. a ping-pong loop [0,1,2,3,2,1].
	var order: Array = cfg.get("order", [])
	var seq: Array[int] = []
	if order.is_empty():
		for i in result.frames.size():
			seq.append(i)
	else:
		for v in order:
			var idx := int(v)
			if idx >= 0 and idx < result.frames.size():
				seq.append(idx)
			else:
				report_lines.append("\"%s\": order index %d is out of range" % [name, idx])

	var fps := float(cfg.get("fps", 12.0))
	var loop := bool(cfg.get("loop", true))
	frames.add_animation(name)
	frames.set_animation_speed(name, fps)
	frames.set_animation_loop(name, loop)

	var durations: Array = cfg.get("durations", [])
	for i in seq.size():
		var tex := ImageTexture.create_from_image(result.frames[seq[i]])
		var dur := 1.0
		if i < durations.size():
			dur = maxf(0.01, float(durations[i]))
		frames.add_frame(name, tex, dur)

	var events := {}
	for k in cfg.get("events", {}).keys():
		events[int(k)] = String(cfg["events"][k])

	var off: Variant = cfg.get("offset", [0, 0])
	var offset := Vector2.ZERO
	if off is Array and (off as Array).size() == 2:
		offset = Vector2(float(off[0]), float(off[1]))

	meta[name] = {
		"fps": fps,
		"loop": loop,
		"events": events,
		"offset": offset,
		"flip_h": bool(cfg.get("flip_h", false)),
		"frame_size": result.frame_size,
		"frame_count": seq.size(),
		"source": full,
		"muzzle": cfg.get("muzzle", {}),
	}

	var line := "\"%s\": %d frames @ %.0f fps, %dx%d, %s" % [
		name, seq.size(), fps, result.frame_size.x, result.frame_size.y,
		"loop" if loop else "one-shot"]
	for w in result.warnings:
		line += "\n      ! " + w
	report_lines.append(line)


static func _load_image(path: String) -> Image:
	# Imported res:// textures must go through load(); raw files on disk
	# (user:// or an absolute path) are read directly.
	if ResourceLoader.exists(path):
		var tex := load(path)
		if tex is Texture2D:
			return (tex as Texture2D).get_image()
	if FileAccess.file_exists(path):
		var img := Image.new()
		if img.load(path) == OK:
			return img
	return null

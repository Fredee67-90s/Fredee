class_name CharacterLibrary
extends RefCounted
## Loads a character straight from the folders the extractor writes.
##
## A character is a folder under res://Characters/<Name>/ holding:
##   character.json              - movement tuning and gameplay-state mapping
##   <Category>/<anim>/anim.json - one manifest per animation cut from the sheet
##
## Adding a new fighter later means dropping in another folder; no code change.

const ROOT := "res://Characters"

var display_name: String
var config: Dictionary
var sprite_frames: SpriteFrames
var ground_offsets: Dictionary = {}   ## state name -> pixels from sprite bottom to the floor
var frame_counts: Dictionary = {}


static func list_characters() -> PackedStringArray:
	var out := PackedStringArray()
	var dir := DirAccess.open(ROOT)
	if dir == null:
		return out
	for d in dir.get_directories():
		if FileAccess.file_exists("%s/%s/character.json" % [ROOT, d]):
			out.append(d)
	return out


static func load_character(name: String) -> CharacterLibrary:
	var lib := CharacterLibrary.new()
	lib.display_name = name
	var cfg_path := "%s/%s/character.json" % [ROOT, name]
	var cfg := _read_json(cfg_path)
	if cfg.is_empty():
		push_error("CharacterLibrary: cannot read %s" % cfg_path)
		return lib
	lib.config = cfg
	lib._build_frames(name)
	return lib


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var txt := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(txt)
	return parsed if parsed is Dictionary else {}


func _build_frames(name: String) -> void:
	sprite_frames = SpriteFrames.new()
	sprite_frames.remove_animation("default")

	var manifests := {}   ## animation name -> {dir, manifest}
	for category in config.get("categories", []):
		var cat_path := "%s/%s/%s" % [ROOT, name, category]
		var dir := DirAccess.open(cat_path)
		if dir == null:
			continue
		for anim_dir in dir.get_directories():
			var mpath := "%s/%s/anim.json" % [cat_path, anim_dir]
			var m := _read_json(mpath)
			if not m.is_empty():
				manifests[anim_dir] = {"dir": "%s/%s" % [cat_path, anim_dir], "manifest": m}

	for state_name in config.get("states", {}):
		var st: Dictionary = config["states"][state_name]
		var src: String = st.get("anim", state_name)
		if not manifests.has(src):
			push_warning("%s: state '%s' wants animation '%s', which was not extracted" % [name, state_name, src])
			continue
		var entry = manifests[src]
		var manifest: Dictionary = entry["manifest"]
		var frames: Array = manifest["frames"]

		var indices: Array = st.get("frames", [])
		if indices.is_empty():
			indices = range(frames.size())

		sprite_frames.add_animation(state_name)
		sprite_frames.set_animation_speed(state_name, float(st.get("fps", manifest.get("fps", 10))))
		sprite_frames.set_animation_loop(state_name, bool(st.get("loop", manifest.get("loop", false))))
		for i in indices:
			var idx := int(i)
			if idx < 0 or idx >= frames.size():
				push_warning("%s/%s: frame %d out of range" % [name, state_name, idx])
				continue
			var tex := load("%s/%s" % [entry["dir"], frames[idx]["file"]]) as Texture2D
			if tex:
				sprite_frames.add_frame(state_name, tex)

		var canvas: Array = manifest["canvas"]
		ground_offsets[state_name] = int(canvas[1]) - int(manifest["ground_y"])
		frame_counts[state_name] = sprite_frames.get_frame_count(state_name)


func has_state(state_name: String) -> bool:
	return sprite_frames != null and sprite_frames.has_animation(state_name)


func move_cfg(key: String, fallback: float) -> float:
	return float(config.get("movement", {}).get(key, fallback))

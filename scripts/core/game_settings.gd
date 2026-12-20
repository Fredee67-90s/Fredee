extends Node
## Global, persisted game settings (autoload: GameSettings).
##
## Keeps graphics quality, control feel and accessibility options in one place
## so every system reads the same values. Saved to user://settings.cfg.

signal settings_changed

const SAVE_PATH := "user://settings.cfg"

enum Quality { LOW, MEDIUM, HIGH }

## --- Graphics -------------------------------------------------------------
var quality: Quality = Quality.MEDIUM

## --- Camera / controls ----------------------------------------------------
var camera_sensitivity_x: float = 1.0
var camera_sensitivity_y: float = 0.85
var invert_camera_y: bool = false
var joystick_dead_zone: float = 0.14
## Fixed joystick stays where it is drawn; dynamic recentres on first touch.
var dynamic_joystick: bool = true

## --- Debug ----------------------------------------------------------------
var show_debug_overlay: bool = false


func _ready() -> void:
	load_settings()
	apply_quality()


func set_quality(q: Quality) -> void:
	quality = q
	apply_quality()
	save_settings()
	settings_changed.emit()


## Applies the current quality preset to the running engine.
## Kept conservative: these are the knobs that actually matter on Android.
func apply_quality() -> void:
	var vp := get_viewport()
	if vp == null:
		return

	match quality:
		Quality.LOW:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.scaling_3d_scale = 0.7
			vp.positional_shadow_atlas_size = 1024
			RenderingServer.directional_shadow_atlas_set_size(1024, true)
			Engine.max_fps = 60
		Quality.MEDIUM:
			vp.msaa_3d = Viewport.MSAA_2X
			vp.scaling_3d_scale = 0.85
			vp.positional_shadow_atlas_size = 2048
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
			Engine.max_fps = 60
		Quality.HIGH:
			vp.msaa_3d = Viewport.MSAA_4X
			vp.scaling_3d_scale = 1.0
			vp.positional_shadow_atlas_size = 4096
			RenderingServer.directional_shadow_atlas_set_size(4096, true)
			Engine.max_fps = 0

	# Mobile renderer ignores SDFGI/SSAO anyway; nothing else to toggle here.
	settings_changed.emit()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "quality", int(quality))
	cfg.set_value("controls", "sensitivity_x", camera_sensitivity_x)
	cfg.set_value("controls", "sensitivity_y", camera_sensitivity_y)
	cfg.set_value("controls", "invert_y", invert_camera_y)
	cfg.set_value("controls", "dead_zone", joystick_dead_zone)
	cfg.set_value("controls", "dynamic_joystick", dynamic_joystick)
	cfg.set_value("debug", "overlay", show_debug_overlay)
	cfg.save(SAVE_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	quality = cfg.get_value("graphics", "quality", int(quality)) as Quality
	camera_sensitivity_x = cfg.get_value("controls", "sensitivity_x", camera_sensitivity_x)
	camera_sensitivity_y = cfg.get_value("controls", "sensitivity_y", camera_sensitivity_y)
	invert_camera_y = cfg.get_value("controls", "invert_y", invert_camera_y)
	joystick_dead_zone = cfg.get_value("controls", "dead_zone", joystick_dead_zone)
	dynamic_joystick = cfg.get_value("controls", "dynamic_joystick", dynamic_joystick)
	show_debug_overlay = cfg.get_value("debug", "overlay", show_debug_overlay)

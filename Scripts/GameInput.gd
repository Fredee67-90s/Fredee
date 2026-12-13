extends Node
## Registers the fighting-game input map in code so the controls live in one
## readable place.  Nothing here is silently rebound: changing a control means
## changing this file.

const P1 := {
	"left":   [KEY_A],
	"right":  [KEY_D],
	"up":     [KEY_W],
	"down":   [KEY_S],
	"jump":   [KEY_SPACE],
	"dash":   [KEY_SHIFT],
	"attack": [KEY_J],
	"guard":  [KEY_K],
	"special":[KEY_L],
}

const P2 := {
	"left":   [KEY_LEFT],
	"right":  [KEY_RIGHT],
	"up":     [KEY_UP],
	"down":   [KEY_DOWN],
	"jump":   [KEY_KP_0],
	"dash":   [KEY_KP_1],
	"attack": [KEY_KP_2],
	"guard":  [KEY_KP_3],
	"special":[KEY_KP_4],
}


func _ready() -> void:
	_register("p1", P1)
	_register("p2", P2)


func _register(prefix: String, bindings: Dictionary) -> void:
	for action in bindings:
		var name := "%s_%s" % [prefix, action]
		if not InputMap.has_action(name):
			InputMap.add_action(name, 0.2)
		for keycode in bindings[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = keycode
			InputMap.action_add_event(name, ev)


static func axis(prefix: String) -> float:
	return Input.get_axis("%s_left" % prefix, "%s_right" % prefix)

extends Node3D
class_name CelMaterialBinder

## Binds the cel shader to the imported glb by surface material name.
##
## The .glb carries one material per named surface (face, hair, shirt, ...)
## straight out of Blender. Rather than editing import subresources, each
## surface gets an override here, which keeps the whole look in one readable
## place and survives a re-export of the model.
##
## The face deliberately gets a different material from the body: a hard
## terminator across a face makes ugly shapes across the nose and eye sockets,
## so the face ramp is nearly flat while the clothing bands hard.

const BODY_SHADER := preload("res://shaders/cel.gdshader")

## name -> [colour, shadow_value, terminator_softness, second_band]
const LOOK := {
	"face":      [Color(0.95, 0.84, 0.74), 0.90, 0.30, false],
	"skin":      [Color(0.93, 0.82, 0.72), 0.72, 0.03, false],
	"hair":      [Color(0.085, 0.075, 0.095), 0.74, 0.02, true],
	"eye_white": [Color(0.97, 0.97, 0.96), 0.94, 0.30, false],
	"eye_dark":  [Color(0.13, 0.11, 0.13), 0.88, 0.30, false],
	"brow":      [Color(0.10, 0.08, 0.10), 0.90, 0.30, false],
	"shirt":     [Color(0.30, 0.28, 0.20), 0.64, 0.012, true],
	"trousers":  [Color(0.47, 0.35, 0.27), 0.65, 0.012, true],
	"sash":      [Color(0.37, 0.32, 0.63), 0.66, 0.012, true],
	"wraps":     [Color(0.88, 0.87, 0.82), 0.68, 0.015, true],
	"sandals":   [Color(0.55, 0.51, 0.45), 0.67, 0.015, true],
}

## An imported avatar names its surfaces however its authoring tool liked.
## VRoid ships things like `N00_000_00_Face_00_SKIN`, so these are matched as
## substrings, longest first, against the surface name. The value is the LOOK
## key to shade it as. Anything unmatched keeps whatever the .glb gave it.
##
## This matters for more than the ramp. A VRoid face is a separate material
## from the body, and the .glb marks it unlit, so leaving the two alone draws
## a flat full-bright face joined to a lit head with a hard seam right across
## the cheeks. Putting every surface through one shader is what removes it.
const IMPORTED := {
	"EyeHighlight": "eye_white",
	"EyeIris": "eye_dark",
	"FaceMouth": "face",
	"Face": "face",
	"Hair": "hair",
	"Body": "skin",
	"Shoes": "sandals",
	"CLOTH": "shirt",
}

@export var apply_on_ready: bool = true


func _ready() -> void:
	if apply_on_ready:
		apply_to(self)


func apply_to(root: Node) -> void:
	for mesh_instance in _all_mesh_instances(root):
		var mesh := mesh_instance.mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var source := mesh.surface_get_material(i)
			if source == null:
				continue
			var key := source.resource_name
			if not LOOK.has(key):
				key = _imported_key(source.resource_name)
			if key == "":
				continue
			mesh_instance.set_surface_override_material(i, _make(key, source))


## Longest match wins, so `EyeHighlight` is not swallowed by `Eye`, and
## `FaceMouth` is not swallowed by `Face`.
func _imported_key(name: String) -> String:
	var best := ""
	var best_len := 0
	for fragment in IMPORTED:
		if name.contains(fragment) and fragment.length() > best_len:
			best = IMPORTED[fragment]
			best_len = fragment.length()
	return best


func _make(key: String, source: Material = null) -> ShaderMaterial:
	var entry: Array = LOOK[key]
	var mat := ShaderMaterial.new()
	mat.shader = BODY_SHADER
	mat.resource_name = key
	mat.set_shader_parameter("albedo", entry[0])
	mat.set_shader_parameter("shadow_value", entry[1])
	mat.set_shader_parameter("terminator_softness", entry[2])
	mat.set_shader_parameter("use_second_band", entry[3])

	# An imported avatar paints itself from a texture atlas. Keep the texture
	# and let the flat colour act as a tint, or the character arrives as
	# untextured blocks of colour; the generated base body has no texture and
	# keeps its flat colour as before.
	var texture := _albedo_texture(source)
	if texture != null:
		mat.set_shader_parameter("albedo_tex", texture)
		mat.set_shader_parameter("use_albedo_tex", true)
		mat.set_shader_parameter("albedo", Color.WHITE)
		mat.set_shader_parameter("use_alpha_cut", true)
		mat.set_shader_parameter("alpha_cut", _alpha_cut(source))
		mat.render_priority = _priority(key)
	# No outlines anywhere. There is deliberately no inverted hull pass here
	# and no edge post-process in the training ground.
	return mat


static func _albedo_texture(source: Material) -> Texture2D:
	var standard := source as BaseMaterial3D
	if standard == null:
		return null
	return standard.albedo_texture


## The decals have to land on top of the skin they sit on, and an eye
## highlight on top of the iris.
static func _priority(key: String) -> int:
	match key:
		"eye_dark": return 1
		"eye_white": return 2
		_: return 0


static func _alpha_cut(source: Material) -> float:
	var standard := source as BaseMaterial3D
	if standard == null:
		return 0.5
	if standard.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
		return standard.alpha_scissor_threshold
	return 0.5


func _all_mesh_instances(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		out.append(node)
	for child in node.get_children():
		out.append_array(_all_mesh_instances(child))
	return out

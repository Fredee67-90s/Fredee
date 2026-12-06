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
			var key := source.resource_name if source else ""
			if not LOOK.has(key):
				continue
			mesh_instance.set_surface_override_material(i, _make(key))


func _make(key: String) -> ShaderMaterial:
	var entry: Array = LOOK[key]
	var mat := ShaderMaterial.new()
	mat.shader = BODY_SHADER
	mat.resource_name = key
	mat.set_shader_parameter("albedo", entry[0])
	mat.set_shader_parameter("shadow_value", entry[1])
	mat.set_shader_parameter("terminator_softness", entry[2])
	mat.set_shader_parameter("use_second_band", entry[3])
	# No outlines anywhere. There is deliberately no inverted hull pass here
	# and no edge post-process in the training ground.
	return mat


func _all_mesh_instances(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		out.append(node)
	for child in node.get_children():
		out.append_array(_all_mesh_instances(child))
	return out

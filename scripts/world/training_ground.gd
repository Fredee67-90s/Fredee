extends Node3D
class_name TrainingGround

## Flat ground plane, three boxes for jump clearance, a debug readout.
## Default grey, no textures, no lighting work, no sky — the point of this
## scene is to be able to feel the movement with nothing else going on.

@export var ground_size: float = 60.0
## Box heights, in metres. Spec: 1 m, 2 m and 4 m.
@export var box_heights: PackedFloat32Array = PackedFloat32Array([1.0, 2.0, 4.0])
@export var box_spacing: float = 6.0
@export var box_distance: float = 9.0
@export var box_footprint: float = 2.4

@onready var _boxes: Node3D = $Boxes


func _ready() -> void:
	_build_ground()
	_build_boxes()


func _build_ground() -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.collision_layer = 1
	add_child(body)

	var plane := PlaneMesh.new()
	plane.size = Vector2(ground_size, ground_size)
	plane.subdivide_width = 1
	plane.subdivide_depth = 1
	var mesh := MeshInstance3D.new()
	mesh.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/ground.gdshader")
	mat.set_shader_parameter("cell_size", 1.0 / ground_size)
	mesh.material_override = mat
	body.add_child(mesh)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(ground_size, 1.0, ground_size)
	shape.shape = box
	shape.position = Vector3(0.0, -0.5, 0.0)
	body.add_child(shape)


func _build_boxes() -> void:
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.58, 0.59, 0.58)
	grey.roughness = 1.0
	grey.metallic_specular = 0.0

	var count := box_heights.size()
	for i in count:
		var height := box_heights[i]
		var body := StaticBody3D.new()
		body.name = "Box%dm" % int(height)
		body.collision_layer = 1
		body.position = Vector3(
			(i - (count - 1) * 0.5) * (box_footprint + box_spacing),
			height * 0.5,
			-box_distance
		)
		_boxes.add_child(body)

		var size := Vector3(box_footprint, height, box_footprint)
		var mesh := MeshInstance3D.new()
		var box_mesh := BoxMesh.new()
		box_mesh.size = size
		mesh.mesh = box_mesh
		mesh.material_override = grey
		body.add_child(mesh)

		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape.shape = box_shape
		body.add_child(shape)

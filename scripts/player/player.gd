class_name Player
extends CharacterBody3D
## The ninja. Thin coordinator: it owns the sub-controllers and ticks them in a
## fixed order, but holds no movement logic of its own.
##
## Node layout (see scenes/player/player.tscn):
##   Player (CharacterBody3D)
##     CollisionShape3D
##     VisualRoot (Node3D)        <- turns toward movement; model lives here
##       CharacterModel           <- imported .glb instance
##       AnimationTree
##     CameraPivot (ThirdPersonCamera)
##       SpringArm3D/Camera3D
##     PlayerInput
##     MovementController
##     ChakraController
##     PlayerAnimator

signal chakra_changed(current: float, maximum: float)
signal ability_locked(ability_name: String)

@onready var visual_root: Node3D = $VisualRoot
@onready var camera_pivot: ThirdPersonCamera = $CameraPivot
@onready var player_input: PlayerInput = $PlayerInput
@onready var movement: MovementController = $MovementController
@onready var chakra: ChakraController = $ChakraController
@onready var animator: PlayerAnimator = $PlayerAnimator

## Meshes the character pack ships held in the hands. Hidden until the ninja
## tool set arrives in Milestone 6; the handslot bones stay available for them.
@export var hidden_model_meshes: PackedStringArray = [
	"Knife", "Knife_Offhand", "1H_Crossbow", "2H_Crossbow", "Throwable",
]

## Cel shading + outline. Off by default: the shader works, but on the current
## chibi placeholder it flattens the model rather than helping. Turn it on once
## a properly proportioned anime base model is in place -- that is what it was
## written for. See documentation/ASSET_REGISTER.md.
@export var stylise_character: bool = false
## Rescaling the chibi pack's limb tracks was tried and made the silhouette
## worse, not better: the mesh is authored chibi, so stretching it just makes a
## stretched chibi. Left in, and off, until a properly proportioned base model
## replaces this one. See documentation/ASSET_REGISTER.md.
@export var reshape_proportions: bool = false
@export var outline_thickness: float = 0.0035

var _anim_tree: AnimationTree
var _anim_player: AnimationPlayer
var _skeleton: Skeleton3D
## True on the peer that actually drives this ninja. Local play always owns its
## player; this is the hook local Wi-Fi multiplayer will flip in Milestone 5.
var is_local_authority: bool = true


func _ready() -> void:
	add_to_group("players")
	if is_local_authority:
		add_to_group("local_player")

	_anim_tree = visual_root.get_node_or_null("AnimationTree") as AnimationTree
	_skeleton = _find_skeleton(visual_root)
	_anim_player = _find_animation_player(visual_root)
	if _anim_player == null:
		# Our generated ninja ships geometry only; the clips come from the CC0
		# pack, rescaled to our limb lengths.
		var model_root := visual_root.get_node_or_null("CharacterModel")
		_anim_player = AnimationSource.attach(model_root, _skeleton)
	_hide_unused_meshes()
	_apply_appearance()

	movement.setup(self, player_input, visual_root, camera_pivot)
	camera_pivot.setup(self, player_input)
	animator.setup(_anim_tree, _anim_player, _skeleton, movement)

	chakra.chakra_changed.connect(func(c, m): chakra_changed.emit(c, m))


## The .glb importer nests the AnimationPlayer under the model root, so find it
## rather than hard-coding a path that a re-import could change.
func _find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root
	for child in root.get_children():
		var found := _find_animation_player(child)
		if found:
			return found
	return null


## Art pass: reshape the chibi proportions and swap to cel shading. Runs before
## the animator builds its graph, so the rescaled tracks are what it blends.
func _apply_appearance() -> void:
	NinjaAppearance.rebind_skin(_skeleton)
	if not stylise_character:
		return
	var model := visual_root.get_node_or_null("CharacterModel")
	if model == null:
		return
	NinjaAppearance.rebind_skin(_skeleton)
	if reshape_proportions:
		var lift: float = NinjaAppearance.apply_proportions(_anim_player, _skeleton)
		# Longer legs put the feet below the floor; raise the model to match.
		model.position.y += lift
	NinjaAppearance.apply_toon_shading(model, outline_thickness)


func _hide_unused_meshes() -> void:
	for mesh_name in hidden_model_meshes:
		var node := visual_root.find_child(mesh_name, true, false)
		if node is GeometryInstance3D:
			(node as GeometryInstance3D).visible = false


func _find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root
	for child in root.get_children():
		var found := _find_skeleton(child)
		if found:
			return found
	return null


func _process(delta: float) -> void:
	if not is_local_authority:
		return
	camera_pivot.update_camera(delta)
	animator.animation_tick(delta)


func _physics_process(delta: float) -> void:
	if not is_local_authority:
		return

	player_input.resolve(delta)

	# Nothing in the reference tutorial shows movement draining chakra, so
	# running is free and the pool simply sits full until Milestone 3 spends it.
	chakra.tick(delta, false)
	camera_pivot.set_running(movement.state == MovementController.State.RUN)

	movement.physics_tick(delta)
	player_input.tick_buffers(delta)


## Called by the HUD for abilities that are not implemented yet, so a tap gives
## clear feedback instead of silently doing nothing.
func report_locked_ability(ability_name: String) -> void:
	ability_locked.emit(ability_name)


func get_camera() -> Camera3D:
	return camera_pivot.camera


func get_debug_state() -> Dictionary:
	return {
		"state": MovementController.State.keys()[movement.state],
		"speed": movement.planar_speed,
		"vel_y": velocity.y,
		"on_floor": is_on_floor(),
		"jumps_used": movement.jumps_used,
		"chakra": chakra.current,
	}

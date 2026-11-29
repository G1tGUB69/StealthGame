class_name HidingSpot
extends Area3D
## A prop the [Player] can get into and out of (E): a floor trap, a chest or
## a wardrobe. Inside, the player is invisible to guards and silent, but an
## oxygen timer runs ([method HidingTuning.oxygen_for]): small for the trap,
## medium for the chest, big for the wardrobe.
##
## Builds its own visual and a reach trigger over the play lane. Origin =
## the floor point at lane depth (z = 0). [method animate_use] plays the
## open/close animation when the player gets in or out.

## Prop type; also sets its oxygen size.
enum Kind {
	TRAP, ## hatch below the ground, small oxygen
	CHEST, ## chest on the ground, medium oxygen
	WARDROBE, ## wardrobe against the background wall, big oxygen
}

const KIND_NAMES: PackedStringArray = ["trap", "chest", "wardrobe"]
const ANIM_TIME := 0.18

@export var kind: Kind = Kind.CHEST
@export var tuning: HidingTuning
@export var wood_color: Color = Color(0.72, 0.47, 0.26)
@export var trim_color: Color = Color(0.85, 0.68, 0.25)

var _pivots: Array[Node3D] = []
var _open_angles: Array[Vector3] = []
var _tween: Tween


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # player layer
	var box := BoxShape3D.new()
	box.size = Vector3(tuning.reach_width, 2.2, 1.6)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = 1.1
	add_child(shape)
	match kind:
		Kind.TRAP:
			_build_trap()
		Kind.CHEST:
			_build_chest()
		Kind.WARDROBE:
			_build_wardrobe()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


## Display name ("trap", "chest", "wardrobe").
func get_kind_name() -> String:
	return KIND_NAMES[kind]


## Oxygen timer (s) for this prop.
func get_oxygen() -> float:
	return tuning.oxygen_for(kind)


## Opens then closes the lid/doors (player getting in or out).
func animate_use() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel()
	for i: int in _pivots.size():
		_tween.tween_property(_pivots[i], "rotation", _open_angles[i], ANIM_TIME)
	_tween.chain().tween_interval(0.12)
	_tween.set_parallel()
	for pivot: Node3D in _pivots:
		_tween.tween_property(pivot, "rotation", Vector3.ZERO, ANIM_TIME)


func _build_trap() -> void:
	_add_box(Vector3(1.5, 0.04, 1.5), Vector3(0.0, 0.02, 0.0), Color(0.12, 0.12, 0.14))
	_add_box(Vector3(1.28, 0.02, 1.28), Vector3(0.0, 0.03, 0.0), Color(0.0, 0.0, 0.0))
	var lid := _add_pivot(Vector3(0.0, 0.04, -0.64), Vector3(-1.2, 0.0, 0.0))
	_add_box(Vector3(1.28, 0.05, 1.28), Vector3(0.0, 0.025, 0.64), wood_color, lid)
	_add_box(Vector3(0.3, 0.06, 0.08), Vector3(0.0, 0.07, 1.1), Color(0.6, 0.6, 0.62), lid)


func _build_chest() -> void:
	_add_box(Vector3(1.3, 0.72, 0.8), Vector3(0.0, 0.36, -0.3), wood_color)
	_add_box(Vector3(1.34, 0.08, 0.84), Vector3(0.0, 0.5, -0.3), trim_color)
	var lid := _add_pivot(Vector3(0.0, 0.72, -0.7), Vector3(-1.3, 0.0, 0.0))
	_add_box(Vector3(1.34, 0.2, 0.84), Vector3(0.0, 0.1, 0.42), wood_color.darkened(0.1), lid)
	_add_box(Vector3(0.18, 0.2, 0.06), Vector3(0.0, 0.0, 0.85), trim_color, lid)


func _build_wardrobe() -> void:
	_add_box(Vector3(1.7, 2.7, 0.8), Vector3(0.0, 1.35, -1.35), wood_color.darkened(0.15))
	_add_box(Vector3(1.9, 0.14, 0.95), Vector3(0.0, 2.77, -1.32), trim_color)
	_add_box(Vector3(1.8, 0.1, 0.9), Vector3(0.0, 0.05, -1.32), trim_color.darkened(0.3))
	_add_box(Vector3(1.6, 2.5, 0.05), Vector3(0.0, 1.3, -0.97), Color(0.03, 0.03, 0.04))
	var left := _add_pivot(Vector3(-0.8, 0.0, -0.93), Vector3(0.0, -1.6, 0.0))
	_add_box(Vector3(0.8, 2.5, 0.06), Vector3(0.4, 1.3, 0.0), wood_color, left)
	_add_box(Vector3(0.05, 0.3, 0.05), Vector3(0.72, 1.3, 0.05), trim_color, left)
	var right := _add_pivot(Vector3(0.8, 0.0, -0.93), Vector3(0.0, 1.6, 0.0))
	_add_box(Vector3(0.8, 2.5, 0.06), Vector3(-0.4, 1.3, 0.0), wood_color, right)
	_add_box(Vector3(0.05, 0.3, 0.05), Vector3(-0.72, 1.3, 0.05), trim_color, right)


func _add_pivot(pos: Vector3, open_rotation: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos
	add_child(pivot)
	_pivots.append(pivot)
	_open_angles.append(open_rotation)
	return pivot


func _add_box(size: Vector3, pos: Vector3, color: Color, parent: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.7
	mat.emission_enabled = true # keeps props readable in dim rooms
	mat.emission = color
	mat.emission_energy_multiplier = 0.12
	mesh.material = mat
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	(parent if parent != null else self).add_child(instance)
	return instance


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		(body as Player).enter_hiding_reach(self)


func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		(body as Player).exit_hiding_reach(self)

class_name Goal
extends Area3D
## Level exit. Emits [signal reached] once when the [Player] touches it.

signal reached

@export var size: Vector3 = Vector3(1.5, 3.0, 2.0)
@export var color: Color = Color(0.3, 1.0, 0.5, 0.5)

var _done: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = size.y * 0.5
	add_child(shape)

	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = Color(color, 1.0)
	mesh.material = mat
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position.y = size.y * 0.5
	add_child(visual)

	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body is Player and not _done:
		_done = true
		reached.emit()

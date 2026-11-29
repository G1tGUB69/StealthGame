class_name ShadowZone
extends Area3D
## A patch of darkness. A [Player] crouching inside is invisible to guards.
##
## Builds its own collision box and dark translucent visual from [member size];
## the node's origin is the bottom-centre of the box.

@export var size: Vector3 = Vector3(3.0, 3.0, 2.0)
@export var shade_color: Color = Color(0.02, 0.02, 0.06, 0.75)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # player layer
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = size.y * 0.5
	add_child(shape)

	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = shade_color
	mesh.material = mat
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position.y = size.y * 0.5
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		(body as Player).enter_shadow()


func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		(body as Player).exit_shadow()

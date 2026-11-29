class_name ColorBox
extends Area3D
## A colored wall panel the [Player] can blend into (press B within reach).
##
## Builds its own visual panel (set back against the wall, behind the play
## lane) plus a trigger volume that covers the lane in front of it. The node
## origin is the bottom-centre of the panel at lane depth (z = 0).

@export var palette: ChromaPalette
## Index into [member palette].
@export var color_index: int = 0
## Panel width x height, m.
@export var panel_size: Vector2 = Vector2(1.6, 2.6)
## Panel thickness, m.
@export var panel_thickness: float = 0.3
## Z of the panel centre (negative = behind the lane, against the wall).
@export var panel_z: float = -0.9
## Depth of the trigger volume around the lane, m.
@export var reach_depth: float = 1.5
@export var show_label: bool = true


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # player layer
	var color := palette.get_color(color_index)

	var box := BoxShape3D.new()
	box.size = Vector3(panel_size.x, panel_size.y, reach_depth)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = panel_size.y * 0.5
	add_child(shape)

	var mesh := BoxMesh.new()
	mesh.size = Vector3(panel_size.x, panel_size.y, panel_thickness)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.25
	mesh.material = mat
	var panel := MeshInstance3D.new()
	panel.mesh = mesh
	panel.position = Vector3(0.0, panel_size.y * 0.5, panel_z)
	add_child(panel)

	if show_label:
		var label := Label3D.new()
		label.text = palette.get_color_name(color_index)
		label.font_size = 48
		label.pixel_size = 0.006
		label.outline_size = 8
		label.position = Vector3(0.0, panel_size.y + 0.25, panel_z)
		add_child(label)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		(body as Player).enter_color_box(self)


func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		(body as Player).exit_color_box(self)

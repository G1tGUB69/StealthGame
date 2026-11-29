class_name ClimbWall
extends ColorBox
## A tall, rainbow-colored wall panel on the background that the [Player]
## can climb (hold W/↑ in reach). Being a [ColorBox], the player can also
## blend into it (B) while climbing, and [ChromaGuard]s judge the color match.
##
## Origin = bottom-centre at lane depth (z = 0). [member panel_size].y is the
## climb height; at the top the player hops off toward [member top_exit_side].

## Side of the wall the player hops to at the top: -1 = left, 1 = right, 0 = straight up.
@export_enum("Left:-1", "Up:0", "Right:1") var top_exit_side: int = 1
## Spacing of the grip slats drawn on the panel, m.
@export var slat_spacing: float = 0.5


func _ready() -> void:
	super()
	var slat_mesh := BoxMesh.new()
	slat_mesh.size = Vector3(panel_size.x * 0.9, 0.07, 0.08)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = palette.get_color(color_index).darkened(0.45)
	slat_mesh.material = mat
	var y := slat_spacing
	while y < panel_size.y - 0.1:
		var slat := MeshInstance3D.new()
		slat.mesh = slat_mesh
		slat.position = Vector3(0.0, y, panel_z + panel_thickness * 0.5 + 0.03)
		add_child(slat)
		y += slat_spacing


## World Y of the top of the wall.
func get_top_y() -> float:
	return global_position.y + panel_size.y


func _on_body_entered(body: Node3D) -> void:
	super(body)
	if body is Player:
		(body as Player).enter_climb_wall(self)


func _on_body_exited(body: Node3D) -> void:
	super(body)
	if body is Player:
		(body as Player).exit_climb_wall(self)

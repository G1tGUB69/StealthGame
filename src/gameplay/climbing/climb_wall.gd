class_name ClimbWall
extends ColorBox
## A tall, rainbow-colored wall panel on the background that the [Player]
## can climb (hold W/↑ in reach). Being a [ColorBox], the player can also
## blend into it (B) while climbing, and [ChromaGuard]s judge the color match.
##
## Origin = bottom-centre at lane depth (z = 0). [member panel_size].y is the
## climb height; at the top the player hops off toward [member top_exit_side].
##
## Two types:
## - normal (grip slats): climb at full speed, each move is a FAIR noise;
## - [member quiet] (soft moss pads): each move is only a SMALL noise, but the
##   climb is slower ([member PlayerTuning.quiet_climb_speed]).

## Side of the wall the player hops to at the top: -1 = left, 1 = right, 0 = straight up.
@export_enum("Left:-1", "Up:0", "Right:1") var top_exit_side: int = 1
## Spacing of the grip slats drawn on the panel, m.
@export var slat_spacing: float = 0.5
## Quiet wall: soft pads, SMALL noise, slower climbing.
@export var quiet: bool = false


func _ready() -> void:
	super()
	if quiet:
		_build_pads()
		return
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


func _build_pads() -> void:
	# Rounded, mossy pads in a staggered pattern: reads as soft and quiet.
	var pad_mesh := SphereMesh.new()
	pad_mesh.radius = 0.16
	pad_mesh.height = 0.2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = palette.get_color(color_index).lerp(Color(0.35, 0.45, 0.3), 0.45)
	mat.roughness = 1.0
	pad_mesh.material = mat
	var y := slat_spacing * 0.8
	var row := 0
	while y < panel_size.y - 0.1:
		for col: float in ([-0.25, 0.25] if row % 2 == 0 else [0.0]):
			var pad := MeshInstance3D.new()
			pad.mesh = pad_mesh
			pad.position = Vector3(col * panel_size.x, y, panel_z + panel_thickness * 0.5 + 0.05)
			pad.scale = Vector3(1.3, 1.0, 0.5)
			add_child(pad)
		y += slat_spacing * 0.8
		row += 1
	var tag := Label3D.new()
	tag.text = "quiet"
	tag.font_size = 32
	tag.pixel_size = 0.005
	tag.outline_size = 8
	tag.modulate = Color(0.8, 1.0, 0.85)
	tag.position = Vector3(0.0, panel_size.y + 0.55, panel_z)
	add_child(tag)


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

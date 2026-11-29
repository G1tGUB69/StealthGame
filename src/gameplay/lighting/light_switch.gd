class_name LightSwitch
extends Area3D
## Wall switch that controls one or more [LightZone]s.
##
## While the [Player] is in reach: [code]interact[/code] (E) turns the lights
## on/off, [code]dim_light[/code] (F) steps through the dim levels.
## Its indicator glows green with the light level, red when off.

## Zones this switch controls.
@export var target_paths: Array[NodePath] = []
@export var reach_size: Vector3 = Vector3(1.6, 2.4, 1.5)
## Z of the switch plate. -0.85 = on the back wall; -0.68 = mounted on the face of a [ClimbWall].
@export var plate_z: float = -0.85

var targets: Array[LightZone] = []

var _indicator_material: StandardMaterial3D
var _label: Label3D


func _ready() -> void:
	add_to_group(&"light_switch")
	collision_layer = 0
	collision_mask = 2
	for path: NodePath in target_paths:
		var zone := get_node_or_null(path) as LightZone
		if zone != null:
			targets.append(zone)
			zone.light_changed.connect(func(_l: float) -> void: _refresh_indicator())
	_build()
	_refresh_indicator()


## Sets the key hint shown above the switch (e.g. "E / F" or "X / Y").
func set_prompt_text(text: String) -> void:
	if _label != null:
		_label.text = text


## World position of the switch plate (tongue target).
func get_plate_position() -> Vector3:
	return global_position + Vector3(0.0, 1.2, plate_z)


## True if any controlled zone is lit.
func any_on() -> bool:
	for zone: LightZone in targets:
		if zone.is_on:
			return true
	return false


## Light level of the first controlled zone (all zones of one switch move together).
func get_light_level() -> float:
	return targets[0].get_light_level() if not targets.is_empty() else 0.0


## Turns every controlled zone off if any is on, otherwise turns them all on.
func toggle() -> void:
	var turn_on := not any_on()
	for zone: LightZone in targets:
		zone.set_on(turn_on)


## Steps every controlled zone to its next dim level.
func cycle_dim() -> void:
	for zone: LightZone in targets:
		zone.cycle_dim()


func _refresh_indicator() -> void:
	if _indicator_material == null:
		return
	var level := get_light_level()
	var color := Color(0.3, 1.0, 0.4) if level > 0.0 else Color(1.0, 0.2, 0.15)
	_indicator_material.albedo_color = color
	_indicator_material.emission = color
	_indicator_material.emission_energy_multiplier = 0.6 + 1.6 * level


func _build() -> void:
	var box := BoxShape3D.new()
	box.size = reach_size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = reach_size.y * 0.5
	add_child(shape)

	var plate := MeshInstance3D.new()
	var plate_mesh := BoxMesh.new()
	plate_mesh.size = Vector3(0.45, 0.7, 0.08)
	plate.mesh = plate_mesh
	plate.position = Vector3(0.0, 1.2, plate_z)
	add_child(plate)

	var indicator := MeshInstance3D.new()
	var ind_mesh := BoxMesh.new()
	ind_mesh.size = Vector3(0.22, 0.3, 0.1)
	_indicator_material = StandardMaterial3D.new()
	_indicator_material.emission_enabled = true
	ind_mesh.material = _indicator_material
	indicator.mesh = ind_mesh
	indicator.position = Vector3(0.0, 1.2, plate_z + 0.06)
	add_child(indicator)

	var label := Label3D.new()
	_label = label
	label.text = "E / F"
	label.font_size = 40
	label.pixel_size = 0.006
	label.outline_size = 8
	label.position = Vector3(0.0, 1.75, plate_z + 0.05)
	add_child(label)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		(body as Player).enter_switch(self)


func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		(body as Player).exit_switch(self)

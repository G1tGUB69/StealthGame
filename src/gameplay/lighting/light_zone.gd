class_name LightZone
extends Area3D
## An area lit by one lamp. Its light can be switched on/off and dimmed
## (100/75/50/25% by default) by a [LightSwitch].
##
## The [Player] inside a zone takes the zone's light level; guards use it to
## scale their detection time (see [method Guard.detection_time_in_light]).
## Builds its own trigger, lamp fixture, OmniLight3D and a darkness overlay
## whose opacity grows as the light drops. Origin = bottom-centre of the zone.

signal light_changed(level: float)

@export var lighting: LightingTuning
## Zone size, m. Depth (z) should cover the play lane.
@export var size: Vector3 = Vector3(12.0, 6.0, 2.2)
@export var lamp_color: Color = Color(1.0, 0.85, 0.6)
@export var starts_on: bool = true
## Index into [member LightingTuning.dim_levels] at start.
@export var start_dim_index: int = 0

var is_on: bool = true
var dim_index: int = 0

var _lamp: OmniLight3D
var _overlay_material: StandardMaterial3D
var _bulb_material: StandardMaterial3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # player layer
	is_on = starts_on
	dim_index = clampi(start_dim_index, 0, lighting.dim_levels.size() - 1)
	_build()
	_apply()
	lighting.changed.connect(_on_lighting_changed) # live edits from the Tuning menu


## Current light level: 0 (off / full dark) to 1 (full light).
func get_light_level() -> float:
	return lighting.dim_levels[dim_index] if is_on else 0.0


## Turns the lamp on or off. Turning on restores the last dim step.
func set_on(on: bool) -> void:
	is_on = on
	_apply()


func toggle() -> void:
	set_on(not is_on)


## Steps to the next dim level (wrapping 25% → 100%). Turns the lamp on if off.
func cycle_dim() -> void:
	dim_index = (dim_index + 1) % lighting.dim_levels.size()
	is_on = true
	_apply()


## Light level for a point covered by zones with [param levels]; uses
## [param ambient] when no zone covers it. The brightest zone wins.
static func combined_level(levels: PackedFloat32Array, ambient: float) -> float:
	if levels.is_empty():
		return ambient
	var best := 0.0
	for level: float in levels:
		best = maxf(best, level)
	return best


func _on_lighting_changed() -> void:
	dim_index = clampi(dim_index, 0, lighting.dim_levels.size() - 1)
	_apply()


func _apply() -> void:
	var level := get_light_level()
	_lamp.light_energy = lighting.lamp_energy * level
	_lamp.visible = level > 0.0
	_overlay_material.albedo_color.a = (1.0 - level) * lighting.darkness_alpha
	_bulb_material.emission_energy_multiplier = 3.0 * level
	_bulb_material.albedo_color = lamp_color if level > 0.0 else Color(0.2, 0.2, 0.2)
	light_changed.emit(level)


func _build() -> void:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = size.y * 0.5
	add_child(shape)

	# Darkness overlay: shades everything in the zone, the player included.
	var overlay_mesh := BoxMesh.new()
	overlay_mesh.size = size
	_overlay_material = StandardMaterial3D.new()
	_overlay_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay_material.albedo_color = Color(0.0, 0.0, 0.02, 0.0)
	overlay_mesh.material = _overlay_material
	var overlay := MeshInstance3D.new()
	overlay.mesh = overlay_mesh
	overlay.position.y = size.y * 0.5
	overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(overlay)

	# Hanging lamp fixture with an emissive bulb.
	var top := size.y - 0.15
	var shade := MeshInstance3D.new()
	var shade_mesh := CylinderMesh.new()
	shade_mesh.top_radius = 0.12
	shade_mesh.bottom_radius = 0.4
	shade_mesh.height = 0.3
	shade.mesh = shade_mesh
	shade.position = Vector3(0.0, top, -0.6)
	add_child(shade)
	var bulb := MeshInstance3D.new()
	var bulb_mesh := SphereMesh.new()
	bulb_mesh.radius = 0.16
	bulb_mesh.height = 0.32
	_bulb_material = StandardMaterial3D.new()
	_bulb_material.emission_enabled = true
	_bulb_material.emission = lamp_color
	bulb_mesh.material = _bulb_material
	bulb.mesh = bulb_mesh
	bulb.position = Vector3(0.0, top - 0.2, -0.6)
	add_child(bulb)

	_lamp = OmniLight3D.new()
	_lamp.light_color = lamp_color
	_lamp.omni_range = maxf(size.x, size.y) * 0.5 + lighting.lamp_range_padding
	_lamp.shadow_enabled = true
	_lamp.position = Vector3(0.0, top - 0.5, 0.5)
	add_child(_lamp)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		(body as Player).enter_light_zone(self)


func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		(body as Player).exit_light_zone(self)

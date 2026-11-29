class_name ColorFloor
extends Node3D
## A glowing floor slab that is solid only while the chameleon wears its color.
##
## The slab is a StaticBody3D on the "color_floor" physics layer (layer 3),
## which only the [Player] collides with. It switches that layer on or off
## whenever the player changes color: wear the floor's color to stand on it;
## any other color and it turns ghostly and you fall through, even if you were
## standing on it. Guards' sight and the tongue ignore it (they use layer 1).
## Call [method setup] with the player. Origin = centre of the slab's top face.

## Physics layer bit for color floors (layer 3).
const COLOR_FLOOR_LAYER := 4

@export var palette: ChromaPalette
@export var color_index: int = 3
## Slab width x depth, m.
@export var floor_size: Vector2 = Vector2(4.4, 4.0)
@export var thickness: float = 0.3

var _body: StaticBody3D
var _material: StandardMaterial3D
var _label: Label3D


func _ready() -> void:
	_build()
	_set_solid(false)


## Binds the floor to [param player]'s color.
func setup(player: Player) -> void:
	player.color_changed.connect(func(index: int) -> void: _set_solid(is_solid_for(index, color_index)))
	_set_solid(is_solid_for(player.color_index, color_index))


## True while the floor carries the player.
func is_solid() -> bool:
	return _body.collision_layer != 0


## Pure rule, unit-testable: the floor is solid for a chameleon of [param player_color].
static func is_solid_for(player_color: int, floor_color: int) -> bool:
	return player_color == floor_color


func _set_solid(solid: bool) -> void:
	_body.collision_layer = COLOR_FLOOR_LAYER if solid else 0
	var color := palette.get_color(color_index)
	_material.albedo_color = Color(color, 0.9 if solid else 0.22)
	_material.emission_energy_multiplier = 0.7 if solid else 0.15
	_label.modulate = Color(color.lightened(0.4), 1.0 if solid else 0.55)


func _build() -> void:
	var color := palette.get_color(color_index)
	_body = StaticBody3D.new()
	_body.collision_mask = 0
	add_child(_body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(floor_size.x, thickness, floor_size.y)
	shape.shape = box
	shape.position.y = -thickness * 0.5
	_body.add_child(shape)
	var mesh := BoxMesh.new()
	mesh.size = box.size
	_material = StandardMaterial3D.new()
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.emission_enabled = true
	_material.emission = color
	mesh.material = _material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position.y = -thickness * 0.5
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	_label = Label3D.new()
	_label.text = "%s floor" % palette.get_color_name(color_index)
	_label.font_size = 36
	_label.pixel_size = 0.005
	_label.outline_size = 8
	_label.position = Vector3(0.0, -thickness - 0.25, floor_size.y * 0.5 + 0.05)
	add_child(_label)

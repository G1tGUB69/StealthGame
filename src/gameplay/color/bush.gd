class_name Bush
extends ColorBox
## A leafy bush (Green or Orange) in the play lane. Being a [ColorBox], the
## [Player] can blend into it (B), but unlike a wall they can keep moving
## (slowly) while blended. Any movement inside a bush rustles: a FAIR noise.
##
## Cover rules while blended in a bush, by color distance to the bush:
## - 0 (same color): hidden from every guard;
## - close ([constant CLOSE_DISTANCE]): normal guards can't see you through the
##   leaves; the [ChromaGuard] still judges the color (detects slowly);
## - further: you stick out, so everyone sees you.
## Origin = bottom-centre at lane depth (z = 0).

## Color steps that still count as cover against normal guards.
const CLOSE_DISTANCE := 1
const LEAF_COUNT := 9

## Bush footprint: width x height, m.
@export var bush_size: Vector2 = Vector2(2.6, 1.3)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # player layer
	panel_size = bush_size # ColorBox fields reused by the player and HUD
	var box := BoxShape3D.new()
	box.size = Vector3(bush_size.x, bush_size.y, reach_depth)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = bush_size.y * 0.5
	add_child(shape)
	_build_foliage()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


## True when blending at [param color_distance] hides the player from every guard.
static func hides_from_all(color_distance: int) -> bool:
	return color_distance == 0


## True when blending at [param color_distance] blocks normal guards' sight
## (the Chroma Guard still applies its color rules).
static func covers_from_normal_guards(color_distance: int) -> bool:
	return color_distance >= 0 and color_distance <= CLOSE_DISTANCE


func _build_foliage() -> void:
	var base := palette.get_color(color_index)
	var leaf_mesh := SphereMesh.new()
	leaf_mesh.radius = 0.5
	leaf_mesh.height = 1.0
	leaf_mesh.radial_segments = 12
	leaf_mesh.rings = 6
	# A fixed, hand-tuned layout (no randomness): a back row, a front row that
	# sits in front of the player (z > 0) so a blended chameleon is half hidden.
	for i: int in LEAF_COUNT:
		var t := float(i) / float(LEAF_COUNT - 1)
		var x := lerpf(-0.5, 0.5, t) * bush_size.x * 0.85
		var front := i % 2 == 0
		var y := bush_size.y * (0.42 + 0.22 * sin(t * PI))
		var z := 0.45 if front else -0.35
		var scale := (0.85 + 0.25 * sin(t * PI)) * bush_size.y * 0.62
		var mat := StandardMaterial3D.new()
		mat.albedo_color = base.lightened(0.1) if front else base.darkened(0.15)
		mat.roughness = 0.9
		mat.emission_enabled = true # stays readable in dim rooms, like the color walls
		mat.emission = base
		mat.emission_energy_multiplier = 0.3
		var leaf := MeshInstance3D.new()
		leaf.mesh = leaf_mesh
		leaf.material_override = mat
		leaf.position = Vector3(x, y, z)
		leaf.scale = Vector3(scale * 1.15, scale, scale)
		add_child(leaf)

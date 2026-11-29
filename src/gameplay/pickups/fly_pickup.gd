class_name FlyPickup
extends Area3D
## A buzzing fly the chameleon eats for life ([member PickupTuning.fly_life]).
## Touch it to eat it; it comes back after [member PickupTuning.fly_respawn_time]
## seconds (0 = never). Builds its own body, flapping wings and trigger.

signal eaten(fly: FlyPickup)

@export var tuning: PickupTuning

var _visual: Node3D
var _wings: Array[MeshInstance3D] = []
var _base_y: float = 0.0
var _time: float = 0.0
var _respawn_timer: float = 0.0
var _available: bool = true


func _ready() -> void:
	add_to_group(&"fly")
	collision_layer = 0
	collision_mask = 2 # player layer
	_base_y = position.y
	_time = randf() * TAU # desynchronise the flies' bobbing (visual only)
	var sphere := SphereShape3D.new()
	sphere.radius = tuning.fly_pickup_radius
	var shape := CollisionShape3D.new()
	shape.shape = sphere
	add_child(shape)
	_build_visual()
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if not _available:
		if tuning.fly_respawn_time > 0.0:
			_respawn_timer -= delta
			if _respawn_timer <= 0.0:
				_set_available(true)
		return
	_time += delta
	position.y = _base_y + sin(_time * 2.5) * tuning.fly_bob_height
	_visual.position.x = sin(_time * 1.7) * 0.15
	var flap := 0.35 + absf(sin(_time * 40.0)) * 0.65
	for wing: MeshInstance3D in _wings:
		wing.scale.y = flap


## True while the fly can be eaten.
func is_available() -> bool:
	return _available


## Eaten by [param player] (touch or tongue): heals and starts the respawn timer.
func eat(player: Player) -> void:
	if not _available:
		return
	player.heal(tuning.fly_life)
	_set_available(false)
	_respawn_timer = tuning.fly_respawn_time
	eaten.emit(self)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		eat(body as Player)


func _set_available(available: bool) -> void:
	_available = available
	visible = available
	set_deferred(&"monitoring", available)


func _build_visual() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.09
	body_mesh.height = 0.14
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.08, 0.1, 0.08)
	body_mat.emission_enabled = true
	body_mat.emission = Color(0.4, 1.0, 0.5)
	body_mat.emission_energy_multiplier = 0.4
	body_mesh.material = body_mat
	var body := MeshInstance3D.new()
	body.mesh = body_mesh
	_visual.add_child(body)
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.9, 0.1, 0.1)
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.035
	eye_mesh.height = 0.07
	eye_mesh.material = eye_mat
	var eye := MeshInstance3D.new()
	eye.mesh = eye_mesh
	eye.position = Vector3(0.08, 0.02, 0.04)
	_visual.add_child(eye)
	var wing_mat := StandardMaterial3D.new()
	wing_mat.albedo_color = Color(0.85, 0.95, 1.0, 0.55)
	wing_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wing_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	wing_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for side: float in [-1.0, 1.0]:
		var wing_mesh := SphereMesh.new()
		wing_mesh.radius = 0.11
		wing_mesh.height = 0.06
		wing_mesh.material = wing_mat
		var wing := MeshInstance3D.new()
		wing.mesh = wing_mesh
		wing.position = Vector3(-0.03 * side, 0.12, 0.0)
		wing.rotation.z = 0.5 * side
		_visual.add_child(wing)
		_wings.append(wing)
	# Soft glow so flies stay findable in dark rooms.
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.5, 1.0, 0.6)
	glow.light_energy = 0.4
	glow.omni_range = 1.2
	_visual.add_child(glow)

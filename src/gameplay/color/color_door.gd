class_name ColorDoor
extends Node3D
## A solid door that only opens for a chameleon wearing its exact color.
##
## The door panel is a StaticBody3D on the world layer, so it blocks the
## player and the guards' line of sight. When the [Player] is in reach
## wearing [member color_index], the panel slides up into its housing (a SMALL
## noise as it starts). It stays open while the player is near and closes
## [member ColorDoorTuning.close_delay] seconds after they leave. It never
## closes while the player is in reach, so it can't shut on them.
## Origin = floor point at lane depth (z = 0).

signal opened(door: ColorDoor)

@export var palette: ChromaPalette
## Palette index the chameleon must wear to open the door.
@export var color_index: int = 4
@export var tuning: ColorDoorTuning
## Height of the doorway, m.
@export var door_height: float = 3.2
## Depth of the door across the play lane, m (matches the platforms).
@export var door_depth: float = 4.0

## 0 = shut, 1 = fully open.
var progress: float = 0.0

var _player: Player
var _close_timer: float = 0.0
var _panel: StaticBody3D


func _ready() -> void:
	_build()


func _physics_process(delta: float) -> void:
	var matches := _player != null and can_open(_player.color_index, color_index)
	if matches:
		_close_timer = tuning.close_delay
	elif _close_timer > 0.0 and _player == null:
		_close_timer -= delta
	var target := 0.0
	if matches or (_close_timer > 0.0 and progress > 0.0):
		target = 1.0 # opens only for a matching player; the timer only holds it open
	if _player != null and not matches:
		target = progress # never move onto the player (e.g. they changed color in the doorway)
	var was_shut := progress <= 0.0
	progress = step_progress(progress, target, delta, tuning.open_time)
	if was_shut and progress > 0.0 and _player != null:
		_player.make_noise(StealthNoise.Loudness.SMALL) # the panel starts sliding
		opened.emit(self)
	_panel.position.y = progress * door_height


## Display name of the required color.
func get_color_name() -> String:
	return palette.get_color_name(color_index)


## True when a chameleon wearing [param player_color] may pass a door of [param door_color].
static func can_open(player_color: int, door_color: int) -> bool:
	return player_color == door_color


## Moves [param progress] toward [param target] at a speed that takes
## [param open_time] seconds for a full open or close.
static func step_progress(progress: float, target: float, delta: float, open_time: float) -> float:
	return move_toward(progress, target, delta / maxf(open_time, 0.01))


func _build() -> void:
	var color := palette.get_color(color_index)
	_panel = StaticBody3D.new()
	_panel.collision_layer = 1 # world: blocks the player and guards' sight
	_panel.collision_mask = 0
	add_child(_panel)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, door_height, door_depth)
	shape.shape = box
	shape.position.y = door_height * 0.5
	_panel.add_child(shape)
	var panel_mat := StandardMaterial3D.new()
	panel_mat.albedo_color = color
	panel_mat.emission_enabled = true
	panel_mat.emission = color
	panel_mat.emission_energy_multiplier = 0.35
	_add_box(_panel, Vector3(0.5, door_height, door_depth - 0.2), Vector3(0.0, door_height * 0.5, 0.0), panel_mat)
	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = color.lightened(0.45)
	stripe_mat.emission_enabled = true
	stripe_mat.emission = color.lightened(0.3)
	stripe_mat.emission_energy_multiplier = 0.6
	for y: float in [0.3, 0.5, 0.7]:
		_add_box(_panel, Vector3(0.56, 0.08, door_depth - 0.1), Vector3(0.0, door_height * y, 0.0), stripe_mat)

	# Housing above the doorway: the panel slides up into it.
	var housing_mat := StandardMaterial3D.new()
	housing_mat.albedo_color = Color(0.16, 0.17, 0.22)
	housing_mat.roughness = 0.8
	_add_box(self, Vector3(0.9, door_height + 0.3, door_depth + 0.2),
		Vector3(0.0, door_height * 1.5 + 0.15, 0.0), housing_mat)
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = color
	trim_mat.emission_enabled = true
	trim_mat.emission = color
	trim_mat.emission_energy_multiplier = 0.8
	_add_box(self, Vector3(0.95, 0.12, door_depth + 0.25), Vector3(0.0, door_height + 0.06, 0.0), trim_mat)
	var sign := Label3D.new()
	sign.text = "%s door" % get_color_name()
	sign.font_size = 44
	sign.pixel_size = 0.006
	sign.outline_size = 10
	sign.modulate = color.lightened(0.35)
	sign.position = Vector3(0.0, door_height + 0.45, door_depth * 0.5 + 0.12)
	add_child(sign)

	var reach := Area3D.new()
	reach.collision_layer = 0
	reach.collision_mask = 2 # player
	var reach_shape := CollisionShape3D.new()
	var reach_box := BoxShape3D.new()
	reach_box.size = Vector3(tuning.reach_width, 2.4, 3.0)
	reach_shape.shape = reach_box
	reach_shape.position.y = 1.2
	reach.add_child(reach_shape)
	add_child(reach)
	reach.body_entered.connect(_on_body_entered)
	reach.body_exited.connect(_on_body_exited)


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		_player = body as Player
		_player.enter_door(self)


func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		(body as Player).exit_door(self)
		_player = null

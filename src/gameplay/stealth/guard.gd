class_name Guard
extends Node3D
## Patrolling guard with a forward vision cone.
##
## Walks back and forth [member patrol_half_width] metres around its start X.
## Seeing the player fills [member suspicion]; when it reaches 1 the guard
## emits [signal player_spotted]. A crate or wall between eye and player
## blocks sight. Set [member patrol_half_width] to 0 for a stationary sentry.

signal player_spotted(guard: Guard)

const CONE_SEGMENTS := 16

@export var tuning: GuardTuning
## Metres walked either side of the start position. 0 = sentry.
@export var patrol_half_width: float = 4.0
## Initial facing: 1 = right, -1 = left.
@export_enum("Left:-1", "Right:1") var start_facing: int = 1

## Injected by the level.
var player: Player
## 0..1 detection meter.
var suspicion: float = 0.0

var _dir: int = 1
var _origin_x: float = 0.0
var _wait_timer: float = 0.0
var _cone_material: StandardMaterial3D

@onready var _visual: Node3D = $Visual
@onready var _cone: MeshInstance3D = $VisionCone


func _ready() -> void:
	_origin_x = global_position.x
	_dir = -1 if start_facing < 0 else 1
	_build_cone()
	_apply_facing()
	tuning.changed.connect(_build_cone) # live edits from the Tuning menu


func _physics_process(delta: float) -> void:
	if suspicion <= 0.0:
		_patrol(delta) # guards freeze and stare while suspicious
	var time_to_detect := INF
	if can_see_player():
		time_to_detect = detection_time_in_light(current_detection_time(),
			player.get_light_level(), tuning.light_exponent, tuning.dark_threshold)
	if is_finite(time_to_detect):
		suspicion = minf(suspicion + delta / maxf(time_to_detect, 0.01), 1.0)
	else:
		suspicion = maxf(suspicion - delta * tuning.suspicion_decay_rate, 0.0)
	_cone_material.albedo_color = tuning.cone_color_calm.lerp(tuning.cone_color_alert, suspicion)
	if suspicion >= 1.0:
		suspicion = 0.0
		player_spotted.emit(self)


## True when the player is in range, inside the cone, not hidden and in line of sight.
func can_see_player() -> bool:
	if player == null or player.is_hidden():
		return false
	var eye := global_position + Vector3.UP * tuning.eye_height
	var target := player.get_center()
	var to_player := target - eye
	var view_range := tuning.view_distance
	if player.is_crouching:
		view_range *= tuning.crouch_view_multiplier
	if to_player.length() > view_range:
		return false
	if not is_in_view_cone(Vector3(_dir, 0.0, 0.0), to_player, tuning.view_half_angle_deg):
		return false
	var query := PhysicsRayQueryParameters3D.create(eye, target, tuning.sight_blocking_mask)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Seconds of continuous sight needed to catch the visible player right now.
## [constant @GDScript.INF] means the player cannot be detected. Override in
## subclasses (see [ChromaGuard]).
func current_detection_time() -> float:
	return tuning.detection_time


## Scales a detection time by the light on the player. Dimmer light =
## slower detection: [code]base / light^exponent[/code], so 50% light doubles
## the time and 25% quadruples it (exponent 1). At or below
## [param dark_threshold] the player cannot be detected ([constant @GDScript.INF]).
static func detection_time_in_light(base_time: float, light: float, exponent: float,
		dark_threshold: float) -> float:
	if light <= dark_threshold or is_inf(base_time):
		return INF
	return base_time / pow(minf(light, 1.0), exponent)


## Pure cone test, unit-testable. [param forward] and [param to_target] need not be normalised.
static func is_in_view_cone(forward: Vector3, to_target: Vector3, half_angle_deg: float) -> bool:
	if to_target.is_zero_approx():
		return true
	return rad_to_deg(forward.angle_to(to_target)) <= half_angle_deg


func _patrol(delta: float) -> void:
	if _wait_timer > 0.0:
		_wait_timer -= delta
		return
	if patrol_half_width <= 0.0:
		return
	global_position.x += _dir * tuning.walk_speed * delta
	var offset := global_position.x - _origin_x
	if absf(offset) >= patrol_half_width and signf(offset) == float(_dir):
		global_position.x = _origin_x + _dir * patrol_half_width
		_dir = -_dir
		_wait_timer = tuning.turn_pause
		_apply_facing()


func _apply_facing() -> void:
	var yaw := 0.0 if _dir > 0 else PI
	_visual.rotation.y = yaw
	_cone.rotation.y = yaw


func _build_cone() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := deg_to_rad(tuning.view_half_angle_deg)
	var r := tuning.view_distance
	for i: int in CONE_SEGMENTS:
		var a0 := lerpf(-half, half, float(i) / CONE_SEGMENTS)
		var a1 := lerpf(-half, half, float(i + 1) / CONE_SEGMENTS)
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(Vector3(cos(a0), sin(a0), 0.0) * r)
		st.add_vertex(Vector3(cos(a1), sin(a1), 0.0) * r)
	_cone.mesh = st.commit()
	if _cone_material == null:
		_cone_material = StandardMaterial3D.new()
		_cone_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_cone_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cone_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cone_material.albedo_color = tuning.cone_color_calm
		_cone.material_override = _cone_material
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cone.position = Vector3.UP * tuning.eye_height

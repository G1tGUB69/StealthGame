class_name Guard
extends Node3D
## Patrolling guard with a forward vision cone.
##
## Walks back and forth [member patrol_half_width] metres around its start X.
## Seeing the player fills [member suspicion]; when it reaches 1 the guard
## emits [signal player_spotted]. A crate or wall between eye and player
## blocks sight. Set [member patrol_half_width] to 0 for a stationary sentry.
##
## Guards also [b]hear[/b] the player: a noise inside the hearing zone for its
## loudness ([method GuardTuning.hearing_radius_for]) adds suspicion, turns
## the guard toward the sound and shows a "?" mark (see [method hear_noise]).
## Hearing ignores light: guards hear you in the dark.

signal player_spotted(guard: Guard)
signal heard_noise(guard: Guard, loudness: int)

const CONE_SEGMENTS := 16
const RING_SEGMENTS := 48
const RING_COLORS: Array[Color] = [Color(0.78, 0.82, 0.92, 0.8), Color(0.5, 0.85, 1.0, 0.8), Color(1.0, 0.85, 0.3, 0.8), Color(1.0, 0.45, 0.25, 0.8)]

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
var _heard_timer: float = 0.0
var _question_mark: Label3D
var _hearing_rings: MeshInstance3D

@onready var _visual: Node3D = $Visual
@onready var _cone: MeshInstance3D = $VisionCone


func _ready() -> void:
	_origin_x = global_position.x
	_dir = -1 if start_facing < 0 else 1
	_build_cone()
	_build_question_mark()
	_build_hearing_rings()
	_apply_facing()
	tuning.changed.connect(_on_tuning_changed) # live edits from the Tuning menu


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
	if _heard_timer > 0.0:
		_heard_timer -= delta
		_question_mark.visible = _heard_timer > 0.0
	if suspicion >= 1.0:
		suspicion = 0.0
		player_spotted.emit(self)


## Reacts to a noise at [param noise_position] of [param loudness]
## ([enum StealthNoise.Loudness]). If it is inside this guard's hearing zone for that
## loudness: adds suspicion, turns toward the sound and shows "?".
## Returns true when heard.
func hear_noise(noise_position: Vector3, loudness: int) -> bool:
	var ear := global_position + Vector3.UP * tuning.eye_height
	if not can_hear(ear, noise_position, tuning.hearing_radius_for(loudness)):
		return false
	suspicion = minf(suspicion + tuning.hearing_suspicion_for(loudness), 1.0)
	var dx := noise_position.x - global_position.x
	if absf(dx) > 0.1 and int(signf(dx)) != _dir:
		_dir = int(signf(dx))
		_apply_facing()
	_heard_timer = tuning.heard_mark_time
	_question_mark.visible = true
	heard_noise.emit(self, loudness)
	return true


## Shows the "?" mark without adding suspicion or turning (e.g. a tongue tap).
func show_question_mark() -> void:
	_heard_timer = tuning.heard_mark_time
	_question_mark.visible = true


## World point of the guard's body centre (tongue target).
func get_body_center() -> Vector3:
	return global_position + Vector3.UP * 1.0


## Pure hearing test: is [param noise] within [param radius] of [param ear]?
static func can_hear(ear: Vector3, noise: Vector3, radius: float) -> bool:
	return ear.distance_to(noise) <= radius


## Shows or hides this guard's three hearing zones (small/fair/big).
func set_hearing_zones_visible(zones_visible: bool) -> void:
	_hearing_rings.visible = zones_visible


## True when the player is in range, inside the cone, not hidden and in line of sight.
func can_see_player() -> bool:
	if player == null or player.is_hidden():
		return false
	if player.is_bush_covered() and not sees_through_bush_cover():
		return false # leaves hide a close-colored chameleon from normal guards
	var eye := global_position + Vector3.UP * tuning.eye_height
	var target := player.get_center()
	var to_player := target - eye
	var view_range := tuning.view_distance
	if player.is_crawling:
		view_range *= tuning.crawl_view_multiplier
	elif player.is_crouching:
		view_range *= tuning.crouch_view_multiplier
	if to_player.length() > view_range:
		return false
	if not is_in_view_cone(Vector3(_dir, 0.0, 0.0), to_player, tuning.view_half_angle_deg):
		return false
	var query := PhysicsRayQueryParameters3D.create(eye, target, tuning.sight_blocking_mask)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Normal guards can't see a chameleon blended in a bush of a close color.
## Override to return true for guards that judge color (see [ChromaGuard]).
func sees_through_bush_cover() -> bool:
	return false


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


func _on_tuning_changed() -> void:
	_build_cone()
	_build_hearing_rings()


func _build_question_mark() -> void:
	_question_mark = Label3D.new()
	_question_mark.text = "?"
	_question_mark.font_size = 96
	_question_mark.pixel_size = 0.008
	_question_mark.outline_size = 16
	_question_mark.modulate = Color(1.0, 0.9, 0.3)
	_question_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_question_mark.position = Vector3.UP * (tuning.eye_height + 0.9)
	_question_mark.visible = false
	add_child(_question_mark)


func _build_hearing_rings() -> void:
	if _hearing_rings == null:
		_hearing_rings = MeshInstance3D.new()
		_hearing_rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hearing_rings.visible = false
		add_child(_hearing_rings)
	var mesh := ArrayMesh.new()
	for loudness: int in [StealthNoise.Loudness.TINY, StealthNoise.Loudness.SMALL, StealthNoise.Loudness.FAIR, StealthNoise.Loudness.BIG]:
		var r := tuning.hearing_radius_for(loudness)
		var points := PackedVector3Array()
		for i: int in RING_SEGMENTS + 1:
			var a := TAU * i / RING_SEGMENTS
			points.append(Vector3(cos(a) * r, sin(a) * r, 0.0))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINE_STRIP, arrays)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = RING_COLORS[loudness]
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	_hearing_rings.mesh = mesh
	_hearing_rings.position = Vector3.UP * tuning.eye_height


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

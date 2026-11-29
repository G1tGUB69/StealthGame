class_name Player
extends CharacterBody3D
## Side-scrolling stealth character: run, jump, crouch, hide in shadow,
## change color and blend into colored walls.
##
## Movement is locked to the X/Y plane. The player is hidden from all guards
## when crouching inside a [ShadowZone]. Pressing [code]blend[/code] while
## touching a [ColorBox] presses the body into the wall; [ChromaGuard]s then
## judge the player by how well [member color_index] matches the box.

signal crouch_changed(is_crouching: bool)
signal hidden_changed(is_hidden: bool)
signal color_changed(index: int)
## [param box] is null when unblending.
signal blend_changed(is_blended: bool, box: ColorBox)
## Blend was pressed with no colored wall in reach.
signal blend_failed
## Light at the player's position changed (0 = full dark, 1 = full light).
signal light_level_changed(level: float)
## A [LightSwitch] came into or went out of reach (null = none in reach).
signal switch_in_reach_changed(light_switch: LightSwitch)
## The player made a sound at [param position] ([enum StealthNoise.Loudness]).
signal noise_made(position: Vector3, loudness: int)
signal respawned

@export var tuning: PlayerTuning
@export var palette: ChromaPalette

var is_crouching: bool = false
var is_blended: bool = false
## Index into [member palette].
var color_index: int = 0
## +1 facing right, -1 facing left.
var facing: int = 1
var spawn_position: Vector3
## Light level where no [LightZone] covers the player. Injected by the level.
var ambient_light_level: float = 1.0
## Current light level at the player (see [method get_light_level]).
var light_level: float = 1.0

var _shadow_zone_count: int = 0
var _light_zones: Array[LightZone] = []
var _zone_levels: PackedFloat32Array = PackedFloat32Array()
var _switches: Array[LightSwitch] = []
var _step_timer: float = 0.0
var _was_on_floor: bool = true
var _color_boxes: Array[ColorBox] = []
var _blend_box: ColorBox
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _was_hidden: bool = false
var _capsule: CapsuleShape3D
var _body_material: StandardMaterial3D

@onready var _shape_node: CollisionShape3D = $CollisionShape3D
@onready var _visual: Node3D = $Visual
## Every mesh under this node is chameleon skin and takes the current color.
@onready var _skin: Node3D = $Visual/Skin


func _ready() -> void:
	spawn_position = global_position
	_capsule = _shape_node.shape as CapsuleShape3D
	_body_material = StandardMaterial3D.new()
	_body_material.roughness = 0.55
	_body_material.emission_enabled = true
	_body_material.emission_energy_multiplier = tuning.skin_emission_energy
	for part: Node in _skin.get_children():
		if part is MeshInstance3D:
			(part as MeshInstance3D).material_override = _body_material
	_set_body_height(tuning.stand_height)
	set_color_index(tuning.start_color_index)


func _physics_process(delta: float) -> void:
	_apply_gravity(delta)
	_update_timers(delta)

	var axis := Input.get_axis(&"move_left", &"move_right")
	var light_switch := get_switch_in_reach()
	if light_switch != null:
		if Input.is_action_just_pressed(&"interact"):
			light_switch.toggle()
		elif Input.is_action_just_pressed(&"dim_light"):
			light_switch.cycle_dim()
	if Input.is_action_just_pressed(&"blend"):
		toggle_blend()
	elif is_blended and (not is_zero_approx(axis) or Input.is_action_just_pressed(&"jump")):
		unblend()

	if is_blended:
		velocity.x = 0.0
		_jump_buffer_timer = 0.0
	else:
		_update_crouch(Input.is_action_pressed(&"crouch"))
		var max_speed := tuning.crouch_speed if is_crouching else tuning.run_speed
		var accel := tuning.ground_accel if is_on_floor() else tuning.air_accel
		velocity.x = move_toward(velocity.x, axis * max_speed, accel * delta)
		if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and not is_crouching:
			velocity.y = tuning.jump_velocity
			_jump_buffer_timer = 0.0
			_coyote_timer = 0.0
			make_noise(StealthNoise.Loudness.BIG) # jump
		if Input.is_action_just_released(&"jump") and velocity.y > 0.0:
			velocity.y *= tuning.jump_cut_multiplier
		if not is_zero_approx(axis):
			facing = 1 if axis > 0.0 else -1
			_visual.rotation.y = 0.0 if facing > 0 else PI
	velocity.z = 0.0

	var fall_speed := -velocity.y
	move_and_slide()
	if is_on_floor() and not _was_on_floor and is_loud_landing(fall_speed, tuning.landing_noise_min_speed):
		make_noise(StealthNoise.Loudness.BIG) # hard landing
	_was_on_floor = is_on_floor()
	_update_footsteps(delta)

	if global_position.y < tuning.kill_height:
		respawn()
	_update_hidden()
	_update_light_level()


## Light level at the player: the brightest [LightZone] covering them, or
## [member ambient_light_level] outside every zone. 0 = full dark.
func get_light_level() -> float:
	return light_level


## Called by [LightZone] on enter.
func enter_light_zone(zone: LightZone) -> void:
	if not _light_zones.has(zone):
		_light_zones.append(zone)
	_update_light_level()


## Called by [LightZone] on exit.
func exit_light_zone(zone: LightZone) -> void:
	_light_zones.erase(zone)
	_update_light_level()


## The light switch the player can use right now, or null.
func get_switch_in_reach() -> LightSwitch:
	return null if _switches.is_empty() else _switches.back()


## Called by [LightSwitch] on enter.
func enter_switch(light_switch: LightSwitch) -> void:
	if not _switches.has(light_switch):
		_switches.append(light_switch)
	switch_in_reach_changed.emit(get_switch_in_reach())


## Called by [LightSwitch] on exit.
func exit_switch(light_switch: LightSwitch) -> void:
	_switches.erase(light_switch)
	switch_in_reach_changed.emit(get_switch_in_reach())


## True while every guard is unable to see the player (crouched in shadow).
func is_hidden() -> bool:
	return is_crouching and _shadow_zone_count > 0


## True while overlapping at least one [ShadowZone].
func is_in_shadow() -> bool:
	return _shadow_zone_count > 0


## World-space centre of the body, used as the guards' sight target.
func get_center() -> Vector3:
	return global_position + Vector3.UP * (_capsule.height * 0.5)


## Sets the body color to [param index] of [member palette].
func set_color_index(index: int) -> void:
	color_index = wrapi(index, 0, palette.count())
	_body_material.albedo_color = palette.get_color(color_index)
	_body_material.emission = palette.get_color(color_index)
	color_changed.emit(color_index)


## The wall the player is blended into, or null.
func get_blend_box() -> ColorBox:
	return _blend_box if is_blended else null


## Palette steps between the player's color and the wall they are blended
## into. -1 when not blended (no camouflage at all).
func get_blend_color_distance() -> int:
	if not is_blended or _blend_box == null:
		return -1
	return palette.distance(color_index, _blend_box.color_index)


## Blends into the nearest touched [ColorBox], or unblends if already blended.
func toggle_blend() -> void:
	if is_blended:
		unblend()
	elif _color_boxes.is_empty():
		blend_failed.emit()
	else:
		_blend_into(_color_boxes.back())


## Steps out of the wall (a SMALL noise unless [param silent]).
func unblend(silent: bool = false) -> void:
	if not is_blended:
		return
	is_blended = false
	_blend_box = null
	_visual.position.z = 0.0
	_visual.scale.z = 1.0
	blend_changed.emit(false, null)
	if not silent:
		make_noise(StealthNoise.Loudness.SMALL)


## Emits [signal noise_made] at the body centre.
func make_noise(loudness: StealthNoise.Loudness) -> void:
	noise_made.emit(get_center(), loudness)


## Loudness of a footstep in the current state, or -1 for silent.
## Running = FAIR, crouch-walking = SMALL, standing/airborne/blended = silent.
static func footstep_loudness(on_floor: bool, crouching: bool, blended: bool,
		speed_x: float, min_speed: float) -> int:
	if not on_floor or blended or absf(speed_x) < min_speed:
		return -1
	return StealthNoise.Loudness.SMALL if crouching else StealthNoise.Loudness.FAIR


## True when touching down at [param fall_speed] (m/s, positive = down) is a BIG landing.
static func is_loud_landing(fall_speed: float, min_speed: float) -> bool:
	return fall_speed >= min_speed


## Called by [ShadowZone] on enter.
func enter_shadow() -> void:
	_shadow_zone_count += 1


## Called by [ShadowZone] on exit.
func exit_shadow() -> void:
	_shadow_zone_count = maxi(_shadow_zone_count - 1, 0)


## Called by [ColorBox] when the player comes within reach of it.
func enter_color_box(box: ColorBox) -> void:
	if not _color_boxes.has(box):
		_color_boxes.append(box)


## Called by [ColorBox] when the player leaves it.
func exit_color_box(box: ColorBox) -> void:
	_color_boxes.erase(box)
	if box == _blend_box:
		unblend()


## Sends the player back to [member spawn_position].
func respawn() -> void:
	unblend(true)
	global_position = spawn_position
	velocity = Vector3.ZERO
	respawned.emit()


func _blend_into(box: ColorBox) -> void:
	_update_crouch(false)
	is_blended = true
	_blend_box = box
	velocity.x = 0.0
	_visual.position.z = tuning.blend_depth
	_visual.scale.z = tuning.blend_flatten
	blend_changed.emit(true, box)
	make_noise(StealthNoise.Loudness.SMALL)


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		return
	var g := tuning.gravity
	if velocity.y < 0.0:
		g *= tuning.fall_gravity_multiplier
	velocity.y = maxf(velocity.y - g * delta, -tuning.max_fall_speed)


func _update_timers(delta: float) -> void:
	_coyote_timer = tuning.coyote_time if is_on_floor() else maxf(_coyote_timer - delta, 0.0)
	if Input.is_action_just_pressed(&"jump"):
		_jump_buffer_timer = tuning.jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)


func _update_crouch(wants_crouch: bool) -> void:
	if wants_crouch == is_crouching:
		return
	if not wants_crouch and not _can_stand():
		return # ceiling overhead: stay crouched
	is_crouching = wants_crouch
	_set_body_height(tuning.crouch_height if is_crouching else tuning.stand_height)
	crouch_changed.emit(is_crouching)
	if is_crouching:
		make_noise(StealthNoise.Loudness.SMALL) # crouching down


func _update_footsteps(delta: float) -> void:
	var loudness := footstep_loudness(is_on_floor(), is_crouching, is_blended,
		velocity.x, tuning.step_min_speed)
	if loudness < 0:
		_step_timer = 0.0 # the first step after starting to move sounds at once
		return
	_step_timer -= delta
	if _step_timer <= 0.0:
		make_noise(loudness)
		_step_timer = tuning.crouch_step_interval if loudness == StealthNoise.Loudness.SMALL else tuning.run_step_interval


func _can_stand() -> bool:
	return not test_move(global_transform, Vector3.UP * (tuning.stand_height - tuning.crouch_height))


func _set_body_height(height: float) -> void:
	_capsule.height = height
	_shape_node.position.y = height * 0.5
	_visual.scale.y = height / tuning.stand_height


func _update_light_level() -> void:
	_zone_levels.resize(_light_zones.size()) # reused buffer, no per-frame allocation
	for i: int in _light_zones.size():
		_zone_levels[i] = _light_zones[i].get_light_level()
	var level := LightZone.combined_level(_zone_levels, ambient_light_level)
	if not is_equal_approx(level, light_level):
		light_level = level
		light_level_changed.emit(level)


func _update_hidden() -> void:
	var hidden := is_hidden()
	if hidden != _was_hidden:
		_was_hidden = hidden
		hidden_changed.emit(hidden)

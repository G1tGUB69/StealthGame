class_name Player
extends CharacterBody3D
## Side-scrolling stealth character: run, jump, crouch, hide in shadow.
##
## Movement is locked to the X/Y plane. The player is hidden from guards when
## crouching inside at least one [ShadowZone].

signal crouch_changed(is_crouching: bool)
signal hidden_changed(is_hidden: bool)
signal respawned

@export var tuning: PlayerTuning

var is_crouching: bool = false
## +1 facing right, -1 facing left.
var facing: int = 1
var spawn_position: Vector3

var _shadow_zone_count: int = 0
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _was_hidden: bool = false
var _capsule: CapsuleShape3D

@onready var _shape_node: CollisionShape3D = $CollisionShape3D
@onready var _visual: Node3D = $Visual


func _ready() -> void:
	spawn_position = global_position
	_capsule = _shape_node.shape as CapsuleShape3D
	_set_body_height(tuning.stand_height)


func _physics_process(delta: float) -> void:
	_apply_gravity(delta)
	_update_timers(delta)
	_update_crouch(Input.is_action_pressed(&"crouch"))

	var axis := Input.get_axis(&"move_left", &"move_right")
	var max_speed := tuning.crouch_speed if is_crouching else tuning.run_speed
	var accel := tuning.ground_accel if is_on_floor() else tuning.air_accel
	velocity.x = move_toward(velocity.x, axis * max_speed, accel * delta)
	velocity.z = 0.0

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and not is_crouching:
		velocity.y = tuning.jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
	if Input.is_action_just_released(&"jump") and velocity.y > 0.0:
		velocity.y *= tuning.jump_cut_multiplier

	if not is_zero_approx(axis):
		facing = 1 if axis > 0.0 else -1
		_visual.rotation.y = 0.0 if facing > 0 else PI

	move_and_slide()

	if global_position.y < tuning.kill_height:
		respawn()
	_update_hidden()


## True while the guards cannot see the player at all.
func is_hidden() -> bool:
	return is_crouching and _shadow_zone_count > 0


## True while overlapping at least one [ShadowZone].
func is_in_shadow() -> bool:
	return _shadow_zone_count > 0


## World-space centre of the body, used as the guards' sight target.
func get_center() -> Vector3:
	return global_position + Vector3.UP * (_capsule.height * 0.5)


## Called by [ShadowZone] on enter.
func enter_shadow() -> void:
	_shadow_zone_count += 1


## Called by [ShadowZone] on exit.
func exit_shadow() -> void:
	_shadow_zone_count = maxi(_shadow_zone_count - 1, 0)


## Sends the player back to [member spawn_position].
func respawn() -> void:
	global_position = spawn_position
	velocity = Vector3.ZERO
	respawned.emit()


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


func _can_stand() -> bool:
	return not test_move(global_transform, Vector3.UP * (tuning.stand_height - tuning.crouch_height))


func _set_body_height(height: float) -> void:
	_capsule.height = height
	_shape_node.position.y = height * 0.5
	_visual.scale.y = height / tuning.stand_height


func _update_hidden() -> void:
	var hidden := is_hidden()
	if hidden != _was_hidden:
		_was_hidden = hidden
		hidden_changed.emit(hidden)

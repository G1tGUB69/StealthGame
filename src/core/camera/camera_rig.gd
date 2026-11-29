class_name CameraRig
extends Node3D
## Horizontal-scrolling side-view camera for a 2.5D level.
##
## The rig node sits on the focus point and is rotated by the X/Y/Z angles;
## its [Camera3D] child sits [member CameraSettings.zoom] metres back along
## the rig's local +Z, so every angle orbits around the focus point.
## Focus is either the character (with look-ahead and a vertical dead zone)
## or one of the level's anchors ([Marker3D] nodes in [constant ANCHOR_GROUP]).

## Emitted whenever any setting changes, from the menu or from shortcuts.
signal settings_changed(settings: CameraSettings)

const ANCHOR_GROUP := &"camera_anchor"
const USER_SETTINGS_PATH := "user://camera_settings.cfg"

## Designer defaults. Never modified at runtime; [member settings] is a copy.
@export var default_settings: CameraSettings
## The node followed in [enum CameraSettings.LockMode] CHARACTER mode.
@export var target: Node3D
## Load and save the player's options at [constant USER_SETTINGS_PATH].
@export var persist_settings: bool = true

## Live settings. Edit fields, then call [method notify_settings_changed].
var settings: CameraSettings
## Anchors found in the level, in scene-tree order.
var anchors: Array[Node3D] = []

var _focus: Vector3 = Vector3.ZERO

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # keeps responding while the menu pauses the game
	settings = default_settings.duplicate() as CameraSettings
	if persist_settings:
		settings.load_from_file(USER_SETTINGS_PATH)
	refresh_anchors()
	snap_to_focus()


func _process(delta: float) -> void:
	_focus = _step_focus(_focus, delta)
	_apply_view()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"camera_zoom_in"):
		settings.zoom -= settings.zoom_step
		notify_settings_changed()
	elif event.is_action_pressed(&"camera_zoom_out"):
		settings.zoom += settings.zoom_step
		notify_settings_changed()
	elif event.is_action_pressed(&"toggle_camera_lock"):
		set_lock_mode(CameraSettings.LockMode.ANCHOR
			if settings.lock_mode == CameraSettings.LockMode.CHARACTER
			else CameraSettings.LockMode.CHARACTER)
	elif event.is_action_pressed(&"cycle_camera_anchor") and not anchors.is_empty():
		settings.anchor_index = (settings.anchor_index + 1) % anchors.size()
		set_lock_mode(CameraSettings.LockMode.ANCHOR)


## Rescans the scene for nodes in [constant ANCHOR_GROUP].
func refresh_anchors() -> void:
	anchors.clear()
	for node: Node in get_tree().get_nodes_in_group(ANCHOR_GROUP):
		if node is Node3D:
			anchors.append(node as Node3D)


## Display names of the anchors, matching [member anchors] order.
func get_anchor_names() -> PackedStringArray:
	var names := PackedStringArray()
	for anchor: Node3D in anchors:
		names.append(String(anchor.name))
	return names


## The anchor currently selected, or null when the level has none.
func get_current_anchor() -> Node3D:
	if anchors.is_empty():
		return null
	return anchors[clampi(settings.anchor_index, 0, anchors.size() - 1)]


## Switches between following the character and holding on an anchor.
func set_lock_mode(mode: CameraSettings.LockMode) -> void:
	if mode == CameraSettings.LockMode.ANCHOR and anchors.is_empty():
		mode = CameraSettings.LockMode.CHARACTER
	settings.lock_mode = mode
	notify_settings_changed()
	save_user_settings()


## Clamps values, refreshes the view and tells listeners (e.g. the menu).
func notify_settings_changed() -> void:
	settings.clamp_values()
	_apply_view()
	settings_changed.emit(settings)


## Restores the player-facing options to the designer defaults.
func reset_to_defaults() -> void:
	settings.copy_user_values_from(default_settings)
	notify_settings_changed()
	save_user_settings()


## Persists the player-facing options (no-op when [member persist_settings] is off).
func save_user_settings() -> void:
	if persist_settings:
		settings.save_to_file(USER_SETTINGS_PATH)


## Jumps straight to the desired focus with no smoothing (spawn, respawn).
func snap_to_focus() -> void:
	_focus = _desired_focus_raw()
	_apply_view()


## Pure follow step for CHARACTER mode. Static so it can be unit-tested.
## [param target_pos] is the character's feet; [param velocity_x] drives look-ahead.
static func compute_follow_focus(current: Vector3, target_pos: Vector3, velocity_x: float,
		s: CameraSettings, delta: float) -> Vector3:
	var lead := clampf(velocity_x / maxf(s.look_ahead_reference_speed, 0.01), -1.0, 1.0)
	var desired_x := target_pos.x + s.look_ahead * lead
	var desired_y := target_pos.y + s.focus_height_offset
	var y_goal := current.y
	var dy := desired_y - current.y
	if absf(dy) > s.vertical_dead_zone:
		y_goal = desired_y - signf(dy) * s.vertical_dead_zone
	return Vector3(
		lerpf(current.x, desired_x, smoothing_weight(s.horizontal_smoothing, delta)),
		lerpf(current.y, y_goal, smoothing_weight(s.vertical_smoothing, delta)),
		target_pos.z)


## Frame-rate independent lerp weight for an exponential catch-up [param rate] (1/s).
static func smoothing_weight(rate: float, delta: float) -> float:
	if rate <= 0.0:
		return 1.0
	return 1.0 - exp(-rate * delta)


func _step_focus(current: Vector3, delta: float) -> Vector3:
	var anchor := get_current_anchor()
	if settings.lock_mode == CameraSettings.LockMode.ANCHOR and anchor != null:
		return current.lerp(anchor.global_position,
			smoothing_weight(settings.anchor_smoothing, delta))
	if target == null:
		return current
	var velocity_x := 0.0
	if target is CharacterBody3D:
		velocity_x = (target as CharacterBody3D).velocity.x
	return compute_follow_focus(current, target.global_position, velocity_x, settings, delta)


func _desired_focus_raw() -> Vector3:
	var anchor := get_current_anchor()
	if settings.lock_mode == CameraSettings.LockMode.ANCHOR and anchor != null:
		return anchor.global_position
	if target != null:
		return target.global_position + Vector3.UP * settings.focus_height_offset
	return global_position


func _apply_view() -> void:
	global_position = _focus
	rotation_degrees = Vector3(settings.angle_x, settings.angle_y, settings.angle_z)
	camera.position = Vector3(0.0, 0.0, settings.zoom)
	camera.rotation = Vector3.ZERO
	camera.fov = settings.fov

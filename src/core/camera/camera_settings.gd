class_name CameraSettings
extends Resource
## Tunable values for [CameraRig].
##
## Designer defaults live in res://assets/data/camera/default_camera_settings.tres.
## The player-facing subset ([constant USER_KEYS]) is saved to user:// by
## [method save_to_file] so options survive restarts.

## What the camera keeps centred.
enum LockMode {
	CHARACTER, ## Follow the player with horizontal scrolling.
	ANCHOR, ## Hold on a fixed [Marker3D] in the [code]camera_anchor[/code] group.
}

const CONFIG_SECTION := "camera"
## Settings exposed in the options menu and persisted per player.
const USER_KEYS: PackedStringArray = [
	"zoom", "angle_x", "angle_y", "angle_z", "lock_mode", "anchor_index",
]
const PITCH_LIMIT := 89.0

@export_group("View")
## Distance from the focus point to the camera, in metres. Smaller = closer to the character.
@export var zoom: float = 14.0
@export var zoom_min: float = 4.0
@export var zoom_max: float = 40.0
## Zoom change per mouse-wheel notch, in metres.
@export var zoom_step: float = 1.0
## Pitch in degrees. Negative looks down on the character.
@export_range(-89.0, 89.0, 0.5) var angle_x: float = -8.0
## Yaw in degrees. 0 = pure side view.
@export_range(-180.0, 180.0, 0.5) var angle_y: float = 0.0
## Roll in degrees around the view axis.
@export_range(-180.0, 180.0, 0.5) var angle_z: float = 0.0
@export_range(10.0, 120.0, 1.0) var fov: float = 50.0

@export_group("Lock")
@export var lock_mode: LockMode = LockMode.CHARACTER
## Index into the level's camera anchors (scene-tree order).
@export var anchor_index: int = 0

@export_group("Follow")
## Height above the character's feet that the camera centres on, in metres.
@export var focus_height_offset: float = 1.0
## How far ahead of a running character the camera leads, in metres.
@export var look_ahead: float = 2.0
## Horizontal speed (m/s) at which the full [member look_ahead] is applied.
@export var look_ahead_reference_speed: float = 6.0
## Exponential catch-up rate on X (1/s). Higher = tighter scrolling.
@export var horizontal_smoothing: float = 6.0
## Exponential catch-up rate on Y (1/s).
@export var vertical_smoothing: float = 3.0
## The character may move this far vertically (m) before the camera follows.
@export var vertical_dead_zone: float = 1.5
## Catch-up rate (1/s) when travelling to or between anchors.
@export var anchor_smoothing: float = 3.0


## Clamps every player-facing value into its legal range.
func clamp_values() -> void:
	zoom = clampf(zoom, zoom_min, zoom_max)
	angle_x = clampf(angle_x, -PITCH_LIMIT, PITCH_LIMIT)
	angle_y = wrapf(angle_y, -180.0, 180.0)
	angle_z = wrapf(angle_z, -180.0, 180.0)
	anchor_index = maxi(anchor_index, 0)


## Copies only the player-facing values from [param other].
func copy_user_values_from(other: CameraSettings) -> void:
	for key: String in USER_KEYS:
		set(key, other.get(key))


## Writes the player-facing values to a ConfigFile at [param path].
func save_to_file(path: String) -> Error:
	var cfg := ConfigFile.new()
	for key: String in USER_KEYS:
		cfg.set_value(CONFIG_SECTION, key, get(key))
	return cfg.save(path)


## Reads player-facing values from [param path]. Missing keys keep their value.
func load_from_file(path: String) -> Error:
	var cfg := ConfigFile.new()
	var err := cfg.load(path)
	if err != OK:
		return err
	for key: String in USER_KEYS:
		if cfg.has_section_key(CONFIG_SECTION, key):
			set(key, cfg.get_value(CONFIG_SECTION, key))
	clamp_values()
	return OK

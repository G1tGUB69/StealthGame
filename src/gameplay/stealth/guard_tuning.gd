class_name GuardTuning
extends Resource
## Patrol and vision values for [Guard]. Edit res://assets/data/stealth/guard_tuning.tres.

@export_group("Patrol")
## Walking speed, m/s.
@export var walk_speed: float = 2.0
## Pause at each end of the patrol, s.
@export var turn_pause: float = 1.2

@export_group("Vision")
## Sight range against a standing player, m.
@export var view_distance: float = 9.0
## Half of the vision cone's opening angle, degrees.
@export var view_half_angle_deg: float = 30.0
## Sight range multiplier against a crouching player (outside shadow).
@export var crouch_view_multiplier: float = 0.6
## Height of the eyes above the guard's feet, m.
@export var eye_height: float = 1.5
## Physics layers that block line of sight (layer 1 = world).
@export_flags_3d_physics var sight_blocking_mask: int = 1

@export_group("Light")
## How strongly darkness slows detection: time = detection_time / light^exponent.
@export var light_exponent: float = 1.0
## At or below this light level the guard cannot detect the player at all.
@export var dark_threshold: float = 0.01

@export_group("Detection")
## Seconds of continuous sight to fill suspicion and catch the player.
@export var detection_time: float = 0.6
## Suspicion lost per second out of sight (1.0 = full meter).
@export var suspicion_decay_rate: float = 0.8
@export var cone_color_calm: Color = Color(1.0, 0.9, 0.3, 0.07)
@export var cone_color_alert: Color = Color(1.0, 0.15, 0.1, 0.28)

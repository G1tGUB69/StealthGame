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
## Sight range multiplier against a crawling player (outside shadow).
@export var crawl_view_multiplier: float = 0.4
## Height of the eyes above the guard's feet, m.
@export var eye_height: float = 1.5
## Physics layers that block line of sight (layer 1 = world).
@export_flags_3d_physics var sight_blocking_mask: int = 1

@export_group("Light")
## How strongly darkness slows detection: time = detection_time / light^exponent.
@export var light_exponent: float = 1.0
## At or below this light level the guard cannot detect the player at all.
@export var dark_threshold: float = 0.01

@export_group("Hearing")
## Hearing zone size per loudness: a noise is heard if it happens within
## this distance (m) of the guard's head.
@export var hearing_radius_tiny: float = 1.0
@export var hearing_radius_small: float = 2.5
@export var hearing_radius_fair: float = 6.0
@export var hearing_radius_big: float = 11.0
## Suspicion added (0..1 meter) each time a noise of that loudness is heard.
@export var hearing_suspicion_tiny: float = 0.05
@export var hearing_suspicion_small: float = 0.15
@export var hearing_suspicion_fair: float = 0.3
@export var hearing_suspicion_big: float = 0.6
## How long the "?" mark stays above the guard after hearing something, s.
@export var heard_mark_time: float = 1.0

@export_group("Detection")
## Seconds of continuous sight to fill suspicion and catch the player.
@export var detection_time: float = 0.6
## Suspicion lost per second out of sight (1.0 = full meter).
@export var suspicion_decay_rate: float = 0.8
@export var cone_color_calm: Color = Color(1.0, 0.9, 0.3, 0.07)
@export var cone_color_alert: Color = Color(1.0, 0.15, 0.1, 0.28)


## Hearing zone radius (m) for a [enum StealthNoise.Loudness].
func hearing_radius_for(loudness: int) -> float:
	match loudness:
		StealthNoise.Loudness.BIG:
			return hearing_radius_big
		StealthNoise.Loudness.FAIR:
			return hearing_radius_fair
		StealthNoise.Loudness.TINY:
			return hearing_radius_tiny
		_:
			return hearing_radius_small


## Suspicion added when hearing a [enum StealthNoise.Loudness].
func hearing_suspicion_for(loudness: int) -> float:
	match loudness:
		StealthNoise.Loudness.BIG:
			return hearing_suspicion_big
		StealthNoise.Loudness.FAIR:
			return hearing_suspicion_fair
		StealthNoise.Loudness.TINY:
			return hearing_suspicion_tiny
		_:
			return hearing_suspicion_small

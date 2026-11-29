class_name PlayerTuning
extends Resource
## Movement values for [Player]. Edit res://assets/data/player/player_tuning.tres.

@export_group("Run")
## Top running speed, m/s.
@export var run_speed: float = 6.0
## Top speed while crouched, m/s.
@export var crouch_speed: float = 2.5
## Top speed while crawling (hold X), m/s.
@export var crawl_speed: float = 1.2
## Acceleration on the ground, m/s².
@export var ground_accel: float = 60.0
## Acceleration in the air, m/s².
@export var air_accel: float = 35.0

@export_group("Jump")
## Launch speed, m/s. Apex height = jump_velocity² / (2 * gravity) ≈ 2.1 m by default.
@export var jump_velocity: float = 10.0
## Gravity while rising, m/s².
@export var gravity: float = 24.0
## Gravity multiplier while falling (snappier landings).
@export var fall_gravity_multiplier: float = 1.6
@export var max_fall_speed: float = 25.0
## Upward speed kept when jump is released early (variable jump height).
@export var jump_cut_multiplier: float = 0.5
## Grace period after leaving a ledge during which a jump still works, s.
@export var coyote_time: float = 0.1
## A jump pressed this long before landing still fires, s.
@export var jump_buffer_time: float = 0.12

@export_group("Body")
@export var stand_height: float = 1.8
@export var crouch_height: float = 1.0
## Body height while crawling, m (min 0.7: twice the capsule radius).
@export var crawl_height: float = 0.7
## Falling below this Y respawns the player.
@export var kill_height: float = -10.0

@export_group("Color & Blend")
## Palette index the player starts with (0 = Red).
@export var start_color_index: int = 0
## How far the body sinks toward the wall (−Z) while blended, m.
@export var blend_depth: float = -0.55
## Body depth scale while blended (flattened against the wall).
@export var blend_flatten: float = 0.35
@export_group("Bush")
## Walking speed while blended in a [Bush], m/s.
@export var bush_move_speed: float = 2.0
## Seconds between rustles while moving inside a bush (each one is a FAIR noise).
@export var bush_step_interval: float = 0.45

@export_group("Climbing")
## Vertical climbing speed on a [ClimbWall], m/s.
@export var climb_speed: float = 3.0
## Sideways speed while on a wall, m/s.
@export var climb_side_speed: float = 1.5
## Climbing speed on a quiet [ClimbWall] (small noise instead of fair), m/s.
@export var quiet_climb_speed: float = 1.5
## Sideways speed on a quiet wall, m/s.
@export var quiet_climb_side_speed: float = 0.75
## Upward speed of the hop onto the ledge at the top of a wall, m/s.
@export var climb_top_hop: float = 7.0
## Sideways speed of that hop (toward the wall's exit side), m/s.
@export var climb_top_push: float = 3.0
## How long the hop keeps its sideways speed without input (no air braking), s.
@export var climb_top_assist_time: float = 0.4
## Seconds between climbing moves (each one is a SMALL noise).
@export var climb_step_interval: float = 0.4
## After jumping off a wall, seconds before it can be grabbed again.
@export var climb_regrab_delay: float = 0.3

@export_group("Tongue")
## Reach of the tongue, m.
@export var tongue_max_length: float = 7.0
## Default aim: degrees above horizontal, toward the facing side (W = straight up, S = straight ahead).
@export var tongue_angle_deg: float = 65.0
## Shortest rope when reeling in, m.
@export var tongue_min_length: float = 1.2
## Reel in/out speed (W/S while hanging), m/s.
@export var tongue_reel_speed: float = 3.0
## Swing push from A/D while hanging, m/s².
@export var tongue_swing_accel: float = 9.0
## Extra upward speed when letting go, m/s.
@export var tongue_release_boost: float = 4.0
## How close the tongue must pass to a switch, fly or guard to hit it, m.
@export var tongue_target_radius: float = 0.7
## How long a tongue flick stays visible, s.
@export var tongue_show_time: float = 0.15

@export_group("Life")
## Maximum (and starting) life.
@export var max_life: float = 100.0
## Life regained per second while not suffocating (0 = no regeneration).
@export var life_regen_per_second: float = 0.0

@export_group("Noise")
## Seconds between running footsteps (each one is a FAIR noise).
@export var run_step_interval: float = 0.33
## Seconds between crouch-walking steps (each one is a SMALL noise).
@export var crouch_step_interval: float = 0.5
## Seconds between crawling steps (each one is a TINY noise).
@export var crawl_step_interval: float = 0.7
## Minimum horizontal speed (m/s) that counts as a step.
@export var step_min_speed: float = 0.5
## Falling faster than this (m/s) when touching down makes a BIG landing noise.
@export var landing_noise_min_speed: float = 6.0
## Visual radius of the noise ring per loudness (display only), m.
@export var noise_ring_radius_tiny: float = 0.8
@export var noise_ring_radius_small: float = 1.5
@export var noise_ring_radius_fair: float = 3.0
@export var noise_ring_radius_big: float = 5.0

## Skin glow strength. Keep close to [member ColorBox] panel glow so matches read clearly.
@export var skin_emission_energy: float = 0.3

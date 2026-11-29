class_name PlayerTuning
extends Resource
## Movement values for [Player]. Edit res://assets/data/player/player_tuning.tres.

@export_group("Run")
## Top running speed, m/s.
@export var run_speed: float = 6.0
## Top speed while crouched, m/s.
@export var crouch_speed: float = 2.5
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
## Falling below this Y respawns the player.
@export var kill_height: float = -10.0

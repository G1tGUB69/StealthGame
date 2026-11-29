class_name LevelTimerTuning
extends Resource
## Level countdown values. Edit res://assets/data/level/level_timer_tuning.tres
## (or the Tuning menu, Level tab).

## Run the level countdown at all.
@export var timer_enabled: bool = true
## Time to reach the exit, s.
@export var time_limit: float = 240.0
## Below this many seconds the timer turns red, s.
@export var warning_time: float = 30.0

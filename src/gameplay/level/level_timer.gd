class_name LevelTimer
extends Node
## Level countdown. Counts [member time_left] down from
## [member LevelTimerTuning.time_limit] while the game runs (it stops while
## paused, since it is a normal pausable node). Emits [signal expired] at 0.
## Changing the time limit in the Tuning menu restarts the countdown.

signal ticked(time_left: float)
signal expired

@export var tuning: LevelTimerTuning

## Seconds left.
var time_left: float = 0.0
## True while counting down.
var running: bool = false
## Seconds spent since the last [method restart].
var elapsed: float = 0.0

var _last_limit: float = 0.0


func _ready() -> void:
	restart()
	tuning.changed.connect(_on_tuning_changed)


func _process(delta: float) -> void:
	if not running or not tuning.timer_enabled:
		return
	elapsed += delta
	var step := step_countdown(time_left, delta)
	time_left = step.x
	ticked.emit(time_left)
	if step.y > 0.0:
		running = false
		expired.emit()


## Starts again from the full time limit.
func restart() -> void:
	_last_limit = tuning.time_limit
	time_left = tuning.time_limit
	elapsed = 0.0
	running = true
	ticked.emit(time_left)


## Freezes the countdown (e.g. level complete).
func stop() -> void:
	running = false


## Pure countdown step, unit-testable. Returns Vector2(new_time_left, 1 if it just hit 0 else 0).
static func step_countdown(time_left: float, delta: float) -> Vector2:
	if time_left <= 0.0:
		return Vector2(0.0, 0.0)
	var left := maxf(time_left - delta, 0.0)
	return Vector2(left, 1.0 if left <= 0.0 else 0.0)


## "m:ss" for [param seconds] (rounded up, so 0:01 shows until the very end).
static func format_time(seconds: float) -> String:
	var total := ceili(maxf(seconds, 0.0))
	return "%d:%02d" % [total / 60, total % 60]


func _on_tuning_changed() -> void:
	if not is_equal_approx(_last_limit, tuning.time_limit):
		restart()
	else:
		ticked.emit(time_left)

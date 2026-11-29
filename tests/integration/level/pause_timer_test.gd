extends SceneTree
## Integration test: in the real level, the countdown runs, freezes while the
## pause screen is open, runs again after resuming, and restarts when the
## time limit is changed through the Tuning store. Nothing is saved.
## Run: godot --headless --path . -s res://tests/integration/level/pause_timer_test.gd

var _failures: int = 0
var _passes: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var level: Node = (load("res://src/levels/level_01.tscn") as PackedScene).instantiate()
	root.add_child(level)
	var timer := level.get_node("LevelTimer") as LevelTimer
	var pause := level.get_node("PauseMenu") as PauseMenu
	var store: TuningStore = level.get("tuning_store")
	var enabled := store.find_param("timer", "timer_enabled")
	store.set_value(enabled, 1.0)
	await _frames(10)
	var t0 := timer.time_left
	_check(t0 < timer.tuning.time_limit, "timer counts down while playing")

	pause.open()
	_check(paused, "pause screen pauses the game")
	var t1 := timer.time_left
	await _frames(20)
	_check(is_equal_approx(timer.time_left, t1), "timer frozen while paused")

	pause.close()
	_check(not paused, "resume unpauses")
	await _frames(10)
	_check(timer.time_left < t1, "timer runs again after resuming")

	var limit := store.find_param("timer", "time_limit")
	store.set_value(limit, 120.0)
	await _frames(1)
	_check(timer.time_left <= 120.0 and timer.time_left > 119.0, "new time limit restarts the countdown")
	store.reset_to_defaults() # leave the shared resources as shipped
	print("pause_timer_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
	else:
		_failures += 1
		push_error("FAIL: " + label)

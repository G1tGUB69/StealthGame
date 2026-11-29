extends SceneTree
## Dependency-free unit tests for the level countdown.
## Run: godot --headless --path . -s res://tests/unit/level/level_timer_test.gd

var _failures: int = 0
var _passes: int = 0


func _init() -> void:
	test_counts_down()
	test_hits_zero_once()
	test_stays_at_zero()
	test_format_minutes_seconds()
	test_format_rounds_up_last_second()
	print("level_timer_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func test_counts_down() -> void:
	var r := LevelTimer.step_countdown(240.0, 1.0)
	_check(is_equal_approx(r.x, 239.0) and r.y == 0.0, "240 s - 1 s = 239 s, not expired")


func test_hits_zero_once() -> void:
	var r := LevelTimer.step_countdown(0.5, 1.0)
	_check(is_zero_approx(r.x) and r.y == 1.0, "0.5 s - 1 s = 0, expired this step")


func test_stays_at_zero() -> void:
	var r := LevelTimer.step_countdown(0.0, 1.0)
	_check(is_zero_approx(r.x) and r.y == 0.0, "already at 0: no second expiry")


func test_format_minutes_seconds() -> void:
	_check(LevelTimer.format_time(240.0) == "4:00", "240 s = 4:00")
	_check(LevelTimer.format_time(65.0) == "1:05", "65 s = 1:05")


func test_format_rounds_up_last_second() -> void:
	_check(LevelTimer.format_time(0.2) == "0:01", "0.2 s shows 0:01")
	_check(LevelTimer.format_time(0.0) == "0:00", "0 s shows 0:00")


func _check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
	else:
		_failures += 1
		push_error("FAIL: " + label)

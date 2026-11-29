extends SceneTree
## Dependency-free unit tests for climbing rules and fly healing.
## Run: godot --headless --path . -s res://tests/unit/climbing/climb_and_fly_test.gd

const CLIMB_SPEED := 3.0

var _failures: int = 0
var _passes: int = 0


func _init() -> void:
	test_climb_up_moves_up()
	test_climb_down_moves_down()
	test_no_input_holds_still()
	test_top_out_when_near_top_moving_up()
	test_no_top_out_below_margin()
	test_no_top_out_when_not_moving_up()
	test_fly_heals_by_amount()
	test_fly_heal_caps_at_max()
	test_fly_negative_amount_never_hurts()
	print("climb_and_fly_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func test_climb_up_moves_up() -> void:
	_check(is_equal_approx(Player.climb_vertical_speed(1.0, CLIMB_SPEED), 3.0), "W = +3 m/s")


func test_climb_down_moves_down() -> void:
	_check(is_equal_approx(Player.climb_vertical_speed(-1.0, CLIMB_SPEED), -3.0), "S = -3 m/s")


func test_no_input_holds_still() -> void:
	_check(is_zero_approx(Player.climb_vertical_speed(0.0, CLIMB_SPEED)), "no input = hang still")


func test_top_out_when_near_top_moving_up() -> void:
	_check(Player.should_top_out(2.5, 3.0, true), "feet 0.5 m under a 3 m top, climbing up = hop off")


func test_no_top_out_below_margin() -> void:
	_check(not Player.should_top_out(1.0, 3.0, true), "feet 2 m under the top = keep climbing")


func test_no_top_out_when_not_moving_up() -> void:
	_check(not Player.should_top_out(2.9, 3.0, false), "hanging near the top without pressing up = stay")


func test_fly_heals_by_amount() -> void:
	_check(is_equal_approx(PickupTuning.heal(60.0, 100.0, 15.0), 75.0), "60 + 15 = 75")


func test_fly_heal_caps_at_max() -> void:
	_check(is_equal_approx(PickupTuning.heal(95.0, 100.0, 15.0), 100.0), "95 + 15 caps at 100")


func test_fly_negative_amount_never_hurts() -> void:
	_check(is_equal_approx(PickupTuning.heal(50.0, 100.0, -10.0), 50.0), "negative fly value ignored")


func _check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
	else:
		_failures += 1
		push_error("FAIL: " + label)

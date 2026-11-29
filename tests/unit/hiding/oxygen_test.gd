extends SceneTree
## Dependency-free unit tests for hiding-prop oxygen timers and suffocation.
## Run: godot --headless --path . -s res://tests/unit/hiding/oxygen_test.gd

const DAMAGE := 20.0

var _failures: int = 0
var _passes: int = 0


func _init() -> void:
	test_oxygen_sizes_follow_prop()
	test_air_left_costs_no_life()
	test_crossing_zero_costs_only_time_without_air()
	test_below_zero_costs_full_step()
	test_life_never_below_zero()
	test_zero_damage_never_hurts()
	test_trap_runs_out_first()
	print("oxygen_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func _tuning() -> HidingTuning:
	var t := HidingTuning.new()
	t.oxygen_trap = 4.0
	t.oxygen_chest = 8.0
	t.oxygen_wardrobe = 15.0
	return t


func test_oxygen_sizes_follow_prop() -> void:
	var t := _tuning()
	_check(is_equal_approx(t.oxygen_for(HidingSpot.Kind.TRAP), 4.0), "trap = small (4 s)")
	_check(is_equal_approx(t.oxygen_for(HidingSpot.Kind.CHEST), 8.0), "chest = medium (8 s)")
	_check(is_equal_approx(t.oxygen_for(HidingSpot.Kind.WARDROBE), 15.0), "wardrobe = big (15 s)")


func test_air_left_costs_no_life() -> void:
	var r := HidingTuning.step_oxygen(3.0, 100.0, 1.0, DAMAGE)
	_check(is_equal_approx(r.x, 2.0) and is_equal_approx(r.y, 100.0), "3 s left -> 2 s, life 100")


func test_crossing_zero_costs_only_time_without_air() -> void:
	var r := HidingTuning.step_oxygen(0.25, 100.0, 1.0, DAMAGE)
	_check(is_equal_approx(r.x, -0.75), "oxygen goes to -0.75")
	_check(is_equal_approx(r.y, 85.0), "0.75 s without air at 20/s = -15 life")


func test_below_zero_costs_full_step() -> void:
	var r := HidingTuning.step_oxygen(-1.0, 50.0, 0.5, DAMAGE)
	_check(is_equal_approx(r.y, 40.0), "0.5 s at 20/s = -10 life")


func test_life_never_below_zero() -> void:
	var r := HidingTuning.step_oxygen(-5.0, 3.0, 1.0, DAMAGE)
	_check(is_zero_approx(r.y), "life clamps at 0")


func test_zero_damage_never_hurts() -> void:
	var r := HidingTuning.step_oxygen(-5.0, 60.0, 1.0, 0.0)
	_check(is_equal_approx(r.y, 60.0), "damage 0 = no life lost")


func test_trap_runs_out_first() -> void:
	var t := _tuning()
	var trap := t.oxygen_for(HidingSpot.Kind.TRAP)
	var chest := t.oxygen_for(HidingSpot.Kind.CHEST)
	var wardrobe := t.oxygen_for(HidingSpot.Kind.WARDROBE)
	_check(trap < chest and chest < wardrobe, "small < medium < big")


func _check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
	else:
		_failures += 1
		push_error("FAIL: " + label)

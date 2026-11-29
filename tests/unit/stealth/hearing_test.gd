extends SceneTree
## Dependency-free unit tests for player noise rules and guard hearing.
## Run: godot --headless --path . -s res://tests/unit/stealth/hearing_test.gd

const MIN_STEP_SPEED := 0.5
const LOUD_LANDING := 6.0

var _failures: int = 0
var _passes: int = 0


func _init() -> void:
	test_running_step_is_fair()
	test_crouch_walking_step_is_small()
	test_standing_still_is_silent()
	test_airborne_is_silent()
	test_blended_is_silent()
	test_hard_landing_is_loud()
	test_soft_landing_is_quiet()
	test_hearing_radius_per_loudness()
	test_hearing_suspicion_per_loudness()
	test_noise_inside_zone_is_heard()
	test_noise_outside_zone_is_not_heard()
	test_zero_zone_hears_nothing_away()
	print("hearing_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func _tuning() -> GuardTuning:
	var t := GuardTuning.new()
	t.hearing_radius_small = 2.5
	t.hearing_radius_fair = 6.0
	t.hearing_radius_big = 11.0
	t.hearing_suspicion_small = 0.15
	t.hearing_suspicion_fair = 0.3
	t.hearing_suspicion_big = 0.6
	return t


func test_running_step_is_fair() -> void:
	_check(Player.footstep_loudness(true, false, false, 6.0, MIN_STEP_SPEED) == StealthNoise.Loudness.FAIR, "running = fair")


func test_crouch_walking_step_is_small() -> void:
	_check(Player.footstep_loudness(true, true, false, -2.5, MIN_STEP_SPEED) == StealthNoise.Loudness.SMALL, "crouch-walk = small")


func test_standing_still_is_silent() -> void:
	_check(Player.footstep_loudness(true, false, false, 0.1, MIN_STEP_SPEED) == -1, "standing = silent")


func test_airborne_is_silent() -> void:
	_check(Player.footstep_loudness(false, false, false, 6.0, MIN_STEP_SPEED) == -1, "in the air = no steps")


func test_blended_is_silent() -> void:
	_check(Player.footstep_loudness(true, false, true, 6.0, MIN_STEP_SPEED) == -1, "blended = silent")


func test_hard_landing_is_loud() -> void:
	_check(Player.is_loud_landing(12.0, LOUD_LANDING), "falling 12 m/s = big landing")


func test_soft_landing_is_quiet() -> void:
	_check(not Player.is_loud_landing(3.0, LOUD_LANDING), "small hop landing = quiet")


func test_hearing_radius_per_loudness() -> void:
	var t := _tuning()
	_check(is_equal_approx(t.hearing_radius_for(StealthNoise.Loudness.SMALL), 2.5), "small zone 2.5 m")
	_check(is_equal_approx(t.hearing_radius_for(StealthNoise.Loudness.FAIR), 6.0), "fair zone 6 m")
	_check(is_equal_approx(t.hearing_radius_for(StealthNoise.Loudness.BIG), 11.0), "big zone 11 m")


func test_hearing_suspicion_per_loudness() -> void:
	var t := _tuning()
	_check(is_equal_approx(t.hearing_suspicion_for(StealthNoise.Loudness.BIG), 0.6), "big noise adds 0.6")
	_check(is_equal_approx(t.hearing_suspicion_for(StealthNoise.Loudness.SMALL), 0.15), "small noise adds 0.15")


func test_noise_inside_zone_is_heard() -> void:
	_check(Guard.can_hear(Vector3.ZERO, Vector3(5, 0, 0), 6.0), "5 m inside a 6 m zone")


func test_noise_outside_zone_is_not_heard() -> void:
	_check(not Guard.can_hear(Vector3.ZERO, Vector3(7, 0, 0), 6.0), "7 m outside a 6 m zone")


func test_zero_zone_hears_nothing_away() -> void:
	_check(not Guard.can_hear(Vector3.ZERO, Vector3(0.5, 0, 0), 0.0), "zone size 0 = deaf")


func _check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
	else:
		_failures += 1
		push_error("FAIL: " + label)

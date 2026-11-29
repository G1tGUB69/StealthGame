extends SceneTree
## Dependency-free unit tests for crawling, the Tiny noise level and the two
## climb-wall types (normal vs quiet).
## Run: godot --headless --path . -s res://tests/unit/stealth/crawl_test.gd

const MIN_STEP := 0.5

var _failures: int = 0
var _passes: int = 0


func _init() -> void:
	test_loudness_order()
	test_crawling_step_is_tiny()
	test_crawling_in_bush_still_rustles()
	test_crawling_still_is_silent()
	test_crawl_wins_over_crouch()
	test_posture_heights()
	test_normal_wall_climb_is_fair()
	test_quiet_wall_climb_is_small()
	test_tiny_hearing_zone_and_suspicion()
	print("crawl_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func _tuning() -> PlayerTuning:
	var t := PlayerTuning.new()
	t.stand_height = 1.8
	t.crouch_height = 1.0
	t.crawl_height = 0.7
	return t


func test_loudness_order() -> void:
	_check(StealthNoise.Loudness.TINY < StealthNoise.Loudness.SMALL
		and StealthNoise.Loudness.SMALL < StealthNoise.Loudness.FAIR
		and StealthNoise.Loudness.FAIR < StealthNoise.Loudness.BIG, "tiny < small < fair < big")
	_check(StealthNoise.name_of(StealthNoise.Loudness.TINY) == "tiny", "name of TINY")


func test_crawling_step_is_tiny() -> void:
	_check(Player.footstep_loudness(true, true, false, 1.2, MIN_STEP, false, true) == StealthNoise.Loudness.TINY,
		"crawling step = TINY")


func test_crawling_in_bush_still_rustles() -> void:
	_check(Player.footstep_loudness(true, true, false, 1.2, MIN_STEP, true, true) == StealthNoise.Loudness.FAIR,
		"crawling through a bush still rustles (FAIR)")


func test_crawling_still_is_silent() -> void:
	_check(Player.footstep_loudness(true, true, false, 0.0, MIN_STEP, false, true) == -1, "lying still = silent")


func test_crawl_wins_over_crouch() -> void:
	_check(is_equal_approx(Player.posture_height(true, true, _tuning()), 0.7), "X held with S = crawl")


func test_posture_heights() -> void:
	var t := _tuning()
	_check(is_equal_approx(Player.posture_height(false, false, t), 1.8), "stand 1.8 m")
	_check(is_equal_approx(Player.posture_height(true, false, t), 1.0), "crouch 1.0 m")
	_check(is_equal_approx(Player.posture_height(false, true, t), 0.7), "crawl 0.7 m (fits under a 0.85 m vent)")


func test_normal_wall_climb_is_fair() -> void:
	_check(Player.climb_noise(false) == StealthNoise.Loudness.FAIR, "normal wall: FAIR (medium)")


func test_quiet_wall_climb_is_small() -> void:
	_check(Player.climb_noise(true) == StealthNoise.Loudness.SMALL, "quiet wall: SMALL (low)")


func test_tiny_hearing_zone_and_suspicion() -> void:
	var g := GuardTuning.new()
	g.hearing_radius_tiny = 1.0
	g.hearing_suspicion_tiny = 0.05
	_check(is_equal_approx(g.hearing_radius_for(StealthNoise.Loudness.TINY), 1.0), "tiny zone 1 m")
	_check(is_equal_approx(g.hearing_suspicion_for(StealthNoise.Loudness.TINY), 0.05), "tiny suspicion 0.05")


func _check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
	else:
		_failures += 1
		push_error("FAIL: " + label)

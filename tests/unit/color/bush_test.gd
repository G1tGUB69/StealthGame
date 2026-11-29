extends SceneTree
## Dependency-free unit tests for bush cover and bush rustling.
## Run: godot --headless --path . -s res://tests/unit/color/bush_test.gd

const MIN_STEP := 0.5
const NOT_BLENDED := -1

var _failures: int = 0
var _passes: int = 0


func _init() -> void:
	test_same_color_hides_from_all()
	test_close_color_covers_from_normal_guards_only()
	test_wrong_color_gives_no_cover()
	test_not_blended_gives_no_cover()
	test_moving_in_bush_is_fair_even_blended()
	test_crouch_walking_in_bush_is_fair()
	test_still_in_bush_is_silent()
	test_blended_on_wall_stays_silent()
	print("bush_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func test_same_color_hides_from_all() -> void:
	_check(Bush.hides_from_all(0), "green chameleon in a green bush: hidden from all")


func test_close_color_covers_from_normal_guards_only() -> void:
	_check(not Bush.hides_from_all(1), "close color is not hidden from the Chroma Guard")
	_check(Bush.covers_from_normal_guards(1), "close color: leaves block normal guards")


func test_wrong_color_gives_no_cover() -> void:
	_check(not Bush.covers_from_normal_guards(3) and not Bush.hides_from_all(3), "wrong color sticks out")


func test_not_blended_gives_no_cover() -> void:
	_check(not Bush.covers_from_normal_guards(NOT_BLENDED), "walking through a bush unblended: no cover")


func test_moving_in_bush_is_fair_even_blended() -> void:
	var l := Player.footstep_loudness(true, true, true, 2.0, MIN_STEP, true)
	_check(l == StealthNoise.Loudness.FAIR, "blended, crouched, moving in a bush = FAIR rustle")


func test_crouch_walking_in_bush_is_fair() -> void:
	_check(Player.footstep_loudness(true, true, false, 2.0, MIN_STEP, true) == StealthNoise.Loudness.FAIR,
		"crouch-walking through a bush = FAIR (not small)")


func test_still_in_bush_is_silent() -> void:
	_check(Player.footstep_loudness(true, true, true, 0.0, MIN_STEP, true) == -1, "standing still in a bush = silent")


func test_blended_on_wall_stays_silent() -> void:
	_check(Player.footstep_loudness(true, false, true, 2.0, MIN_STEP, false) == -1, "blended on a wall = silent")


func _check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
	else:
		_failures += 1
		push_error("FAIL: " + label)

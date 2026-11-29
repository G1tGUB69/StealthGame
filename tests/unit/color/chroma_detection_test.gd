extends SceneTree
## Dependency-free unit tests for palette distance, Chroma Guard detection
## times and color-wheel segment picking.
## Run: godot --headless --path . -s res://tests/unit/color/chroma_detection_test.gd

const RED := 0
const ORANGE := 1
const YELLOW := 2
const GREEN := 3
const VIOLET := 6

var _failures: int = 0
var _passes: int = 0


func _init() -> void:
	test_distance_same_color_is_zero()
	test_distance_neighbours_is_one()
	test_distance_wraps_violet_next_to_red()
	test_distance_without_wrap_is_linear()
	test_detection_time_matched_is_never()
	test_detection_time_close_is_slow()
	test_detection_time_far_is_x_seconds()
	test_detection_time_not_blended_is_x_seconds()
	test_wheel_top_is_first_segment()
	test_wheel_right_is_clockwise()
	test_wheel_centre_is_dead_zone()
	print("chroma_detection_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func _palette(wraps: bool) -> ChromaPalette:
	var p := ChromaPalette.new()
	p.colors = [Color.RED, Color.ORANGE, Color.YELLOW, Color.GREEN, Color.BLUE, Color.INDIGO, Color.VIOLET]
	p.names = PackedStringArray(["Red", "Orange", "Yellow", "Green", "Blue", "Indigo", "Violet"])
	p.wraps = wraps
	return p


func _tuning() -> ChromaGuardTuning:
	var t := ChromaGuardTuning.new()
	t.detection_time = 1.5
	t.close_detection_time = 5.0
	t.close_max_distance = 1
	return t


func test_distance_same_color_is_zero() -> void:
	_check(_palette(true).distance(RED, RED) == 0, "red vs red = 0")


func test_distance_neighbours_is_one() -> void:
	_check(_palette(true).distance(ORANGE, RED) == 1, "orange vs red = 1")
	_check(_palette(true).distance(YELLOW, ORANGE) == 1, "yellow vs orange = 1")


func test_distance_wraps_violet_next_to_red() -> void:
	_check(_palette(true).distance(VIOLET, RED) == 1, "violet vs red = 1 on a wheel")


func test_distance_without_wrap_is_linear() -> void:
	_check(_palette(false).distance(VIOLET, RED) == 6, "violet vs red = 6 without wrap")
	_check(_palette(false).distance(GREEN, RED) == 3, "green vs red = 3")


func test_detection_time_matched_is_never() -> void:
	_check(is_inf(_tuning().detection_time_for(0)), "perfect match is never detected")


func test_detection_time_close_is_slow() -> void:
	_check(is_equal_approx(_tuning().detection_time_for(1), 5.0), "close color uses close_detection_time")


func test_detection_time_far_is_x_seconds() -> void:
	_check(is_equal_approx(_tuning().detection_time_for(3), 1.5), "wrong color uses detection_time X")


func test_detection_time_not_blended_is_x_seconds() -> void:
	_check(is_equal_approx(_tuning().detection_time_for(-1), 1.5), "not blended uses detection_time X")


func test_wheel_top_is_first_segment() -> void:
	_check(ColorWheel.index_for_offset(Vector2(0, -100), 7, 30.0) == 0, "top = segment 0")


func test_wheel_right_is_clockwise() -> void:
	_check(ColorWheel.index_for_offset(Vector2(100, 0), 7, 30.0) == 2, "right = segment 2 of 7")
	_check(ColorWheel.index_for_offset(Vector2(-100, 0), 7, 30.0) == 5, "left = segment 5 of 7")


func test_wheel_centre_is_dead_zone() -> void:
	_check(ColorWheel.index_for_offset(Vector2(5, 5), 7, 30.0) == -1, "centre picks nothing")


func _check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
	else:
		_failures += 1
		push_error("FAIL: " + label)

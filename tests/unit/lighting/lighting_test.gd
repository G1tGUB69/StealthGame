extends SceneTree
## Dependency-free unit tests for light levels and light-scaled detection.
## Run: godot --headless --path . -s res://tests/unit/lighting/lighting_test.gd

const BASE_TIME := 1.5
const EXPONENT := 1.0
const DARK := 0.01

var _failures: int = 0
var _passes: int = 0


func _init() -> void:
	test_full_light_keeps_base_time()
	test_dim_75_slows_detection()
	test_dim_50_doubles_time()
	test_dim_25_quadruples_time()
	test_full_dark_is_undetectable()
	test_never_detectable_stays_never_in_light()
	test_exponent_strengthens_darkness()
	test_no_zone_uses_ambient()
	test_brightest_overlapping_zone_wins()
	test_zone_off_is_dark()
	print("lighting_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func test_full_light_keeps_base_time() -> void:
	_check(is_equal_approx(Guard.detection_time_in_light(BASE_TIME, 1.0, EXPONENT, DARK), 1.5), "100% light = base")


func test_dim_75_slows_detection() -> void:
	_check(is_equal_approx(Guard.detection_time_in_light(BASE_TIME, 0.75, EXPONENT, DARK), 2.0), "75% light = 2.0 s")


func test_dim_50_doubles_time() -> void:
	_check(is_equal_approx(Guard.detection_time_in_light(BASE_TIME, 0.5, EXPONENT, DARK), 3.0), "50% light = 3.0 s")


func test_dim_25_quadruples_time() -> void:
	_check(is_equal_approx(Guard.detection_time_in_light(BASE_TIME, 0.25, EXPONENT, DARK), 6.0), "25% light = 6.0 s")


func test_full_dark_is_undetectable() -> void:
	_check(is_inf(Guard.detection_time_in_light(BASE_TIME, 0.0, EXPONENT, DARK)), "0% light = never")


func test_never_detectable_stays_never_in_light() -> void:
	_check(is_inf(Guard.detection_time_in_light(INF, 1.0, EXPONENT, DARK)), "color match stays undetectable in light")


func test_exponent_strengthens_darkness() -> void:
	_check(is_equal_approx(Guard.detection_time_in_light(BASE_TIME, 0.5, 2.0, DARK), 6.0), "exponent 2: 50% = x4")


func test_no_zone_uses_ambient() -> void:
	_check(is_equal_approx(LightZone.combined_level(PackedFloat32Array(), 1.0), 1.0), "outside zones = ambient")


func test_brightest_overlapping_zone_wins() -> void:
	var levels := PackedFloat32Array([0.25, 0.75])
	_check(is_equal_approx(LightZone.combined_level(levels, 1.0), 0.75), "max of overlapping zones")


func test_zone_off_is_dark() -> void:
	_check(is_zero_approx(LightZone.combined_level(PackedFloat32Array([0.0]), 1.0)), "inside an off zone = dark even outdoors")


func _check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
	else:
		_failures += 1
		push_error("FAIL: " + label)

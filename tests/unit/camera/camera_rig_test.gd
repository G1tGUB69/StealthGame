extends SceneTree
## Dependency-free unit tests for the camera follow math and guard vision cone.
## Run: godot --headless --path . -s res://tests/unit/camera/camera_rig_test.gd
## (Swap to gdUnit4 suites once the addon is installed.)

var _failures: int = 0
var _passes: int = 0


func _init() -> void:
	test_clamp_values_limits_zoom_and_pitch()
	test_clamp_values_wraps_yaw_and_roll()
	test_follow_inside_dead_zone_keeps_height()
	test_follow_outside_dead_zone_moves_toward_edge()
	test_follow_look_ahead_leads_movement_direction()
	test_follow_zero_rate_snaps_immediately()
	test_view_cone_accepts_target_inside_angle()
	test_view_cone_rejects_target_behind()
	print("camera_rig_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func _settings() -> CameraSettings:
	var s := CameraSettings.new()
	s.focus_height_offset = 1.0
	s.vertical_dead_zone = 1.5
	s.look_ahead = 2.0
	s.look_ahead_reference_speed = 6.0
	s.horizontal_smoothing = 6.0
	s.vertical_smoothing = 3.0
	return s


func test_clamp_values_limits_zoom_and_pitch() -> void:
	var s := _settings()
	s.zoom = 999.0
	s.angle_x = 120.0
	s.clamp_values()
	_check(is_equal_approx(s.zoom, s.zoom_max), "zoom clamped to zoom_max")
	_check(is_equal_approx(s.angle_x, CameraSettings.PITCH_LIMIT), "pitch clamped to limit")


func test_clamp_values_wraps_yaw_and_roll() -> void:
	var s := _settings()
	s.angle_y = 190.0
	s.angle_z = -200.0
	s.clamp_values()
	_check(is_equal_approx(s.angle_y, -170.0), "yaw 190 wraps to -170")
	_check(is_equal_approx(s.angle_z, 160.0), "roll -200 wraps to 160")


func test_follow_inside_dead_zone_keeps_height() -> void:
	var s := _settings()
	var current := Vector3(0, 1.0, 0) # focused on a character at y=0
	var result := CameraRig.compute_follow_focus(current, Vector3(0, 1.0, 0), 0.0, s, 0.016)
	_check(is_equal_approx(result.y, 1.0), "1 m hop stays inside 1.5 m dead zone")


func test_follow_outside_dead_zone_moves_toward_edge() -> void:
	var s := _settings()
	s.vertical_smoothing = 0.0 # snap so the goal is observable
	var result := CameraRig.compute_follow_focus(Vector3(0, 1, 0), Vector3(0, 5, 0), 0.0, s, 0.016)
	_check(is_equal_approx(result.y, 4.5), "focus moves to desired (6) minus dead zone (1.5)")


func test_follow_look_ahead_leads_movement_direction() -> void:
	var s := _settings()
	s.horizontal_smoothing = 0.0
	var right := CameraRig.compute_follow_focus(Vector3.ZERO, Vector3.ZERO, 6.0, s, 0.016)
	var left := CameraRig.compute_follow_focus(Vector3.ZERO, Vector3.ZERO, -3.0, s, 0.016)
	_check(is_equal_approx(right.x, 2.0), "full look-ahead at reference speed")
	_check(is_equal_approx(left.x, -1.0), "half look-ahead to the left at half speed")


func test_follow_zero_rate_snaps_immediately() -> void:
	_check(is_equal_approx(CameraRig.smoothing_weight(0.0, 0.016), 1.0), "rate 0 = snap")
	var w := CameraRig.smoothing_weight(6.0, 0.016)
	_check(w > 0.0 and w < 1.0, "positive rate gives partial weight")


func test_view_cone_accepts_target_inside_angle() -> void:
	_check(Guard.is_in_view_cone(Vector3.RIGHT, Vector3(5, 1, 0), 30.0), "11° off-axis is seen")


func test_view_cone_rejects_target_behind() -> void:
	_check(not Guard.is_in_view_cone(Vector3.RIGHT, Vector3(-5, 0, 0), 30.0), "behind is not seen")
	_check(not Guard.is_in_view_cone(Vector3.RIGHT, Vector3(1, 3, 0), 30.0), "71° above is not seen")


func _check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
	else:
		_failures += 1
		push_error("FAIL: " + label)

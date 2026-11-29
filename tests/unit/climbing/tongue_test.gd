extends SceneTree
## Dependency-free unit tests for tongue aiming, target picking and the rope.
## Run: godot --headless --path . -s res://tests/unit/climbing/tongue_test.gd

const DT := 1.0 / 60.0

var _failures: int = 0
var _passes: int = 0


func _init() -> void:
	test_default_aim_is_up_forward()
	test_aim_follows_facing()
	test_w_aims_straight_up()
	test_s_aims_straight_ahead()
	test_target_on_path_is_hit_at_its_distance()
	test_target_off_path_is_missed()
	test_target_beyond_reach_is_missed()
	test_slack_rope_leaves_velocity()
	test_taut_rope_removes_outward_speed()
	test_taut_rope_keeps_swing_speed()
	print("tongue_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func test_default_aim_is_up_forward() -> void:
	var d := Tongue.aim_direction(1, false, false, 65.0)
	_check(d.x > 0.0 and d.y > d.x and is_equal_approx(d.length(), 1.0), "65° up-forward, unit length")


func test_aim_follows_facing() -> void:
	_check(Tongue.aim_direction(-1, false, false, 65.0).x < 0.0, "facing left aims left")


func test_w_aims_straight_up() -> void:
	_check(Tongue.aim_direction(1, true, true, 65.0) == Vector3.UP, "W wins: straight up")


func test_s_aims_straight_ahead() -> void:
	_check(Tongue.aim_direction(-1, false, true, 65.0) == Vector3.LEFT, "S: straight ahead (left)")


func test_target_on_path_is_hit_at_its_distance() -> void:
	var d := Tongue.hit_distance(Vector3(3, 0.3, -0.85), Vector3.ZERO, Vector3(7, 0, 0), 0.7)
	_check(is_equal_approx(d, 3.0), "switch 3 m ahead, 0.3 m off the line (z ignored) = hit at 3 m")


func test_target_off_path_is_missed() -> void:
	_check(is_inf(Tongue.hit_distance(Vector3(3, 2, 0), Vector3.ZERO, Vector3(7, 0, 0), 0.7)), "2 m off the line = miss")


func test_target_beyond_reach_is_missed() -> void:
	_check(is_inf(Tongue.hit_distance(Vector3(9, 0, 0), Vector3.ZERO, Vector3(7, 0, 0), 0.7)), "past the tongue's reach = miss")


func test_slack_rope_leaves_velocity() -> void:
	var v := Vector3(1, -2, 0)
	_check(Tongue.constrain_to_rope(Vector3(0, -2, 0), v, Vector3.ZERO, 4.0, DT) == v, "slack rope: velocity unchanged")


func test_taut_rope_removes_outward_speed() -> void:
	var v := Tongue.constrain_to_rope(Vector3(0, -4, 0), Vector3(0, -5, 0), Vector3.ZERO, 4.0, DT)
	_check(v.y >= -0.0001, "falling straight away from the anchor on a taut rope is stopped")


func test_taut_rope_keeps_swing_speed() -> void:
	var v := Tongue.constrain_to_rope(Vector3(0, -4, 0), Vector3(3, -5, 0), Vector3.ZERO, 4.0, DT)
	_check(is_equal_approx(v.x, 3.0), "sideways (swing) speed survives")


func _check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
	else:
		_failures += 1
		push_error("FAIL: " + label)

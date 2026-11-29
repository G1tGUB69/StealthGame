extends SceneTree
## Dependency-free unit tests for color doors and color floors.
## Run: godot --headless --path . -s res://tests/unit/color/door_floor_test.gd

const BLUE := 4
const GREEN := 3
const YELLOW := 2

var _failures: int = 0
var _passes: int = 0


func _init() -> void:
	test_door_opens_for_its_color_only()
	test_door_needs_exact_color_not_close()
	test_door_slides_at_open_time()
	test_door_never_overshoots()
	test_floor_solid_for_its_color_only()
	print("door_floor_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func test_door_opens_for_its_color_only() -> void:
	_check(ColorDoor.can_open(BLUE, BLUE), "Blue chameleon opens the Blue door")
	_check(not ColorDoor.can_open(0, BLUE), "Red chameleon doesn't")


func test_door_needs_exact_color_not_close() -> void:
	_check(not ColorDoor.can_open(5, BLUE), "Indigo (close to Blue) is not enough")


func test_door_slides_at_open_time() -> void:
	var p := ColorDoor.step_progress(0.0, 1.0, 0.1, 0.4)
	_check(is_equal_approx(p, 0.25), "0.1 s of a 0.4 s open = 25%")


func test_door_never_overshoots() -> void:
	_check(is_equal_approx(ColorDoor.step_progress(0.9, 1.0, 1.0, 0.4), 1.0), "clamps at fully open")
	_check(is_zero_approx(ColorDoor.step_progress(0.1, 0.0, 1.0, 0.4)), "clamps at shut")


func test_floor_solid_for_its_color_only() -> void:
	_check(ColorFloor.is_solid_for(GREEN, GREEN), "Green floor carries a Green chameleon")
	_check(not ColorFloor.is_solid_for(YELLOW, GREEN), "Yellow chameleon falls through the Green floor")


func _check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
	else:
		_failures += 1
		push_error("FAIL: " + label)

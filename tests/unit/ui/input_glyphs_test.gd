extends SceneTree
## Dependency-free unit tests for input-mode detection and prompt names.
## Run: godot --headless --path . -s res://tests/unit/ui/input_glyphs_test.gd

var _failures: int = 0
var _passes: int = 0


func _init() -> void:
	test_keyboard_names()
	test_joypad_names()
	test_unknown_action_falls_back_to_its_key()
	test_every_control_row_has_both_names()
	test_key_press_means_keyboard()
	test_pad_button_means_joypad()
	test_big_stick_tilt_means_joypad()
	test_stick_drift_is_ignored()
	test_mouse_jitter_is_ignored()
	test_every_action_has_a_joypad_event()
	print("input_glyphs_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


const KB := InputGlyphs.Mode.KEYBOARD
const PAD := InputGlyphs.Mode.JOYPAD


func test_keyboard_names() -> void:
	_check(InputGlyphs.name_for("interact", KB) == "E", "interact = E")
	_check(InputGlyphs.name_for("crawl", KB) == "X", "crawl = X")


func test_joypad_names() -> void:
	_check(InputGlyphs.name_for("interact", PAD) == "X", "interact = X button")
	_check(InputGlyphs.name_for("crawl", PAD) == "LT", "crawl = LT")
	_check(InputGlyphs.name_for("pause", PAD) == "Start", "pause = Start")


func test_unknown_action_falls_back_to_its_key() -> void:
	_check(InputGlyphs.name_for("nope", PAD) == "nope", "unknown action shows its own key")


func test_every_control_row_has_both_names() -> void:
	var ok := true
	for row: Array in InputGlyphs.CONTROLS:
		ok = ok and InputGlyphs.NAMES.has(row[0])
	_check(ok, "every pause-screen row has a keyboard and a joypad name")


func test_key_press_means_keyboard() -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_E
	_check(InputGlyphs.mode_for_event(e) == KB, "key press -> keyboard")


func test_pad_button_means_joypad() -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_A
	_check(InputGlyphs.mode_for_event(e) == PAD, "A button -> joypad")


func test_big_stick_tilt_means_joypad() -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = JOY_AXIS_LEFT_X
	e.axis_value = 0.8
	_check(InputGlyphs.mode_for_event(e) == PAD, "stick pushed -> joypad")


func test_stick_drift_is_ignored() -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = JOY_AXIS_LEFT_X
	e.axis_value = 0.1
	_check(InputGlyphs.mode_for_event(e) == -1, "stick drift doesn't switch modes")


func test_mouse_jitter_is_ignored() -> void:
	var e := InputEventMouseMotion.new()
	e.relative = Vector2(1, 1)
	_check(InputGlyphs.mode_for_event(e) == -1, "1 px mouse jitter doesn't switch modes")


func test_every_action_has_a_joypad_event() -> void:
	var missing := PackedStringArray()
	for action: String in ["move_left", "move_right", "jump", "crouch", "crawl", "climb_up", "climb_down",
			"interact", "dim_light", "blend", "tongue", "color_wheel", "pause", "toggle_camera_menu",
			"toggle_tuning_menu", "toggle_hearing_zones", "camera_zoom_in", "camera_zoom_out"]:
		var has_pad := false
		for e: InputEvent in InputMap.action_get_events(action):
			has_pad = has_pad or e is InputEventJoypadButton or e is InputEventJoypadMotion
		if not has_pad:
			missing.append(action)
	_check(missing.is_empty(), "every gameplay action has a joypad event (missing: %s)" % ", ".join(missing))


func _check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
	else:
		_failures += 1
		push_error("FAIL: " + label)

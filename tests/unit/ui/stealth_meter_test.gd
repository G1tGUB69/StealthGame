extends SceneTree
## Dependency-free unit tests for the stealth indicator rule and on/off
## tuning toggles (in memory, no file I/O).
## Run: godot --headless --path . -s res://tests/unit/ui/stealth_meter_test.gd

const EXP := 1.0
const DARK := 0.01
const CLOSE_RANGE := 1
const NOT_BLENDED := -1

var _failures: int = 0
var _passes: int = 0


func _init() -> void:
	test_full_light_not_blended_is_fully_visible()
	test_half_light_halves_visibility()
	test_dark_is_hidden()
	test_hidden_in_prop_or_shadow_is_hidden()
	test_perfect_match_is_hidden()
	test_close_color_scales_by_chroma_ratio()
	test_wrong_color_counts_as_not_blended()
	test_tiers()
	test_toggle_sets_bool()
	test_toggle_csv_accepts_true_false_and_numbers()
	print("stealth_meter_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func _v(light: float, distance: int, hidden: bool = false) -> float:
	var close := StealthMeter.close_color_factor(1.5, 5.0)
	return StealthMeter.compute_visibility(light, EXP, DARK, distance, CLOSE_RANGE, close, hidden)


func test_full_light_not_blended_is_fully_visible() -> void:
	_check(is_equal_approx(_v(1.0, NOT_BLENDED), 1.0), "100% light, not blended = 1.0")


func test_half_light_halves_visibility() -> void:
	_check(is_equal_approx(_v(0.5, NOT_BLENDED), 0.5), "50% light = 0.5")


func test_dark_is_hidden() -> void:
	_check(is_zero_approx(_v(0.0, NOT_BLENDED)), "lights off = 0")


func test_hidden_in_prop_or_shadow_is_hidden() -> void:
	_check(is_zero_approx(_v(1.0, NOT_BLENDED, true)), "hidden = 0 even in full light")


func test_perfect_match_is_hidden() -> void:
	_check(is_zero_approx(_v(1.0, 0)), "perfect color match = 0")


func test_close_color_scales_by_chroma_ratio() -> void:
	_check(is_equal_approx(_v(1.0, 1), 0.3), "close color = 1.5 s / 5 s = 0.3")
	_check(is_equal_approx(_v(0.5, 1), 0.15), "close color at 50% light = 0.15")


func test_wrong_color_counts_as_not_blended() -> void:
	_check(is_equal_approx(_v(0.75, 3), 0.75), "wrong color = light only")


func test_tiers() -> void:
	_check(StealthMeter.tier_of(0.0, 0.35, 0.7) == "HIDDEN", "0 = HIDDEN")
	_check(StealthMeter.tier_of(0.3, 0.35, 0.7) == "LOW", "0.3 = LOW")
	_check(StealthMeter.tier_of(0.5, 0.35, 0.7) == "MEDIUM", "0.5 = MEDIUM")
	_check(StealthMeter.tier_of(0.9, 0.35, 0.7) == "HIGH", "0.9 = HIGH")


func _store() -> TuningStore:
	var hud := HudTuning.new()
	hud.show_stealth_meter = true
	var p := TuningParam.new()
	p.target = "hud"
	p.property = &"show_stealth_meter"
	p.max_value = 1.0
	p.step = 1.0
	p.is_toggle = true
	var cat := TuningCategory.new()
	cat.title = "Interface"
	cat.params = [p]
	var targets: Dictionary[String, Resource] = {"hud": hud}
	return TuningStore.new(targets, [cat])


func test_toggle_sets_bool() -> void:
	var s := _store()
	var p := s.find_param("hud", "show_stealth_meter")
	s.set_value(p, 0.0)
	_check(s.get_value(p) == 0.0, "toggle off reads 0")
	s.reset_to_defaults()
	_check(s.get_value(p) == 1.0, "reset restores on")


func test_toggle_csv_accepts_true_false_and_numbers() -> void:
	var s := _store()
	var p := s.find_param("hud", "show_stealth_meter")
	s.apply_csv("Interface,hud,show_stealth_meter,false\n")
	_check(s.get_value(p) == 0.0, "'false' turns it off")
	s.apply_csv("Interface,hud,show_stealth_meter,1\n")
	_check(s.get_value(p) == 1.0, "'1' turns it on")
	_check(s.to_csv().contains("hud,show_stealth_meter,1"), "exported as 1")


func _check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
	else:
		_failures += 1
		push_error("FAIL: " + label)

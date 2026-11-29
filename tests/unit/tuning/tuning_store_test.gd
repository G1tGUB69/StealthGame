extends SceneTree
## Dependency-free unit tests for TuningStore: value edits, dim-step lists,
## reset, and CSV export/import (in memory, no file I/O).
## Run: godot --headless --path . -s res://tests/unit/tuning/tuning_store_test.gd

var _failures: int = 0
var _passes: int = 0


func _init() -> void:
	test_set_value_clamps_and_snaps()
	test_set_value_keeps_int_properties_int()
	test_add_dim_step_inserts_sorted()
	test_remove_dim_step_respects_minimum()
	test_reset_restores_defaults()
	test_csv_round_trip_restores_values()
	test_csv_import_accepts_semicolon_and_decimal_comma()
	test_csv_import_skips_unknown_and_bad_rows()
	test_csv_import_sorts_list_values()
	print("tuning_store_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func _param(target: String, property: StringName, mn: float, mx: float, step: float,
		is_list: bool = false) -> TuningParam:
	var p := TuningParam.new()
	p.target = target
	p.property = property
	p.min_value = mn
	p.max_value = mx
	p.step = step
	p.is_list = is_list
	return p


func _store() -> TuningStore:
	var guard := GuardTuning.new()
	guard.detection_time = 0.6
	var chroma := ChromaGuardTuning.new()
	chroma.close_max_distance = 1
	var lighting := LightingTuning.new()
	lighting.dim_levels = PackedFloat32Array([1.0, 0.75, 0.5, 0.25])
	var detection := TuningCategory.new()
	detection.title = "Detection"
	detection.params = [
		_param("guard", &"detection_time", 0.1, 5.0, 0.05),
		_param("chroma_guard", &"close_max_distance", 0.0, 3.0, 1.0),
	]
	var light := TuningCategory.new()
	light.title = "Lighting"
	light.params = [_param("lighting", &"dim_levels", 0.05, 1.0, 0.05, true)]
	var targets: Dictionary[String, Resource] = {"guard": guard, "chroma_guard": chroma, "lighting": lighting}
	return TuningStore.new(targets, [detection, light])


func test_set_value_clamps_and_snaps() -> void:
	var s := _store()
	var p := s.find_param("guard", "detection_time")
	s.set_value(p, 9.0)
	_check(is_equal_approx(s.get_value(p), 5.0), "clamped to max")
	s.set_value(p, 1.234)
	_check(is_equal_approx(s.get_value(p), 1.25), "snapped to 0.05 step")


func test_set_value_keeps_int_properties_int() -> void:
	var s := _store()
	var p := s.find_param("chroma_guard", "close_max_distance")
	s.set_value(p, 2.0)
	_check(s.get_value(p) == 2.0 and typeof(p.property) == TYPE_STRING_NAME, "int property set to 2")


func test_add_dim_step_inserts_sorted() -> void:
	var s := _store()
	var p := s.find_param("lighting", "dim_levels")
	s.add_list_item(p, 0.6)
	var list := s.get_list(p)
	_check(list.size() == 5, "five dim steps")
	_check(is_equal_approx(list[2], 0.6), "60% lands between 75% and 50%")


func test_remove_dim_step_respects_minimum() -> void:
	var s := _store()
	var p := s.find_param("lighting", "dim_levels")
	for i: int in 5:
		s.remove_list_item(p, 0)
	_check(s.get_list(p).size() == 1, "never fewer than min_items (1)")


func test_reset_restores_defaults() -> void:
	var s := _store()
	var p := s.find_param("guard", "detection_time")
	var dims := s.find_param("lighting", "dim_levels")
	s.set_value(p, 3.0)
	s.add_list_item(dims, 0.6)
	s.reset_to_defaults()
	_check(is_equal_approx(s.get_value(p), 0.6), "detection time back to 0.6")
	_check(s.get_list(dims).size() == 4, "dim steps back to 4")


func test_csv_round_trip_restores_values() -> void:
	var source := _store()
	source.set_value(source.find_param("guard", "detection_time"), 2.5)
	source.add_list_item(source.find_param("lighting", "dim_levels"), 0.6)
	var csv := source.to_csv()
	var target := _store()
	var result := target.apply_csv(csv)
	_check(result["applied"] == 3 and result["skipped"] == 0, "3 rows applied")
	_check(is_equal_approx(target.get_value(target.find_param("guard", "detection_time")), 2.5), "value restored")
	_check(target.get_list(target.find_param("lighting", "dim_levels")).size() == 5, "dim list restored")


func test_csv_import_accepts_semicolon_and_decimal_comma() -> void:
	var s := _store()
	var result := s.apply_csv("category;target;property;value\nDetection;guard;detection_time;1,5\n")
	_check(result["applied"] == 1, "semicolon row applied")
	_check(is_equal_approx(s.get_value(s.find_param("guard", "detection_time")), 1.5), "1,5 read as 1.5")


func test_csv_import_skips_unknown_and_bad_rows() -> void:
	var s := _store()
	var text := "# comment\nDetection,guard,not_a_property,1\nDetection,guard,detection_time,abc\n\n"
	var result := s.apply_csv(text)
	_check(result["applied"] == 0 and result["skipped"] == 2, "unknown + non-numeric skipped")
	_check(is_equal_approx(s.get_value(s.find_param("guard", "detection_time")), 0.6), "value untouched")


func test_csv_import_sorts_list_values() -> void:
	var s := _store()
	s.apply_csv("Lighting,lighting,dim_levels,0.3|1|0.65\n")
	var list := s.get_list(s.find_param("lighting", "dim_levels"))
	_check(list.size() == 3 and is_equal_approx(list[0], 1.0) and is_equal_approx(list[2], 0.3),
		"imported dim steps sorted brightest first")


func _check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
	else:
		_failures += 1
		push_error("FAIL: " + label)

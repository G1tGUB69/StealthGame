extends SceneTree
## Integration test: TuningStore writes a real CSV file and a real save file,
## then reads them back into a fresh store. Uses the shipped .tres data.
## Cleans up its files in user:// afterwards.
## Run: godot --headless --path . -s res://tests/integration/tuning/tuning_csv_file_test.gd

const CSV_PATH := "user://_test_tuning_export.csv"
const CFG_PATH := "user://_test_tuning_save.cfg"

var _failures: int = 0
var _passes: int = 0


func _init() -> void:
	var source := _store()
	var dims := source.find_param("lighting", "dim_levels")
	source.set_value(source.find_param("chroma_guard", "detection_time"), 2.0)
	source.add_list_item(dims, 0.6)

	_check(source.export_csv(CSV_PATH) == OK, "CSV export writes a file")
	_check(source.save(CFG_PATH) == OK, "save writes a file")

	var from_csv := _store()
	from_csv.reset_to_defaults()
	var result := from_csv.import_csv(CSV_PATH)
	_check(result["error"] == OK and result["skipped"] == 0, "CSV imports with nothing skipped")
	_check(is_equal_approx(from_csv.get_value(from_csv.find_param("chroma_guard", "detection_time")), 2.0),
		"X = 2.0 s restored from CSV")
	_check(from_csv.get_list(from_csv.find_param("lighting", "dim_levels")).size() == 5,
		"5 dim steps restored from CSV")

	var from_cfg := _store()
	from_cfg.reset_to_defaults()
	_check(from_cfg.load_saved(CFG_PATH) == OK, "save file loads")
	_check(from_cfg.get_list(from_cfg.find_param("lighting", "dim_levels")).size() == 5,
		"5 dim steps restored from save")

	from_cfg.reset_to_defaults() # leave the shared .tres instances as shipped
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CSV_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG_PATH))
	print("tuning_csv_file_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func _store() -> TuningStore:
	var targets: Dictionary[String, Resource] = {
		"guard": load("res://assets/data/stealth/guard_tuning.tres"),
		"chroma_guard": load("res://assets/data/stealth/chroma_guard_tuning.tres"),
		"lighting": load("res://assets/data/lighting/lighting_tuning.tres"),
	}
	var cats: Array[TuningCategory] = [
		load("res://assets/data/tuning/detection_category.tres"),
		load("res://assets/data/tuning/lighting_category.tres"),
	]
	return TuningStore.new(targets, cats)


func _check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
	else:
		_failures += 1
		push_error("FAIL: " + label)

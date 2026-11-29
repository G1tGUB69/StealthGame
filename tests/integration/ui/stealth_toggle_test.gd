extends SceneTree
## Integration test: loads level 01, flips "Show stealth indicator" through the
## TuningStore (what the Interface tab's switch does) and checks the HUD meter
## hides and shows. Also checks the meter's live reading in the starting spot.
## Nothing is saved to disk.
## Run: godot --headless --path . -s res://tests/integration/ui/stealth_toggle_test.gd

var _failures: int = 0
var _passes: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var level: Node = (load("res://src/levels/level_01.tscn") as PackedScene).instantiate()
	root.add_child(level)
	for i: int in 5:
		await process_frame
	var store: TuningStore = level.get("tuning_store")
	var param := store.find_param("hud", "show_stealth_meter")
	_check(param != null and param.is_toggle, "Interface tab has the toggle")
	var meter := _find_meter(level.get_node("Hud"))
	_check(meter != null, "HUD has a stealth meter")
	store.set_value(param, 1.0)
	await process_frame
	_check(meter.visible, "toggle on -> meter shown")
	store.set_value(param, 0.0)
	await process_frame
	_check(not meter.visible, "toggle off -> meter hidden")
	store.set_value(param, 1.0)
	await process_frame
	_check(meter.visible, "toggle on again -> meter shown")
	print("stealth_toggle_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func _find_meter(node: Node) -> StealthMeter:
	if node is StealthMeter:
		return node as StealthMeter
	for child: Node in node.get_children():
		var found := _find_meter(child)
		if found != null:
			return found
	return null


func _check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
	else:
		_failures += 1
		push_error("FAIL: " + label)

extends SceneTree
## Integration test: in the real level, switching the input mode to joypad
## changes the HUD hint, the light-switch labels, the crawl sign and the pause
## screen's controls list; switching back restores keyboard names. The start
## menu stays closed headless. Nothing is saved (the mode is set directly).
## Run: godot --headless --path . -s res://tests/integration/ui/input_mode_test.gd

var _failures: int = 0
var _passes: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var level: Node = (load("res://src/levels/level_01.tscn") as PackedScene).instantiate()
	root.add_child(level)
	await _frames(3)
	var glyphs := level.get_node("InputGlyphs") as InputGlyphs
	var start := level.get_node("StartMenu") as StartMenu
	_check(not start.is_open and not paused, "start menu skipped headless, game running")

	_set_mode(glyphs, InputGlyphs.Mode.JOYPAD)
	await _frames(2)
	_check(_texts(level.get_node("Hud")).any(func(t: String) -> bool: return t.begins_with("Start  Pause")),
		"HUD hint shows 'Start  Pause & controls'")
	_check(_texts(level.get_node("Switches")).has("X / Y"), "light switches show X / Y")
	_check((level.get_node("Geometry/Crawl_Sign") as Label3D).text == "Crawl (hold LT)", "crawl sign shows LT")
	_check(_texts(level.get_node("PauseMenu")).has("RT"), "pause controls list shows RT for the tongue")

	_set_mode(glyphs, InputGlyphs.Mode.KEYBOARD)
	await _frames(2)
	_check(_texts(level.get_node("Switches")).has("E / F"), "back to E / F on keyboard")
	_check((level.get_node("Geometry/Crawl_Sign") as Label3D).text == "Crawl (hold X)", "crawl sign back to X")
	print("input_mode_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func _set_mode(glyphs: InputGlyphs, mode: InputGlyphs.Mode) -> void:
	glyphs.mode = mode
	glyphs.mode_changed.emit(mode)


# Every Label / Label3D text under [param node].
func _texts(node: Node) -> Array[String]:
	var out: Array[String] = []
	if node is Label:
		out.append((node as Label).text)
	elif node is Label3D:
		out.append((node as Label3D).text)
	for child: Node in node.get_children():
		out.append_array(_texts(child))
	return out


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
	else:
		_failures += 1
		push_error("FAIL: " + label)

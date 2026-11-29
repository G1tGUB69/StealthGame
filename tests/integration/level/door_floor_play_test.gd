extends SceneTree
## Integration test in the real level 01 (guards disabled, nothing saved):
## - walking right into the Blue door in Red stops at the door; in Blue the
##   door slides open and the chameleon walks through;
## - standing on the Green floor in Yellow falls through; in Green it holds.
## Run: godot --headless --path . -s res://tests/integration/level/door_floor_play_test.gd

const DOOR_X := 13.6
const GREEN_FLOOR_X := 51.8

var _failures: int = 0
var _passes: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var level: Node = (load("res://src/levels/level_01.tscn") as PackedScene).instantiate()
	root.add_child(level)
	for guard: Node in level.get_node("Guards").get_children():
		guard.process_mode = Node.PROCESS_MODE_DISABLED
	var player := level.get_node("Player") as Player
	await _physics(5)

	# Door: Red is blocked.
	player.set_color_index(0)
	_place(player, Vector3(11.6, 0.1, 0.0))
	Input.action_press(&"move_right")
	await _physics(90)
	_check(player.global_position.x < DOOR_X - 0.2, "Red chameleon is stopped at the Blue door (x=%.2f)" % player.global_position.x)
	# Blue opens it.
	player.set_color_index(4)
	await _physics(90)
	_check(player.global_position.x > DOOR_X + 0.5, "Blue chameleon walks through (x=%.2f)" % player.global_position.x)
	Input.action_release(&"move_right")

	# Floor: Yellow falls through the Green floor.
	player.set_color_index(2)
	_place(player, Vector3(GREEN_FLOOR_X, 0.3, 0.0))
	await _physics(40)
	_check(player.global_position.y < -1.0, "Yellow falls through the Green floor (y=%.2f)" % player.global_position.y)
	# Green stands on it.
	player.set_color_index(3)
	_place(player, Vector3(GREEN_FLOOR_X, 0.3, 0.0))
	await _physics(40)
	_check(player.global_position.y > -0.1, "Green stands on the Green floor (y=%.2f)" % player.global_position.y)

	print("door_floor_play_test: %d passed, %d failed" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func _place(player: Player, pos: Vector3) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO


func _physics(n: int) -> void:
	for i: int in n:
		await physics_frame


func _check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
	else:
		_failures += 1
		push_error("FAIL: " + label)

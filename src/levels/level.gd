extends Node3D
## Wires one level together: injects the player into guards, routes
## detection and goal events to the HUD, and binds the camera menu.
##
## Command-line user args (after "--"):
##   --camera-menu   open the camera settings menu on start
##   --anchor-mode   start with the camera locked to the first anchor

@onready var player: Player = $Player
@onready var camera_rig: CameraRig = $CameraRig
@onready var hud: Hud = $Hud
@onready var camera_menu: CameraSettingsMenu = $CameraSettingsMenu
@onready var goal: Goal = $Goal


func _ready() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"guard"):
		var guard := node as Guard
		guard.player = player
		guard.player_spotted.connect(_on_player_spotted)
	goal.reached.connect(_on_goal_reached)
	player.respawned.connect(camera_rig.snap_to_focus)
	hud.setup(player, camera_rig)
	camera_menu.setup(camera_rig)

	var args := OS.get_cmdline_user_args()
	if "--anchor-mode" in args:
		camera_rig.set_lock_mode(CameraSettings.LockMode.ANCHOR)
		camera_rig.snap_to_focus()
	if "--camera-menu" in args:
		camera_menu.open()


func _on_player_spotted(_guard: Guard) -> void:
	hud.show_message("SPOTTED!", Color(1.0, 0.3, 0.25))
	player.respawn()


func _on_goal_reached() -> void:
	hud.show_message("Level complete!", Color(0.5, 1.0, 0.6), 0.0)

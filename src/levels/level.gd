extends Node3D
## Wires one level together: injects the player into guards, routes
## detection and goal events to the HUD, and binds the camera menu and the
## color wheel.
##
## Command-line user args (after "--"), mainly for testing and screenshots:
##   --camera-menu    open the camera settings menu on start
##   --anchor-mode    start with the camera locked to the first anchor
##   --color-wheel    open the color wheel on start
##   --spawn-x=<x>    start the player at this X
##   --spawn-y=<y>    start the player at this Y
##   --color=<i>      start wearing palette color i (0 = Red)
##   --blend          blend into the wall at the spawn point on start
##   --default-camera use default camera options; don't load or save user ones
##   --lights-off     start with every light zone switched off
##   --lights-dim=<i> start every light zone at dim step i (0 = 100%, 3 = 25%)
##   --tuning-menu    open the Tuning menu on start
##   --tuning-tab=<i> select Tuning menu tab i (0 = Detection, 1 = Lighting, 2 = Hearing, 3 = Survival, 4 = Movement, 5 = Interface, 6 = Level)
##   --default-tuning ignore tuning saved in user://tuning.cfg
##   --hearing-zones  show every guard's hearing zones on start (H toggles)
##   --make-noise=<l> make one noise of loudness l (0 tiny, 1 small, 2 fair, 3 big) after 0.6 s
##   --hide           get into the hiding prop in reach of the spawn point after 0.2 s
##   --climb          grab the climb wall in reach of the spawn point after 0.2 s
##   --tongue         shoot the tongue after 0.4 s (combine with --hold=climb_up / crouch to aim)
##   --pause          open the pause screen on start
##   --skip-start-menu  don't show the controls selection screen (also skipped headless)
##   --input=<mode>   force prompts: keyboard, joypad or auto (not saved)
##   --no-guards      disable every guard (automated movement checks)
##   --hold=<action>  hold an input action from 0.3 s on (e.g. climb_up), for automated checks

## Level-wide lighting values (outdoor light level, dim steps).
@export var lighting: LightingTuning
## Shared tuning resources edited live by the Tuning menu. They are the same
## cached instances the guards load, so edits affect every guard at once.
@export var guard_tuning: GuardTuning
@export var chroma_guard_tuning: ChromaGuardTuning
## Oxygen timers and suffocation damage for hiding props.
@export var hiding_tuning: HidingTuning
## Fly (and future pickup) values.
@export var pickup_tuning: PickupTuning
## Interface options (stealth indicator on/off).
@export var hud_tuning: HudTuning
## Color door timing.
@export var door_tuning: ColorDoorTuning
## Tabs of the Tuning menu (Detection, Lighting, Hearing, Survival, Movement, Interface, Level).
@export var tuning_categories: Array[TuningCategory] = []

var tuning_store: TuningStore

var _guards: Array[Guard] = []
var _hearing_zones_visible: bool = false

@onready var player: Player = $Player
@onready var camera_rig: CameraRig = $CameraRig
@onready var hud: Hud = $Hud
@onready var camera_menu: CameraSettingsMenu = $CameraSettingsMenu
@onready var color_wheel: ColorWheel = $ColorWheel
@onready var goal: Goal = $Goal
@onready var tuning_menu: TuningMenu = $TuningMenu
@onready var noise_rings: NoiseRings = $NoiseRings
@onready var level_timer: LevelTimer = $LevelTimer
@onready var pause_menu: PauseMenu = $PauseMenu
@onready var input_glyphs: InputGlyphs = $InputGlyphs
@onready var start_menu: StartMenu = $StartMenu


func _ready() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"guard"):
		var guard := node as Guard
		_guards.append(guard)
		guard.player = player
		guard.player_spotted.connect(_on_player_spotted)
	goal.reached.connect(_on_goal_reached)
	player.ambient_light_level = lighting.outdoor_light_level
	noise_rings.setup(player.tuning)
	player.noise_made.connect(_on_player_noise)
	player.respawned.connect(camera_rig.snap_to_focus)
	player.died.connect(_on_player_died)
	for color_floor: Node in $ColorFloors.get_children():
		(color_floor as ColorFloor).setup(player)
	for fly: Node in $Flies.get_children():
		(fly as FlyPickup).eaten.connect(_on_fly_eaten)
	hud.setup(player, camera_rig)
	hud.setup_stealth_meter(guard_tuning, chroma_guard_tuning, hud_tuning)
	hud.setup_timer(level_timer)
	level_timer.expired.connect(_on_time_up)
	hud.setup_input(input_glyphs)
	pause_menu.setup_input(input_glyphs)
	start_menu.setup(input_glyphs)
	input_glyphs.mode_changed.connect(_on_input_mode_changed)
	_on_input_mode_changed(input_glyphs.mode)
	pause_menu.restart_requested.connect(_restart_level)
	pause_menu.camera_requested.connect(camera_menu.open)
	pause_menu.tuning_requested.connect(tuning_menu.open)
	pause_menu.quit_requested.connect(func() -> void: get_tree().quit())
	camera_menu.setup(camera_rig)
	color_wheel.setup(player.palette, player.color_index)
	color_wheel.color_chosen.connect(player.set_color_index)

	var targets: Dictionary[String, Resource] = {
		"guard": guard_tuning,
		"chroma_guard": chroma_guard_tuning,
		"lighting": lighting,
		"player": player.tuning,
		"hiding": hiding_tuning,
		"pickups": pickup_tuning,
		"hud": hud_tuning,
		"timer": level_timer.tuning,
		"doors": door_tuning,
	}
	tuning_store = TuningStore.new(targets, tuning_categories)
	if not "--default-tuning" in OS.get_cmdline_user_args():
		tuning_store.load_saved()
	tuning_menu.setup(tuning_store)
	_apply_launch_args(OS.get_cmdline_user_args())


func _apply_launch_args(args: PackedStringArray) -> void:
	if "--default-camera" in args:
		camera_rig.persist_settings = false # ignore and never overwrite the player's saved options
		camera_rig.reset_to_defaults()
		camera_rig.snap_to_focus()
	for arg: String in args:
		if arg.begins_with("--spawn-x="):
			player.global_position.x = arg.get_slice("=", 1).to_float()
			player.spawn_position = player.global_position
			camera_rig.snap_to_focus()
		elif arg.begins_with("--spawn-y="):
			player.global_position.y = arg.get_slice("=", 1).to_float()
			player.spawn_position = player.global_position
			camera_rig.snap_to_focus()
		elif arg.begins_with("--color="):
			color_wheel.choose(arg.get_slice("=", 1).to_int())
		elif arg.begins_with("--lights-dim="):
			var steps := arg.get_slice("=", 1).to_int()
			for zone: LightZone in _light_zones():
				for i: int in steps:
					zone.cycle_dim()
	if "--lights-off" in args:
		for zone: LightZone in _light_zones():
			zone.set_on(false)
	if "--anchor-mode" in args:
		camera_rig.set_lock_mode(CameraSettings.LockMode.ANCHOR)
		camera_rig.snap_to_focus()
	if "--hide" in args:
		get_tree().create_timer(0.2).timeout.connect(func() -> void:
			var spot := player.get_hiding_spot_in_reach()
			if spot != null:
				player.enter_hiding(spot))
	for arg: String in args:
		if arg.begins_with("--hold="):
			var action := StringName(arg.get_slice("=", 1))
			if InputMap.has_action(action):
				get_tree().create_timer(0.3).timeout.connect(func() -> void: Input.action_press(action))
	if "--no-guards" in args:
		for guard: Guard in _guards:
			guard.process_mode = Node.PROCESS_MODE_DISABLED
			guard.visible = false
	if "--tongue" in args:
		get_tree().create_timer(0.4).timeout.connect(player.fire_tongue)
	if "--climb" in args:
		get_tree().create_timer(0.2).timeout.connect(func() -> void:
			player.start_climbing(player.get_climb_wall_in_reach()))
	if "--blend" in args:
		# Area overlaps are reported after the first physics frames.
		await get_tree().create_timer(0.2).timeout
		player.toggle_blend()
	if "--color-wheel" in args:
		color_wheel.open()
	if "--camera-menu" in args:
		camera_menu.open()
	if "--hearing-zones" in args:
		_set_hearing_zones_visible(true)
	for arg: String in args:
		if arg.begins_with("--make-noise="):
			var loudness := clampi(arg.get_slice("=", 1).to_int(), 0, 3)
			get_tree().create_timer(0.6).timeout.connect(func() -> void: player.make_noise(loudness))
	var forced_input := ""
	for arg: String in args:
		if arg.begins_with("--input="):
			forced_input = arg.get_slice("=", 1)
	if forced_input == "joypad":
		input_glyphs.preference = InputGlyphs.Preference.JOYPAD
		input_glyphs.mode = InputGlyphs.Mode.JOYPAD
		input_glyphs.mode_changed.emit(input_glyphs.mode)
	elif forced_input == "keyboard":
		input_glyphs.preference = InputGlyphs.Preference.KEYBOARD
		input_glyphs.mode = InputGlyphs.Mode.KEYBOARD
		input_glyphs.mode_changed.emit(input_glyphs.mode)
	var opens_screen := false
	for flag: String in ["--pause", "--tuning-menu", "--camera-menu", "--color-wheel"]:
		opens_screen = opens_screen or flag in args
	if not opens_screen and not "--skip-start-menu" in args and DisplayServer.get_name() != "headless":
		start_menu.open()
	if "--pause" in args:
		pause_menu.open()
	if "--tuning-menu" in args:
		tuning_menu.open()
	for arg: String in args:
		if arg.begins_with("--tuning-tab="):
			tuning_menu.show_tab(arg.get_slice("=", 1).to_int())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_hearing_zones"):
		_set_hearing_zones_visible(not _hearing_zones_visible)


func _set_hearing_zones_visible(zones_visible: bool) -> void:
	_hearing_zones_visible = zones_visible
	for guard: Guard in _guards:
		guard.set_hearing_zones_visible(zones_visible)


func _on_player_noise(pos: Vector3, loudness: int) -> void:
	noise_rings.spawn(pos, loudness)
	var heard := false
	for guard: Guard in _guards:
		if guard.hear_noise(pos, loudness):
			heard = true
	hud.show_noise(loudness, heard)


func _light_zones() -> Array[LightZone]:
	var zones: Array[LightZone] = []
	for node: Node in $Lights.get_children():
		if node is LightZone:
			zones.append(node as LightZone)
	return zones


func _on_player_spotted(_guard: Guard) -> void:
	hud.show_message("SPOTTED!", Color(1.0, 0.3, 0.25))
	player.respawn()


func _on_player_died() -> void:
	hud.show_message("Out of air! You passed out.", Color(0.6, 0.85, 1.0))
	player.respawn()
	player.restore_life()


func _on_fly_eaten(_fly: FlyPickup) -> void:
	hud.show_message("Yum! +%d life" % roundi(pickup_tuning.fly_life), Color(0.55, 1.0, 0.6), 1.0)


## Points every key hint in the level at keyboard or joypad names.
func _on_input_mode_changed(_mode: InputGlyphs.Mode) -> void:
	var pad := input_glyphs.is_joypad()
	var switch_text := "%s / %s" % [input_glyphs.name_of("interact"), input_glyphs.name_of("dim_light")]
	for node: Node in get_tree().get_nodes_in_group(&"light_switch"):
		(node as LightSwitch).set_prompt_text(switch_text)
	($Geometry/Crawl_Sign as Label3D).text = "Crawl (hold %s)" % input_glyphs.name_of("crawl")
	camera_menu.set_input_mode(pad)
	tuning_menu.set_input_mode(pad)


func _on_time_up() -> void:
	hud.show_message("Time's up! Back to the start.", Color(1.0, 0.5, 0.3))
	player.respawn()
	player.restore_life()
	level_timer.restart()


func _restart_level() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_goal_reached() -> void:
	level_timer.stop()
	var text := "Level complete!"
	if level_timer.tuning.timer_enabled:
		text += "  Time: %s" % LevelTimer.format_time(level_timer.elapsed)
	hud.show_message(text, Color(0.5, 1.0, 0.6), 0.0)

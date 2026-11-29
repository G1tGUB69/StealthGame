class_name Hud
extends CanvasLayer
## Minimal HUD: stealth status, current color, blend quality, camera mode,
## life and oxygen bars, prompts, controls and transient messages. Listens to signals only; owns no gameplay state.

@export var message_duration: float = 2.0

var _status_label: Label
var _camera_label: Label
var _color_swatch: ColorRect
var _color_label: Label
var _light_label: Label
var _noise_label: Label
var _noise_timer: float = 0.0
var _switch_prompt: Label
var _message_label: Label
var _message_timer: float = 0.0
var _life_bar: ProgressBar
var _life_label: Label
var _oxygen_box: VBoxContainer
var _oxygen_bar: ProgressBar
var _oxygen_label: Label
var _oxygen_fill: StyleBoxFlat
var _bars_box: VBoxContainer
var _stealth_meter: StealthMeter
var _timer_label: Label
var _timer: LevelTimer
var _player: Player
var _rig: CameraRig


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_status_label = _add_label(Vector2(16, 12), 20)
	_camera_label = _add_label(Vector2(16, 40), 16)

	_color_swatch = ColorRect.new()
	_color_swatch.position = Vector2(16, 68)
	_color_swatch.size = Vector2(22, 22)
	add_child(_color_swatch)
	_color_label = _add_label(Vector2(46, 66), 18)
	_light_label = _add_label(Vector2(16, 96), 18)
	_noise_label = _add_label(Vector2(16, 124), 18)

	_switch_prompt = _add_label(Vector2.ZERO, 20)
	_make_full_width(_switch_prompt, 1.0, -84.0)
	_switch_prompt.modulate = Color(1.0, 0.95, 0.7)

	var controls := _add_label(Vector2(16, 0), 14)
	controls.anchor_top = 1.0
	controls.anchor_bottom = 1.0
	controls.offset_top = -34.0
	controls.text = "A/D move   Space jump   S crouch   W climb   R tongue   Q color wheel   1-7 color   B blend   E hide / light   F dim   H hearing   Esc camera   F2 tuning   P pause"
	controls.modulate = Color(1, 1, 1, 0.7)
	_message_label = _add_label(Vector2.ZERO, 40)
	_make_full_width(_message_label, 0.0, 90.0)
	_build_bars()


func _process(delta: float) -> void:
	if _stealth_meter != null:
		_stealth_meter.refresh()
	if _player != null and _player.get_switch_in_reach() != null:
		_refresh_switch_prompt() # the switch's zone may not cover the player
	if _noise_timer > 0.0:
		_noise_timer -= delta
		if _noise_timer <= 0.0:
			_noise_label.text = ""
	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0:
			_message_label.text = ""


## Binds to the player and camera rig and starts listening.
func setup(player: Player, rig: CameraRig) -> void:
	_player = player
	_rig = rig
	player.hidden_changed.connect(func(_h: bool) -> void: _refresh_status())
	player.crouch_changed.connect(func(_c: bool) -> void: _refresh_status())
	player.color_changed.connect(func(_i: int) -> void: _refresh_status())
	player.blend_changed.connect(func(_b: bool, _box: ColorBox) -> void: _refresh_status())
	player.blend_failed.connect(func() -> void:
		show_message("No colored wall to blend into", Color(1, 1, 1, 0.8), 1.2))
	rig.settings_changed.connect(func(_s: CameraSettings) -> void: _refresh_camera())
	player.light_level_changed.connect(func(_l: float) -> void: _refresh_light())
	player.switch_in_reach_changed.connect(func(_s: LightSwitch) -> void: _refresh_switch_prompt())
	player.hiding_in_reach_changed.connect(func(_s: HidingSpot) -> void: _refresh_switch_prompt())
	player.hiding_changed.connect(func(spot: HidingSpot) -> void:
		_oxygen_box.visible = spot != null
		_refresh_status()
		_refresh_switch_prompt())
	player.oxygen_changed.connect(_on_oxygen_changed)
	player.climbing_changed.connect(func(_w: ClimbWall) -> void: _refresh_status())
	player.swinging_changed.connect(func(_s: bool) -> void: _refresh_status())
	player.life_changed.connect(_on_life_changed)
	_on_life_changed(player.life, player.tuning.max_life)
	_refresh_status()
	_refresh_camera()
	_refresh_light()
	_refresh_switch_prompt()


## Adds the stealth indicator under the life/oxygen bars (toggle: [member HudTuning.show_stealth_meter]).
func setup_stealth_meter(guard_tuning: GuardTuning, chroma_tuning: ChromaGuardTuning,
		hud_tuning: HudTuning) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 6.0
	_bars_box.add_child(spacer)
	_stealth_meter = StealthMeter.new()
	_bars_box.add_child(_stealth_meter)
	_stealth_meter.setup(_player, guard_tuning, chroma_tuning, hud_tuning)
	spacer.visible = _stealth_meter.visible
	_stealth_meter.visibility_changed.connect(func() -> void: spacer.visible = _stealth_meter.visible)


## Shows the level countdown at the top centre (hidden when the timer is off).
func setup_timer(timer: LevelTimer) -> void:
	_timer = timer
	_timer_label = _add_label(Vector2.ZERO, 30)
	_make_full_width(_timer_label, 0.0, 8.0)
	timer.ticked.connect(func(_t: float) -> void: _refresh_timer())
	timer.tuning.changed.connect(_refresh_timer)
	_refresh_timer()


func _refresh_timer() -> void:
	var tuning := _timer.tuning
	_timer_label.visible = tuning.timer_enabled
	_timer_label.text = "Time  %s" % LevelTimer.format_time(_timer.time_left)
	_timer_label.modulate = Color(1.0, 0.4, 0.35) if _timer.time_left <= tuning.warning_time else Color(1, 1, 1, 0.9)


## Shows the player's last noise; [param heard] adds "→ heard!" when a guard heard it.
func show_noise(loudness: int, heard: bool) -> void:
	const COLORS: Array[Color] = [Color(0.5, 0.85, 1.0), Color(1.0, 0.85, 0.3), Color(1.0, 0.45, 0.25)]
	_noise_label.text = "Noise: %s%s" % [StealthNoise.name_of(loudness).to_upper(), "  → heard!" if heard else ""]
	_noise_label.modulate = COLORS[loudness]
	_noise_timer = 0.6


func _refresh_light() -> void:
	var level := _player.get_light_level()
	if level <= 0.0:
		_light_label.text = "Light: DARK (undetectable)"
		_light_label.modulate = Color(0.55, 0.65, 1.0)
	else:
		_light_label.text = "Light: %d%%" % roundi(level * 100.0)
		_light_label.modulate = Color(1.0, 0.95, 0.6).lerp(Color(0.6, 0.65, 0.8), 1.0 - level)
	_refresh_status()
	_refresh_switch_prompt()


func _refresh_switch_prompt() -> void:
	if _player.is_in_hiding():
		_switch_prompt.text = "[E] Get out of the %s" % _player.hiding_spot.get_kind_name()
		return
	var spot := _player.get_hiding_spot_in_reach()
	if spot != null:
		_switch_prompt.text = "[E] Hide in the %s  (%.0f s of air)" % [spot.get_kind_name(), spot.get_oxygen()]
		return
	var light_switch := _player.get_switch_in_reach()
	if light_switch == null:
		_switch_prompt.text = ""
		return
	var level := light_switch.get_light_level()
	var state := "OFF" if level <= 0.0 else "%d%%" % roundi(level * 100.0)
	_switch_prompt.text = "Lights %s    [E] on/off    [F] dim" % state


## Shows [param text] in the centre for [member message_duration] seconds (0 = until replaced).
func show_message(text: String, color: Color = Color.WHITE, duration: float = -1.0) -> void:
	_message_label.text = text
	_message_label.modulate = color
	_message_timer = message_duration if duration < 0.0 else duration


func _refresh_status() -> void:
	var palette := _player.palette
	_color_swatch.color = palette.get_color(_player.color_index)
	_color_label.text = palette.get_color_name(_player.color_index)

	if _player.is_in_hiding():
		_status_label.text = "HIDING IN THE %s" % _player.hiding_spot.get_kind_name().to_upper()
		_status_label.modulate = Color(0.5, 1.0, 0.8)
	elif _player.is_swinging:
		_status_label.text = "SWINGING  (A/D swing, W/S reel, Space let go)"
		_status_label.modulate = Color(1.0, 0.65, 0.8)
	elif _player.is_climbing and not _player.is_blended:
		var wall := _player.get_climb_wall_in_reach()
		_status_label.text = "CLIMBING%s" % ("" if wall == null else " (%s wall)" % palette.get_color_name(wall.color_index))
		_status_label.modulate = Color(0.85, 0.95, 1.0)
	elif _player.is_blended:
		var box := _player.get_blend_box()
		var d := _player.get_blend_color_distance()
		var wall := palette.get_color_name(box.color_index)
		if d == 0:
			_status_label.text = "BLENDED: perfect match (%s)" % wall
			_status_label.modulate = Color(0.5, 1.0, 0.8)
		elif d == 1:
			_status_label.text = "BLENDED: close color (%s wall), detected slowly" % wall
			_status_label.modulate = Color(1.0, 0.9, 0.5)
		else:
			_status_label.text = "BLENDED: wrong color (%s wall)" % wall
			_status_label.modulate = Color(1.0, 0.6, 0.5)
	elif _player.get_light_level() <= 0.0:
		_status_label.text = "IN THE DARK"
		_status_label.modulate = Color(0.55, 0.65, 1.0)
	elif _player.is_hidden():
		_status_label.text = "HIDDEN"
		_status_label.modulate = Color(0.5, 1.0, 0.8)
	elif _player.is_crouching:
		_status_label.text = "Crouching"
		_status_label.modulate = Color(1.0, 0.9, 0.5)
	else:
		_status_label.text = "Visible"
		_status_label.modulate = Color(1.0, 0.6, 0.5)


func _refresh_camera() -> void:
	var text := "Camera: follow character"
	if _rig.settings.lock_mode == CameraSettings.LockMode.ANCHOR and _rig.get_current_anchor():
		text = "Camera: anchor '%s'" % _rig.get_current_anchor().name
	_camera_label.text = text


func _on_life_changed(life: float, max_life: float) -> void:
	_life_bar.max_value = max_life
	_life_bar.value = life
	_life_label.text = "Life  %d / %d" % [ceili(life), roundi(max_life)]


func _on_oxygen_changed(oxygen: float, capacity: float) -> void:
	_oxygen_bar.max_value = maxf(capacity, 0.01)
	_oxygen_bar.value = maxf(oxygen, 0.0)
	if oxygen >= 0.0:
		_oxygen_label.text = "Oxygen  %.1f s" % oxygen
		_oxygen_label.modulate = Color(0.6, 0.9, 1.0)
	else:
		_oxygen_label.text = "NO AIR!  losing life (%.1f s)" % oxygen
		_oxygen_label.modulate = Color(1.0, 0.4, 0.35)


func _build_bars() -> void:
	var box := VBoxContainer.new()
	box.anchor_left = 1.0
	box.anchor_right = 1.0
	box.offset_left = -296.0
	box.offset_right = -16.0
	box.offset_top = 12.0
	box.add_theme_constant_override(&"separation", 2)
	add_child(box)
	_bars_box = box
	_life_label = _add_box_label(box)
	_life_bar = _make_bar(box, Color(0.35, 0.85, 0.4))
	_oxygen_box = VBoxContainer.new()
	_oxygen_box.add_theme_constant_override(&"separation", 2)
	_oxygen_box.visible = false
	box.add_child(_oxygen_box)
	_oxygen_label = _add_box_label(_oxygen_box)
	_oxygen_bar = _make_bar(_oxygen_box, Color(0.4, 0.75, 1.0))


func _add_box_label(parent: Container) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", 16)
	label.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.8))
	parent.add_child(label)
	return label


func _make_bar(parent: Container, fill_color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(280, 14)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.0, 0.0, 0.0, 0.55)
	bg.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override(&"background", bg)
	bar.add_theme_stylebox_override(&"fill", fill)
	parent.add_child(bar)
	return bar


## Stretches [param label] across the screen, centred, at [param offset_y]
## from the top ([param anchor_y] = 0) or the bottom ([param anchor_y] = 1).
func _make_full_width(label: Label, anchor_y: float, offset_y: float) -> void:
	label.anchor_left = 0.0
	label.anchor_right = 1.0
	label.anchor_top = anchor_y
	label.anchor_bottom = anchor_y
	label.offset_left = 0.0
	label.offset_right = 0.0
	label.offset_top = offset_y
	label.offset_bottom = offset_y + 48.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _add_label(pos: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.position = pos
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.8))
	add_child(label)
	return label

class_name Hud
extends CanvasLayer
## In-game HUD, grouped into translucent panels (see docs/ux-review.md):
## - top left: one status panel (state line; color · light; last noise or camera notice);
## - top centre: level timer;
## - top right: life, oxygen (while hidden) and the stealth indicator;
## - bottom centre: the context prompt (switch / hiding prop), only when relevant;
## - bottom left: a short hint, "P Pause & controls · F2 Tuning".
## Listens to signals only; owns no gameplay state.

@export var message_duration: float = 2.0
## How long the noise / camera notice line stays, s.
@export var notice_duration: float = 1.2

const NOISE_COLORS: Array[Color] = [Color(0.78, 0.82, 0.92), Color(0.5, 0.85, 1.0), Color(1.0, 0.85, 0.3), Color(1.0, 0.45, 0.25)]

var _status_label: Label
var _color_swatch: ColorRect
var _detail_label: Label
var _notice_label: Label
var _notice_timer: float = 0.0
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _message_label: Label
var _message_timer: float = 0.0
var _life_bar: ProgressBar
var _life_label: Label
var _oxygen_box: VBoxContainer
var _oxygen_bar: ProgressBar
var _oxygen_label: Label
var _bars_box: VBoxContainer
var _stealth_meter: StealthMeter
var _timer_panel: PanelContainer
var _timer_label: Label
var _timer: LevelTimer
var _player: Player
var _rig: CameraRig
var _last_lock_text: String = ""
var _glyphs: InputGlyphs
var _hint_label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_status_panel()
	_build_bars()
	_build_prompt()
	_build_hint()
	_message_label = _make_label(40)
	_message_label.add_theme_constant_override(&"outline_size", 8)
	_message_label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.75))
	_place_full_width(_message_label, 0.0, 96.0)
	add_child(_message_label)


func _process(delta: float) -> void:
	if _stealth_meter != null:
		_stealth_meter.refresh()
	if _player != null and _player.get_switch_in_reach() != null:
		_refresh_prompt() # the switch's zone may not cover the player
	if _notice_timer > 0.0:
		_notice_timer -= delta
		if _notice_timer <= 0.0:
			_notice_label.visible = false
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
	player.crawl_changed.connect(func(_c: bool) -> void: _refresh_status())
	player.color_changed.connect(func(_i: int) -> void:
		_refresh_status()
		_refresh_prompt())
	player.door_in_reach_changed.connect(func(_d: ColorDoor) -> void: _refresh_prompt())
	player.blend_changed.connect(func(_b: bool, _box: ColorBox) -> void: _refresh_status())
	player.blend_failed.connect(func() -> void:
		show_message("No colored wall to blend into", Color(1, 1, 1, 0.8), 1.2))
	rig.settings_changed.connect(func(_s: CameraSettings) -> void: _on_camera_changed())
	player.light_level_changed.connect(func(_l: float) -> void:
		_refresh_status()
		_refresh_prompt())
	player.switch_in_reach_changed.connect(func(_s: LightSwitch) -> void: _refresh_prompt())
	player.hiding_in_reach_changed.connect(func(_s: HidingSpot) -> void: _refresh_prompt())
	player.hiding_changed.connect(func(spot: HidingSpot) -> void:
		_oxygen_box.visible = spot != null
		_refresh_status()
		_refresh_prompt())
	player.oxygen_changed.connect(_on_oxygen_changed)
	player.climbing_changed.connect(func(_w: ClimbWall) -> void: _refresh_status())
	player.swinging_changed.connect(func(_s: bool) -> void: _refresh_status())
	player.life_changed.connect(_on_life_changed)
	_on_life_changed(player.life, player.tuning.max_life)
	_last_lock_text = _camera_lock_text()
	_refresh_status()
	_refresh_prompt()


## Makes the prompts and the hint use keyboard or joypad names from [param glyphs].
func setup_input(glyphs: InputGlyphs) -> void:
	_glyphs = glyphs
	glyphs.mode_changed.connect(func(_m: InputGlyphs.Mode) -> void:
		_refresh_hint()
		_refresh_prompt())
	_refresh_hint()
	_refresh_prompt()


func _key(action: String) -> String:
	return "[%s]" % (_glyphs.name_of(action) if _glyphs != null else InputGlyphs.name_for(action, InputGlyphs.Mode.KEYBOARD))


func _refresh_hint() -> void:
	_hint_label.text = "%s  Pause & controls    ·    %s  Tuning" % [_glyphs.name_of("pause"), _glyphs.name_of("tuning")]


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
	_timer_label = _make_label(26)
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.custom_minimum_size.x = 150.0
	_timer_panel = UiTheme.hud_panel(_timer_label)
	_timer_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_timer_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_timer_panel.offset_top = 12.0
	add_child(_timer_panel)
	timer.ticked.connect(func(_t: float) -> void: _refresh_timer())
	timer.tuning.changed.connect(_refresh_timer)
	_refresh_timer()


## Shows the player's last noise in the status panel; [param heard] adds "→ heard!".
func show_noise(loudness: int, heard: bool) -> void:
	_show_notice("Noise: %s%s" % [StealthNoise.name_of(loudness).to_upper(), "  → heard!" if heard else ""],
		NOISE_COLORS[loudness], 0.6)


## Shows [param text] in the centre for [member message_duration] seconds (0 = until replaced).
func show_message(text: String, color: Color = Color.WHITE, duration: float = -1.0) -> void:
	_message_label.text = text
	_message_label.modulate = color
	_message_timer = message_duration if duration < 0.0 else duration


func _refresh_timer() -> void:
	var tuning := _timer.tuning
	_timer_panel.visible = tuning.timer_enabled
	_timer_label.text = LevelTimer.format_time(_timer.time_left)
	_timer_label.modulate = Color(1.0, 0.4, 0.35) if _timer.time_left <= tuning.warning_time else Color.WHITE


func _refresh_prompt() -> void:
	var text := ""
	if _player.is_in_hiding():
		text = "%s  Get out of the %s" % [_key("interact"), _player.hiding_spot.get_kind_name()]
	elif _player.get_hiding_spot_in_reach() != null:
		var spot := _player.get_hiding_spot_in_reach()
		text = "%s  Hide in the %s  ·  %.0f s of air" % [_key("interact"), spot.get_kind_name(), spot.get_oxygen()]
	elif _player.get_door_in_reach() != null and not ColorDoor.can_open(
			_player.color_index, _player.get_door_in_reach().color_index):
		var door := _player.get_door_in_reach()
		text = "%s door  ·  needs %s  ·  %s  color wheel" % [door.get_color_name(), door.get_color_name(), _key("color_wheel")]
	elif _player.get_switch_in_reach() != null:
		var level := _player.get_switch_in_reach().get_light_level()
		var state := "off" if level <= 0.0 else "%d%%" % roundi(level * 100.0)
		text = "Lights %s   ·   %s  on / off   ·   %s  dim" % [state, _key("interact"), _key("dim_light")]
	_prompt_label.text = text
	_prompt_panel.visible = not text.is_empty()


func _refresh_status() -> void:
	var palette := _player.palette
	var light := _player.get_light_level()
	_color_swatch.color = palette.get_color(_player.color_index)
	_detail_label.text = "%s   ·   Light %s" % [palette.get_color_name(_player.color_index),
		"dark" if light <= 0.0 else "%d%%" % roundi(light * 100.0)]
	var state := _status_text()
	_status_label.text = state[0]
	_status_label.modulate = state[1]


## [text, color] for the top status line.
func _status_text() -> Array:
	var palette := _player.palette
	if _player.is_in_hiding():
		return ["Hiding in the %s" % _player.hiding_spot.get_kind_name(), Color(0.5, 1.0, 0.8)]
	if _player.is_swinging:
		return ["Swinging   (A/D swing · W/S reel · Space let go)", Color(1.0, 0.65, 0.8)]
	if _player.is_climbing and not _player.is_blended:
		var wall := _player.get_climb_wall_in_reach()
		var wall_text := "" if wall == null else " the %s%s wall" % [
			"quiet " if wall.quiet else "", palette.get_color_name(wall.color_index)]
		return ["Climbing%s" % wall_text, Color(0.85, 0.95, 1.0)]
	if _player.is_blended:
		var color_name := palette.get_color_name(_player.get_blend_box().color_index)
		var place := ("in the %s bush" if _player.is_blended_in_bush() else "on %s") % color_name
		match _player.get_blend_color_distance():
			0:
				return ["Blended: perfect match %s" % place, Color(0.5, 1.0, 0.8)]
			1:
				return ["Blended: close color %s" % place, Color(1.0, 0.9, 0.5)]
			_:
				return ["Blended: wrong color %s" % place, Color(1.0, 0.6, 0.5)]
	if _player.get_light_level() <= 0.0:
		return ["In the dark", Color(0.6, 0.7, 1.0)]
	if _player.is_hidden():
		return ["Hidden in shadow", Color(0.5, 1.0, 0.8)]
	if _player.is_crawling:
		return ["Crawling", Color(0.75, 0.95, 0.75)]
	if _player.is_crouching:
		return ["Crouching", Color(1.0, 0.9, 0.5)]
	return ["Visible", Color(1.0, 0.6, 0.5)]


func _on_camera_changed() -> void:
	var text := _camera_lock_text()
	if text != _last_lock_text: # only lock / anchor changes, not every slider move
		_last_lock_text = text
		_show_notice(text, UiTheme.TEXT_DIM, notice_duration)


func _camera_lock_text() -> String:
	if _rig.settings.lock_mode == CameraSettings.LockMode.ANCHOR and _rig.get_current_anchor():
		return "Camera: anchor '%s'" % _rig.get_current_anchor().name
	return "Camera: follows you"


func _show_notice(text: String, color: Color, duration: float) -> void:
	_notice_label.text = text
	_notice_label.modulate = color
	_notice_label.visible = true
	_notice_timer = duration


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


func _build_status_panel() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 4)
	_status_label = _make_label(19)
	box.add_child(_status_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	_color_swatch = ColorRect.new()
	_color_swatch.custom_minimum_size = Vector2(16, 16)
	_color_swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_color_swatch)
	_detail_label = _make_label(15)
	_detail_label.modulate = UiTheme.TEXT
	row.add_child(_detail_label)
	box.add_child(row)
	_notice_label = _make_label(14)
	_notice_label.visible = false
	box.add_child(_notice_label)
	var panel := UiTheme.hud_panel(box)
	panel.position = Vector2(14, 12)
	add_child(panel)


func _build_bars() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 2)
	_bars_box = box
	_life_label = _make_label(15)
	box.add_child(_life_label)
	_life_bar = _make_bar(box, Color(0.35, 0.85, 0.4))
	_oxygen_box = VBoxContainer.new()
	_oxygen_box.add_theme_constant_override(&"separation", 2)
	_oxygen_box.visible = false
	box.add_child(_oxygen_box)
	_oxygen_label = _make_label(15)
	_oxygen_box.add_child(_oxygen_label)
	_oxygen_bar = _make_bar(_oxygen_box, Color(0.4, 0.75, 1.0))
	var panel := UiTheme.hud_panel(box)
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.offset_right = -14.0
	panel.offset_top = 12.0
	add_child(panel)


func _build_prompt() -> void:
	_prompt_label = _make_label(18)
	_prompt_label.modulate = Color(1.0, 0.95, 0.75)
	_prompt_panel = UiTheme.hud_panel(_prompt_label)
	_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt_panel.offset_bottom = -64.0
	_prompt_panel.visible = false
	add_child(_prompt_panel)


func _build_hint() -> void:
	var hint := _make_label(14)
	_hint_label = hint
	hint.text = "P  Pause & controls    ·    F2  Tuning"
	hint.modulate = UiTheme.TEXT_DIM
	var panel := UiTheme.hud_panel(hint)
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = 14.0
	panel.offset_bottom = -12.0
	add_child(panel)


func _make_bar(parent: Container, fill_color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(StealthMeter.BAR_WIDTH, 14)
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
func _place_full_width(label: Label, anchor_y: float, offset_y: float) -> void:
	label.anchor_left = 0.0
	label.anchor_right = 1.0
	label.anchor_top = anchor_y
	label.anchor_bottom = anchor_y
	label.offset_top = offset_y
	label.offset_bottom = offset_y + 56.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _make_label(font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.8))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

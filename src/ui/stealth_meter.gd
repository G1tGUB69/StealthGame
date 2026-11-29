class_name StealthMeter
extends VBoxContainer
## HUD indicator of how visible the chameleon is, from light and color.
##
## [code]visibility = light_factor × color_factor[/code] (0 = invisible, 1 = fully exposed):
## - light_factor = light ^ guard darkness strength, 0 at or below the full-dark threshold;
## - color_factor = 1 when not blended or blended in a wrong color, the Chroma
##   Guard's (time to detect ÷ close-color time) for a close color, 0 for a
##   perfect match;
## - hiding in a prop or crouching in a shadow = 0.
## Color only fools the Chroma Guard; the breakdown line says so.
## Call [method setup] once, then [method refresh] each frame.

const BAR_WIDTH := 280.0

var _player: Player
var _guard_tuning: GuardTuning
var _chroma_tuning: ChromaGuardTuning
var _hud_tuning: HudTuning
var _title: Label
var _bar: ProgressBar
var _fill: StyleBoxFlat
var _detail: Label


## Binds the meter to the player and the tuning it reads.
func setup(player: Player, guard_tuning: GuardTuning, chroma_tuning: ChromaGuardTuning,
		hud_tuning: HudTuning) -> void:
	_player = player
	_guard_tuning = guard_tuning
	_chroma_tuning = chroma_tuning
	_hud_tuning = hud_tuning
	add_theme_constant_override(&"separation", 2)
	_title = _make_label(16)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.custom_minimum_size = Vector2(BAR_WIDTH, 14)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bg.set_corner_radius_all(3)
	_fill = StyleBoxFlat.new()
	_fill.set_corner_radius_all(3)
	_bar.add_theme_stylebox_override(&"background", bg)
	_bar.add_theme_stylebox_override(&"fill", _fill)
	add_child(_bar)
	_detail = _make_label(13)
	_detail.modulate = Color(1, 1, 1, 0.8)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART # stay inside the panel
	_detail.custom_minimum_size.x = BAR_WIDTH
	visible = hud_tuning.show_stealth_meter
	hud_tuning.changed.connect(func() -> void: visible = _hud_tuning.show_stealth_meter)


## Updates the bar and texts from the player's current state.
func refresh() -> void:
	if not visible or _player == null:
		return
	var light := _player.get_light_level()
	var hidden := _player.is_hidden()
	var distance := _player.get_blend_color_distance()
	var close_factor := close_color_factor(_chroma_tuning.detection_time, _chroma_tuning.close_detection_time)
	var v := compute_visibility(light, _guard_tuning.light_exponent, _guard_tuning.dark_threshold,
		distance, _chroma_tuning.close_max_distance, close_factor, hidden)
	_bar.value = maxf(v, 0.02) # keep a sliver visible at 0
	var tier := tier_of(v, _hud_tuning.visibility_low, _hud_tuning.visibility_medium)
	_title.text = "Visibility: %s" % tier
	var color := Color(0.35, 0.9, 0.55).lerp(Color(1.0, 0.85, 0.3), clampf(v * 2.0, 0.0, 1.0))
	if v > 0.5:
		color = Color(1.0, 0.85, 0.3).lerp(Color(1.0, 0.3, 0.25), (v - 0.5) * 2.0)
	_fill.bg_color = color
	_title.modulate = color.lightened(0.25)
	_detail.text = "Light %s  ·  Color: %s" % [
		"dark" if light <= _guard_tuning.dark_threshold else "%d%%" % roundi(light * 100.0),
		_color_text(distance, hidden)]


## Pure visibility rule, unit-testable. [param color_distance] = -1 when not blended.
static func compute_visibility(light: float, light_exponent: float, dark_threshold: float,
		color_distance: int, close_max_distance: int, close_factor: float, hidden: bool) -> float:
	if hidden or light <= dark_threshold:
		return 0.0
	var light_factor := pow(clampf(light, 0.0, 1.0), light_exponent)
	var color_factor := 1.0
	if color_distance == 0:
		color_factor = 0.0
	elif color_distance > 0 and color_distance <= close_max_distance:
		color_factor = close_factor
	return clampf(light_factor * color_factor, 0.0, 1.0)


## Close-color factor: how much slower the Chroma Guard is on a close color (X ÷ close time).
static func close_color_factor(detection_time: float, close_detection_time: float) -> float:
	if close_detection_time <= 0.0:
		return 1.0
	return clampf(detection_time / close_detection_time, 0.0, 1.0)


## "HIDDEN", "LOW", "MEDIUM" or "HIGH" for a visibility value.
static func tier_of(visibility: float, low: float, medium: float) -> String:
	if visibility <= 0.0:
		return "HIDDEN"
	if visibility < low:
		return "LOW"
	if visibility < medium:
		return "MEDIUM"
	return "HIGH"


func _color_text(distance: int, hidden: bool) -> String:
	if _player.is_in_hiding():
		return "inside a %s" % _player.hiding_spot.get_kind_name()
	if _player.is_blended_in_bush():
		match distance:
			0:
				return "bush, perfect match, hidden from all"
			1:
				return "bush, close: hidden from guards, Chroma Guard slowed"
			_:
				return "bush, wrong color, you stick out"
	if hidden:
		return "in shadow"
	if distance == 0:
		return "perfect match, fools the Chroma Guard"
	if distance > 0 and distance <= _chroma_tuning.close_max_distance:
		return "close, slows the Chroma Guard"
	if distance > 0:
		return "wrong color"
	return "not blended"


func _make_label(font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.8))
	add_child(label)
	return label

class_name CameraSettingsMenu
extends CanvasLayer
## In-game camera options: zoom, X/Y/Z angles, lock to character or anchor.
##
## Toggle with the [code]toggle_camera_menu[/code] action (Esc). Opening pauses
## the game; the [CameraRig] keeps running so changes preview live. Options are
## saved when the menu closes. Call [method setup] once with the rig.

signal opened
signal closed

const PANEL_WIDTH := 380.0

var is_open: bool = false

var _rig: CameraRig
var _sliders: Dictionary[String, HSlider] = {}
var _value_labels: Dictionary[String, Label] = {}
var _lock_option: OptionButton
var _anchor_option: OptionButton
var _hint: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_camera_menu"):
		toggle()
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed(&"ui_cancel") and not event is InputEventKey:
		close() # joypad B
		get_viewport().set_input_as_handled()


## Updates the hint line for keyboard or joypad prompts.
func set_input_mode(joypad: bool) -> void:
	if _hint != null:
		_hint.text = "Right stick: zoom  ·  B: close" if joypad else "Wheel: zoom   C: lock toggle   V: next anchor"


## Binds the menu to [param rig] and builds the controls.
func setup(rig: CameraRig) -> void:
	_rig = rig
	_build_ui()
	_rig.settings_changed.connect(_sync_from_settings)
	_sync_from_settings(_rig.settings)


## Shows the menu and pauses gameplay.
func open() -> void:
	is_open = true
	visible = true
	get_tree().paused = true
	_sliders["zoom"].grab_focus()
	opened.emit()


## Hides the menu, resumes gameplay and saves the options.
func close() -> void:
	is_open = false
	visible = false
	get_tree().paused = false
	_rig.save_user_settings()
	closed.emit()


func toggle() -> void:
	if is_open:
		close()
	else:
		open()


func _build_ui() -> void:
	# Shared theme and placement: side menus open top-left, like the Tuning menu.
	var panel := PanelContainer.new()
	panel.theme = UiTheme.get_theme()
	panel.offset_left = UiTheme.MENU_MARGIN
	panel.offset_right = UiTheme.MENU_MARGIN + PANEL_WIDTH
	panel.offset_top = UiTheme.MENU_MARGIN
	add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 10)
	panel.add_child(box)

	var title := Label.new()
	title.text = "Camera Settings"
	title.add_theme_font_size_override(&"font_size", 22)
	box.add_child(title)

	var s := _rig.settings
	_add_slider(box, "zoom", "Zoom (distance)", s.zoom_min, s.zoom_max, 0.5, " m")
	_add_slider(box, "angle_x", "X angle (pitch)", -CameraSettings.PITCH_LIMIT, CameraSettings.PITCH_LIMIT, 0.5, "°")
	_add_slider(box, "angle_y", "Y angle (yaw)", -180.0, 180.0, 0.5, "°")
	_add_slider(box, "angle_z", "Z angle (roll)", -180.0, 180.0, 0.5, "°")

	box.add_child(HSeparator.new())
	box.add_child(_make_label("Lock camera to"))
	_lock_option = OptionButton.new()
	_lock_option.add_item("Character", CameraSettings.LockMode.CHARACTER)
	_lock_option.add_item("Anchor", CameraSettings.LockMode.ANCHOR)
	_lock_option.set_item_disabled(1, _rig.anchors.is_empty())
	_lock_option.item_selected.connect(_on_lock_selected)
	box.add_child(_lock_option)

	box.add_child(_make_label("Anchor"))
	_anchor_option = OptionButton.new()
	for anchor_name: String in _rig.get_anchor_names():
		_anchor_option.add_item(anchor_name)
	_anchor_option.item_selected.connect(_on_anchor_selected)
	box.add_child(_anchor_option)

	box.add_child(HSeparator.new())
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override(&"separation", 8)
	var reset := Button.new()
	reset.text = "Reset to defaults"
	reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset.pressed.connect(_rig.reset_to_defaults)
	buttons.add_child(reset)
	var close_button := Button.new()
	close_button.text = "Close (Esc)"
	close_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_button.pressed.connect(close)
	buttons.add_child(close_button)
	box.add_child(buttons)

	var hint := _make_label("Wheel: zoom   C: lock toggle   V: next anchor")
	hint.modulate = UiTheme.TEXT_DIM
	box.add_child(hint)
	_hint = hint


func _add_slider(parent: Control, key: String, caption: String,
		min_value: float, max_value: float, step: float, suffix: String) -> void:
	var row := HBoxContainer.new()
	var name_label := _make_label(caption)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var value_label := _make_label("")
	value_label.set_meta(&"suffix", suffix)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.custom_minimum_size.x = 70.0
	row.add_child(value_label)
	parent.add_child(row)

	var slider := HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.value_changed.connect(_on_slider_changed.bind(key))
	parent.add_child(slider)
	_sliders[key] = slider
	_value_labels[key] = value_label


func _make_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	return label


func _on_slider_changed(value: float, key: String) -> void:
	_rig.settings.set(key, value)
	_rig.notify_settings_changed()


func _on_lock_selected(index: int) -> void:
	_rig.set_lock_mode(_lock_option.get_item_id(index) as CameraSettings.LockMode)


func _on_anchor_selected(index: int) -> void:
	_rig.settings.anchor_index = index
	_rig.set_lock_mode(CameraSettings.LockMode.ANCHOR)


func _sync_from_settings(s: CameraSettings) -> void:
	for key: String in _sliders:
		var v: float = s.get(key)
		_sliders[key].set_value_no_signal(v)
		var label := _value_labels[key]
		label.text = "%.1f%s" % [v, label.get_meta(&"suffix")]
	_lock_option.select(_lock_option.get_item_index(s.lock_mode))
	var has_anchors := _anchor_option.item_count > 0
	if has_anchors:
		_anchor_option.select(clampi(s.anchor_index, 0, _anchor_option.item_count - 1))
	_anchor_option.disabled = not has_anchors or s.lock_mode != CameraSettings.LockMode.ANCHOR

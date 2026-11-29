class_name TuningMenu
extends CanvasLayer
## In-game tweaking menu: one tab per [TuningCategory] (Detection, Lighting…).
##
## Toggle with [code]toggle_tuning_menu[/code] (F2); Esc also closes it.
## Opening pauses the game. Sliders edit the live values through
## [TuningStore]; list parameters (dim steps) get add/remove buttons.
## Buttons: Save (user://), Export CSV…, Import CSV…, Reset tab.

signal opened
signal closed

const PANEL_WIDTH := 760.0
const CSV_DEFAULT_NAME := "chroma_chameleon_tuning.csv"
const ICON_SIZE := 18
const ICON_SAVE := preload("res://assets/icons/ui/save.svg")
const ICON_EXPORT := preload("res://assets/icons/ui/export.svg")
const ICON_IMPORT := preload("res://assets/icons/ui/import.svg")
const ICON_RESET := preload("res://assets/icons/ui/reset.svg")
const ICON_CLOSE := preload("res://assets/icons/ui/close.svg")

var is_open: bool = false

var _store: TuningStore
var _hint: Label
var _tabs: TabContainer
var _status: Label
var _export_dialog: FileDialog
var _import_dialog: FileDialog


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 11
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_tuning_menu"):
		toggle()
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed(&"toggle_camera_menu"):
		close() # Esc closes this menu instead of opening the camera one
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed(&"ui_cancel") and not event is InputEventKey:
		close() # joypad B
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed(&"ui_prev_tab"):
		show_tab(_tabs.current_tab - 1)
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed(&"ui_next_tab"):
		show_tab(_tabs.current_tab + 1)
		get_viewport().set_input_as_handled()


## Updates the close hint for keyboard or joypad prompts.
func set_input_mode(joypad: bool) -> void:
	if _hint != null:
		_hint.text = "B: close  ·  LB / RB: tabs" if joypad else "F2 / Esc to close"


## Binds the menu to [param store] and builds one tab per category.
func setup(store: TuningStore) -> void:
	_store = store
	_build_ui()
	refresh()


## Opens the menu and pauses the game (ignored while another menu has paused it).
func open() -> void:
	if is_open or get_tree().paused:
		return
	is_open = true
	visible = true
	get_tree().paused = true
	_focus_first_control.call_deferred()
	opened.emit()


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	get_tree().paused = false
	closed.emit()


func toggle() -> void:
	if is_open:
		close()
	else:
		open()


## Selects tab [param index] (wraps around, so LB / RB cycle).
func show_tab(index: int) -> void:
	_tabs.current_tab = wrapi(index, 0, _tabs.get_tab_count())
	if is_open:
		_focus_first_control.call_deferred()


# Gives keyboard/joypad focus to the first slider or switch of the open tab.
func _focus_first_control() -> void:
	for node: Node in _tab_content(_tabs.current_tab).get_children():
		if node is Control and (node as Control).focus_mode != Control.FOCUS_NONE:
			(node as Control).grab_focus()
			return


## Rebuilds every tab from the store's current values.
func refresh() -> void:
	for i: int in _store.categories.size():
		_populate(_store.categories[i], _tab_content(i))


func _build_ui() -> void:
	var panel := PanelContainer.new()
	panel.anchor_top = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = UiTheme.MENU_MARGIN
	panel.offset_right = UiTheme.MENU_MARGIN + PANEL_WIDTH
	panel.offset_top = UiTheme.MENU_MARGIN
	panel.offset_bottom = -UiTheme.MENU_MARGIN
	panel.theme = UiTheme.get_theme()
	add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 8)
	panel.add_child(box)

	var title_row := HBoxContainer.new()
	var title := Label.new()
	title.text = "Tuning"
	title.add_theme_font_size_override(&"font_size", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	var hint := Label.new()
	hint.text = "F2 / Esc to close"
	hint.modulate = UiTheme.TEXT_DIM
	title_row.add_child(hint)
	_hint = hint
	box.add_child(title_row)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_theme_constant_override(&"icon_max_width", ICON_SIZE)
	_tabs.add_theme_font_size_override(&"font_size", 14) # all 7 tabs fit without scrolling
	box.add_child(_tabs)
	for category: TuningCategory in _store.categories:
		var scroll := ScrollContainer.new()
		scroll.name = category.title
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var content := VBoxContainer.new()
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.add_theme_constant_override(&"separation", 4)
		scroll.add_child(content)
		_tabs.add_child(scroll)
		if category.icon != null:
			_tabs.set_tab_icon(_tabs.get_tab_count() - 1, category.icon)

	var file_row := HBoxContainer.new()
	file_row.add_theme_constant_override(&"separation", 6)
	_add_button(file_row, "Save", _on_save, ICON_SAVE)
	_add_button(file_row, "Export CSV…", func() -> void: _export_dialog.popup_centered(Vector2i(820, 520)), ICON_EXPORT)
	_add_button(file_row, "Import CSV…", func() -> void: _import_dialog.popup_centered(Vector2i(820, 520)), ICON_IMPORT)
	box.add_child(file_row)
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override(&"separation", 6)
	_add_button(action_row, "Reset tab to defaults", _on_reset_tab, ICON_RESET)
	_add_button(action_row, "Close", close, ICON_CLOSE)
	box.add_child(action_row)

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.modulate = Color(0.7, 1.0, 0.8)
	box.add_child(_status)

	_export_dialog = _make_file_dialog(FileDialog.FILE_MODE_SAVE_FILE, "Export tuning CSV")
	_export_dialog.file_selected.connect(_on_export_path)
	_import_dialog = _make_file_dialog(FileDialog.FILE_MODE_OPEN_FILE, "Import tuning CSV")
	_import_dialog.file_selected.connect(_on_import_path)


func _populate(category: TuningCategory, content: VBoxContainer) -> void:
	for child: Node in content.get_children():
		child.queue_free()
	var group := ""
	for p: TuningParam in category.params:
		if p.group != group:
			group = p.group
			content.add_child(UiTheme.header(group))
		if p.is_list:
			_add_list_editor(content, p)
		elif p.is_toggle:
			_add_toggle_row(content, p)
		else:
			_add_slider_row(content, p.label, p, _store.get_value(p),
				func(v: float) -> void: _store.set_value(p, v), Callable())


func _add_list_editor(content: VBoxContainer, p: TuningParam) -> void:
	var list := _store.get_list(p)
	for i: int in list.size():
		var remove := Callable()
		if list.size() > p.min_items:
			remove = func() -> void:
				_store.remove_list_item(p, i)
				_populate_current_later()
		_add_slider_row(content, "%s %d" % [p.label, i + 1], p, list[i],
			func(v: float) -> void: _store.set_list_item(p, i, v), remove)
	var add := Button.new()
	add.text = "+ Add %s" % p.label.to_lower()
	add.pressed.connect(func() -> void:
		_store.add_list_item(p, p.new_item_value)
		_populate_current_later()
		_set_status("Added a new %s (sorted from brightest to dimmest)." % p.label.to_lower()))
	content.add_child(add)


func _add_slider_row(content: VBoxContainer, caption: String, p: TuningParam,
		value: float, on_change: Callable, on_remove: Callable) -> void:
	var row := HBoxContainer.new()
	var name_label := Label.new()
	name_label.text = caption
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var value_label := Label.new()
	value_label.custom_minimum_size.x = 86.0
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.text = _format(p, value)
	row.add_child(value_label)
	if on_remove.is_valid():
		var remove := Button.new()
		remove.text = "✕"
		remove.tooltip_text = "Remove this step"
		remove.pressed.connect(on_remove)
		row.add_child(remove)
	content.add_child(row)

	var slider := HSlider.new()
	slider.min_value = p.min_value
	slider.max_value = p.max_value
	slider.step = p.step
	slider.value = value
	slider.value_changed.connect(func(v: float) -> void:
		on_change.call(v)
		value_label.text = _format(p, v))
	content.add_child(slider)


func _add_toggle_row(content: VBoxContainer, p: TuningParam) -> void:
	var toggle := CheckButton.new()
	toggle.text = p.label
	toggle.button_pressed = _store.get_value(p) >= 0.5
	toggle.toggled.connect(func(on: bool) -> void: _store.set_value(p, 1.0 if on else 0.0))
	content.add_child(toggle)


func _populate_current_later() -> void:
	# Rebuild after the pressed() callback returns, so the button isn't freed mid-signal.
	(func() -> void: _populate(_store.categories[_tabs.current_tab], _tab_content(_tabs.current_tab))).call_deferred()


func _tab_content(index: int) -> VBoxContainer:
	return _tabs.get_child(index).get_child(0) as VBoxContainer


func _format(p: TuningParam, value: float) -> String:
	var shown := value * p.display_scale
	var decimals := 0 if p.step * p.display_scale >= 1.0 else 2
	return ("%." + str(decimals) + "f%s") % [shown, p.suffix]


func _add_button(row: HBoxContainer, text: String, on_pressed: Callable, icon: Texture2D = null) -> void:
	var button := Button.new()
	button.text = text
	if icon != null:
		button.icon = icon
		button.add_theme_constant_override(&"icon_max_width", ICON_SIZE)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(on_pressed)
	row.add_child(button)


func _make_file_dialog(mode: FileDialog.FileMode, title: String) -> FileDialog:
	var dialog := FileDialog.new()
	dialog.title = title
	dialog.file_mode = mode
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = true
	dialog.filters = PackedStringArray(["*.csv ; CSV files"])
	dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	dialog.current_file = CSV_DEFAULT_NAME
	add_child(dialog)
	return dialog


func _on_save() -> void:
	var err := _store.save()
	_set_status("Saved. Loaded automatically next launch." if err == OK
		else "Save failed: %s" % error_string(err), err != OK)


func _on_reset_tab() -> void:
	var category := _store.categories[_tabs.current_tab]
	_store.reset_to_defaults(category)
	_populate(category, _tab_content(_tabs.current_tab))
	_set_status("%s reset to defaults (press Save to keep)." % category.title)


func _on_export_path(path: String) -> void:
	var err := _store.export_csv(path)
	_set_status("Exported to %s" % path if err == OK
		else "Export failed: %s" % error_string(err), err != OK)


func _on_import_path(path: String) -> void:
	var result := _store.import_csv(path)
	if result["error"] != OK:
		_set_status("Import failed: %s" % error_string(result["error"]), true)
		return
	refresh()
	_set_status("Imported %d values, %d skipped (press Save to keep)." % [result["applied"], result["skipped"]],
		result["applied"] == 0)


func _set_status(text: String, is_error: bool = false) -> void:
	_status.text = text
	_status.modulate = Color(1.0, 0.55, 0.5) if is_error else Color(0.7, 1.0, 0.8)

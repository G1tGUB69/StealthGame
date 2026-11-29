class_name StartMenu
extends CanvasLayer
## Launch screen: "Choose your controls" — Keyboard & mouse, Joypad or
## Auto-detect. The game is paused until a choice is made; the choice is saved
## by [InputGlyphs] and can be changed later from the pause screen.
## Works with mouse, keyboard (arrows + Enter) and joypad (D-pad / stick + A).

signal chosen(preference: InputGlyphs.Preference)

var is_open: bool = false

var _glyphs: InputGlyphs
var _buttons: Array[Button] = []
var _hint: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 13
	visible = false


## Binds the menu to [param glyphs] and builds it.
func setup(glyphs: InputGlyphs) -> void:
	_glyphs = glyphs
	_build()
	glyphs.mode_changed.connect(func(_m: InputGlyphs.Mode) -> void: _refresh_hint())


## Shows the menu and pauses the game. Focus starts on the saved choice.
func open() -> void:
	is_open = true
	visible = true
	get_tree().paused = true
	_buttons[_order_index(_glyphs.preference)].grab_focus()
	_refresh_hint()


func _choose(value: InputGlyphs.Preference) -> void:
	_glyphs.set_preference(value)
	is_open = false
	visible = false
	get_tree().paused = false
	chosen.emit(value)


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.get_theme()
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.85)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 420.0
	box.add_theme_constant_override(&"separation", 12)
	panel.add_child(box)

	var title := Label.new()
	title.text = "Chroma Chameleon"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 40)
	title.add_theme_color_override(&"font_color", UiTheme.ACCENT)
	box.add_child(title)
	var subtitle := UiTheme.header("Choose your controls", 20)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)

	# Order on screen: Keyboard & mouse, Joypad, Auto-detect.
	for value: InputGlyphs.Preference in [InputGlyphs.Preference.KEYBOARD,
			InputGlyphs.Preference.JOYPAD, InputGlyphs.Preference.AUTO]:
		var button := Button.new()
		button.text = InputGlyphs.preference_label(value)
		button.custom_minimum_size.y = 48.0
		button.add_theme_font_size_override(&"font_size", 20)
		button.pressed.connect(_choose.bind(value))
		box.add_child(button)
		_buttons.append(button)
	var note := Label.new()
	note.text = "Auto-detect switches the on-screen prompts to whatever you last touched.\nYou can change this later from the pause screen."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.modulate = UiTheme.TEXT_DIM
	note.add_theme_font_size_override(&"font_size", 14)
	box.add_child(note)
	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_color_override(&"font_color", UiTheme.ACCENT)
	box.add_child(_hint)


func _refresh_hint() -> void:
	if _hint != null:
		_hint.text = "D-pad / stick to move  ·  A to choose" if _glyphs.is_joypad() \
			else "Click, or arrows + Enter"


static func _order_index(value: InputGlyphs.Preference) -> int:
	match value:
		InputGlyphs.Preference.KEYBOARD:
			return 0
		InputGlyphs.Preference.JOYPAD:
			return 1
		_:
			return 2

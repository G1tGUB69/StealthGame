class_name PauseMenu
extends CanvasLayer
## Pause screen (P): Resume, Restart level, Camera settings, Tuning, Quit,
## plus the full controls list (moved here from the HUD, see docs/ux-review.md).
## Pauses the game (and the level timer) while open. Emits a signal per
## button; the level decides what each one does, so this UI owns no game state.

signal resume_requested
signal restart_requested
signal camera_requested
signal tuning_requested
signal quit_requested

## Key → action pairs shown on the pause screen.
const CONTROLS := [
	["A / D", "Move"],
	["Space", "Jump (hold for higher)"],
	["S", "Crouch"],
	["Hold X", "Crawl (tiny noise, fits under vents)"],
	["Hold W", "Grab a climb wall · W/S climb"],
	["R / right click", "Tongue (W aim up · S aim ahead)"],
	["Hold Q / 1–7", "Color wheel / pick a color"],
	["B", "Blend into a colored wall"],
	["E", "Hide in a prop · light switch on/off"],
	["F", "Dim the lights"],
	["H", "Show guards' hearing zones"],
	["Esc", "Camera settings"],
	["F2", "Tuning menu"],
	["Wheel · C · V", "Zoom · camera lock · next anchor"],
	["P", "Pause"],
]

var is_open: bool = false

var _first_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 12
	visible = false
	_build()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		if is_open:
			close()
		elif not get_tree().paused: # another menu already has the game paused
			open()
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed(&"toggle_camera_menu"):
		close() # Esc also resumes
		get_viewport().set_input_as_handled()


## Shows the pause screen and pauses the game.
func open() -> void:
	is_open = true
	visible = true
	get_tree().paused = true
	_first_button.grab_focus()


## Hides the pause screen and resumes.
func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	get_tree().paused = false


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.get_theme()
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.03, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override(&"separation", 28)
	panel.add_child(columns)

	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 260.0
	left.add_theme_constant_override(&"separation", 10)
	columns.add_child(left)
	var title := Label.new()
	title.text = "PAUSED"
	title.add_theme_font_size_override(&"font_size", 36)
	left.add_child(title)
	var hint := Label.new()
	hint.text = "P or Esc to resume"
	hint.modulate = UiTheme.TEXT_DIM
	left.add_child(hint)
	_first_button = _add_button(left, "Resume", func() -> void:
		close()
		resume_requested.emit())
	_add_button(left, "Restart level", func() -> void: restart_requested.emit())
	_add_button(left, "Camera settings", func() -> void:
		close()
		camera_requested.emit())
	_add_button(left, "Tuning", func() -> void:
		close()
		tuning_requested.emit())
	_add_button(left, "Quit game", func() -> void: quit_requested.emit())

	columns.add_child(VSeparator.new())

	var right := VBoxContainer.new()
	right.add_theme_constant_override(&"separation", 8)
	columns.add_child(right)
	right.add_child(UiTheme.header("Controls", 20))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 18)
	grid.add_theme_constant_override(&"v_separation", 5)
	right.add_child(grid)
	for pair: Array in CONTROLS:
		var key := Label.new()
		key.text = pair[0]
		key.add_theme_color_override(&"font_color", UiTheme.ACCENT)
		key.add_theme_font_size_override(&"font_size", 15)
		grid.add_child(key)
		var action := Label.new()
		action.text = pair[1]
		action.add_theme_font_size_override(&"font_size", 15)
		grid.add_child(action)


func _add_button(box: VBoxContainer, text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 40.0
	button.pressed.connect(on_pressed)
	box.add_child(button)
	return button

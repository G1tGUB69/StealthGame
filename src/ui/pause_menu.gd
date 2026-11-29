class_name PauseMenu
extends CanvasLayer
## Pause screen (P): Resume, Restart level, Camera settings, Tuning, Quit.
## Pauses the game (and the level timer) while open. Emits a signal per
## button; the level decides what each one does, so this UI owns no game state.

signal resume_requested
signal restart_requested
signal camera_requested
signal tuning_requested
signal quit_requested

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
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.03, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.08, 0.12, 1.0)
	style.border_color = Color(0.55, 1.0, 0.6, 0.6)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override(&"panel", style)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 300.0
	box.add_theme_constant_override(&"separation", 10)
	panel.add_child(box)
	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 36)
	box.add_child(title)
	var hint := Label.new()
	hint.text = "P or Esc to resume"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = Color(1, 1, 1, 0.55)
	box.add_child(hint)

	_first_button = _add_button(box, "Resume", func() -> void:
		close()
		resume_requested.emit())
	_add_button(box, "Restart level", func() -> void: restart_requested.emit())
	_add_button(box, "Camera settings", func() -> void:
		close()
		camera_requested.emit())
	_add_button(box, "Tuning", func() -> void:
		close()
		tuning_requested.emit())
	_add_button(box, "Quit game", func() -> void: quit_requested.emit())


func _add_button(box: VBoxContainer, text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 40.0
	button.pressed.connect(on_pressed)
	box.add_child(button)
	return button

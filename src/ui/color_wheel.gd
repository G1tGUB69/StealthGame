class_name ColorWheel
extends CanvasLayer
## Radial color picker for the player's camouflage.
##
## Hold [code]color_wheel[/code] (Q): the wheel appears and time slows down.
## Point the mouse at a segment and release Q (or click) to pick it.
## [code]select_color_1[/code]..[code]select_color_7[/code] (keys 1-7) pick
## directly without opening the wheel. Emits [signal color_chosen]; the level
## forwards it to the player, so this UI never touches gameplay state.

signal color_chosen(index: int)

@export var outer_radius: float = 170.0
@export var inner_radius: float = 70.0
## Engine.time_scale while the wheel is open.
@export var slow_motion_scale: float = 0.25

var palette: ChromaPalette
## Color currently worn by the player.
var current_index: int = 0
## Segment under the mouse, -1 when in the centre dead zone.
var hovered_index: int = -1
var is_open: bool = false

var _canvas: Control
var _saved_time_scale: float = 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_wheel)
	add_child(_canvas)
	visible = false


## Right-stick tilt (0..1) needed to pick a segment on a joypad.
const STICK_PICK_THRESHOLD := 0.5


func _process(_delta: float) -> void:
	if is_open and get_tree().paused:
		close() # another menu paused the game
	elif is_open:
		_update_hover_from_stick()


func _update_hover_from_stick() -> void:
	for device: int in Input.get_connected_joypads():
		var stick := Vector2(Input.get_joy_axis(device, JOY_AXIS_RIGHT_X), Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y))
		if stick.length() >= STICK_PICK_THRESHOLD:
			var idx := index_for_offset(stick * 100.0, palette.count(), 30.0)
			if idx != hovered_index:
				hovered_index = idx
				_canvas.queue_redraw()
			return


func _exit_tree() -> void:
	if is_open:
		Engine.time_scale = _saved_time_scale


func _unhandled_input(event: InputEvent) -> void:
	if palette == null or get_tree().paused:
		return
	for i: int in palette.count():
		var action := StringName("select_color_%d" % (i + 1))
		if InputMap.has_action(action) and event.is_action_pressed(action):
			choose(i)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed(&"color_wheel") and not event.is_echo():
		open()
	elif event.is_action_released(&"color_wheel") and is_open:
		if hovered_index >= 0:
			choose(hovered_index)
		close()
	elif is_open and event is InputEventJoypadMotion:
		pass # the right stick picks a segment (see _process); don't let it zoom the camera
	elif is_open and event is InputEventMouseMotion:
		_update_hover((event as InputEventMouseMotion).position)
	elif is_open and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_update_hover(mb.position)
			if hovered_index >= 0:
				choose(hovered_index)
			close()
	else:
		return
	get_viewport().set_input_as_handled()


## Binds the wheel to [param p] and marks [param start_index] as worn.
func setup(p: ChromaPalette, start_index: int) -> void:
	palette = p
	current_index = start_index


## Shows the wheel and slows time.
func open() -> void:
	if is_open:
		return
	is_open = true
	visible = true
	hovered_index = current_index
	_saved_time_scale = Engine.time_scale
	Engine.time_scale = slow_motion_scale
	_canvas.queue_redraw()


## Hides the wheel and restores time.
func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	Engine.time_scale = _saved_time_scale


## Selects [param index] and emits [signal color_chosen].
func choose(index: int) -> void:
	current_index = wrapi(index, 0, palette.count())
	color_chosen.emit(current_index)
	_canvas.queue_redraw()


## Segment index for a point [param offset] from the wheel centre (screen
## space, y down). Index 0 is at the top, increasing clockwise. Returns -1
## inside [param dead_radius]. Static so it can be unit-tested.
static func index_for_offset(offset: Vector2, count: int, dead_radius: float) -> int:
	if count <= 0 or offset.length() < dead_radius:
		return -1
	var angle := atan2(offset.y, offset.x) + PI * 0.5
	return wrapi(roundi(angle / (TAU / count)), 0, count)


func _update_hover(mouse_pos: Vector2) -> void:
	var idx := index_for_offset(mouse_pos - _canvas.size * 0.5, palette.count(), inner_radius * 0.5)
	if idx != hovered_index:
		hovered_index = idx
		_canvas.queue_redraw()


func _draw_wheel() -> void:
	if palette == null:
		return
	var center := _canvas.size * 0.5
	var n := palette.count()
	var step := TAU / n
	_canvas.draw_circle(center, outer_radius + 16.0, Color(0.0, 0.0, 0.0, 0.45))
	for i: int in n:
		var mid := -PI * 0.5 + i * step
		var outer := outer_radius + (14.0 if i == hovered_index else 0.0)
		var points := PackedVector2Array()
		var arc_steps := 10
		for k: int in arc_steps + 1:
			var a := mid - step * 0.5 + step * k / arc_steps
			points.append(center + Vector2(cos(a), sin(a)) * outer)
		for k: int in range(arc_steps, -1, -1):
			var a := mid - step * 0.5 + step * k / arc_steps
			points.append(center + Vector2(cos(a), sin(a)) * inner_radius)
		_canvas.draw_colored_polygon(points, palette.get_color(i))
		if i == hovered_index:
			var outline := points.duplicate()
			outline.append(points[0])
			_canvas.draw_polyline(outline, Color.WHITE, 3.0, true)
		if i == current_index:
			var dot := center + Vector2(cos(mid), sin(mid)) * (inner_radius + 14.0)
			_canvas.draw_circle(dot, 6.0, Color.WHITE)
		var num_pos := center + Vector2(cos(mid), sin(mid)) * (outer - 22.0)
		_draw_centered_text(str(i + 1), num_pos, 16, Color(0, 0, 0, 0.75))
	_canvas.draw_circle(center, inner_radius - 6.0, Color(0.06, 0.07, 0.1, 0.95))
	var shown := hovered_index if hovered_index >= 0 else current_index
	_draw_centered_text(palette.get_color_name(shown), center, 22, palette.get_color(shown).lightened(0.3))


func _draw_centered_text(text: String, pos: Vector2, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	_canvas.draw_string(font, pos + Vector2(-size.x * 0.5, size.y * 0.3), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

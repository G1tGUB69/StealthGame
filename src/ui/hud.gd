class_name Hud
extends CanvasLayer
## Minimal HUD: stealth status, camera mode, controls and transient messages.
## Listens to signals only; owns no gameplay state.

@export var message_duration: float = 2.0

var _status_label: Label
var _camera_label: Label
var _message_label: Label
var _message_timer: float = 0.0
var _player: Player
var _rig: CameraRig


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_status_label = _add_label(Vector2(16, 12), 20)
	_camera_label = _add_label(Vector2(16, 40), 16)
	var controls := _add_label(Vector2(16, 0), 14)
	controls.anchor_top = 1.0
	controls.anchor_bottom = 1.0
	controls.offset_top = -34.0
	controls.text = "A/D move   Space jump   S crouch (crouch in shadow to hide)   Esc camera settings"
	controls.modulate = Color(1, 1, 1, 0.7)
	_message_label = _add_label(Vector2.ZERO, 40)
	_message_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_message_label.offset_top = 90.0
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.grow_horizontal = Control.GROW_DIRECTION_BOTH


func _process(delta: float) -> void:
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
	rig.settings_changed.connect(func(_s: CameraSettings) -> void: _refresh_camera())
	_refresh_status()
	_refresh_camera()


## Shows [param text] in the centre for [member message_duration] seconds (0 = until replaced).
func show_message(text: String, color: Color = Color.WHITE, duration: float = -1.0) -> void:
	_message_label.text = text
	_message_label.modulate = color
	_message_timer = message_duration if duration < 0.0 else duration


func _refresh_status() -> void:
	if _player.is_hidden():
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


func _add_label(pos: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.position = pos
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.8))
	add_child(label)
	return label

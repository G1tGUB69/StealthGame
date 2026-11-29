class_name InputGlyphs
extends Node
## Which controls the player uses (keyboard & mouse or joypad) and the
## on-screen name of each action for that mode. Every prompt asks this node
## for its text and listens to [signal mode_changed], so the whole GUI flips
## between "E" and "X", "P Pause" and "Start Pause", etc.
##
## [member preference] (chosen in the start / pause menu, saved to user://):
## - AUTO: follow the last device used;
## - KEYBOARD or JOYPAD: always show that one.

signal mode_changed(mode: Mode)

enum Mode { KEYBOARD, JOYPAD }
enum Preference { AUTO, KEYBOARD, JOYPAD }

const SAVE_PATH := "user://input.cfg"
## Stick/trigger travel that counts as "the player is using the pad".
const AXIS_THRESHOLD := 0.4

## Action → [keyboard name, joypad name] (Xbox-style pad names).
const NAMES := {
	"move": ["A / D", "Left stick"],
	"jump": ["Space", "A"],
	"crouch": ["S", "B"],
	"crawl": ["X", "LT"],
	"climb": ["W", "Stick up"],
	"tongue": ["R", "RT"],
	"blend": ["B", "RB"],
	"color_wheel": ["Q", "LB"],
	"color_pick": ["mouse", "right stick"],
	"interact": ["E", "X"],
	"dim_light": ["F", "Y"],
	"pause": ["P", "Start"],
	"camera": ["Esc", "Back"],
	"tuning": ["F2", "R3"],
	"hearing": ["H", "L3"],
	"zoom": ["Wheel", "Right stick"],
	"back": ["Esc", "B"],
	"tabs": ["click", "LB / RB"],
}

## Pause-screen controls list: [action key in NAMES, description].
const CONTROLS := [
	["move", "Move"],
	["jump", "Jump (hold for higher)"],
	["crouch", "Crouch (hold)"],
	["crawl", "Crawl (hold): tiny noise, fits under vents"],
	["climb", "Grab a climb wall · climb"],
	["tongue", "Tongue (aim up / ahead with the stick or W / S)"],
	["color_wheel", "Color wheel (hold, aim, release)"],
	["blend", "Blend into a colored wall or bush"],
	["interact", "Hide in a prop · light switch on/off"],
	["dim_light", "Dim the lights"],
	["hearing", "Show guards' hearing zones"],
	["camera", "Camera settings"],
	["tuning", "Tuning menu"],
	["zoom", "Camera zoom"],
	["pause", "Pause"],
]

var preference: Preference = Preference.AUTO
var mode: Mode = Mode.KEYBOARD


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		preference = clampi(int(cfg.get_value("input", "preference", Preference.AUTO)), 0, 2) as Preference
	_apply_preference()


func _input(event: InputEvent) -> void:
	if preference != Preference.AUTO:
		return
	var detected := mode_for_event(event)
	if detected >= 0 and detected != mode:
		mode = detected as Mode
		mode_changed.emit(mode)


## Chooses AUTO / KEYBOARD / JOYPAD and saves it.
func set_preference(value: Preference) -> void:
	preference = value
	var cfg := ConfigFile.new()
	cfg.set_value("input", "preference", int(value))
	cfg.save(SAVE_PATH)
	_apply_preference()


## True when prompts show joypad names.
func is_joypad() -> bool:
	return mode == Mode.JOYPAD


## On-screen name of [param action] for the current mode.
func name_of(action: String) -> String:
	return name_for(action, mode)


## Pure lookup, unit-testable.
static func name_for(action: String, for_mode: Mode) -> String:
	var pair: Array = NAMES.get(action, [action, action])
	return pair[1] if for_mode == Mode.JOYPAD else pair[0]


## Device a raw event comes from: Mode.KEYBOARD, Mode.JOYPAD, or -1 (ignore:
## tiny stick drift, mouse jitter).
static func mode_for_event(event: InputEvent) -> int:
	if event is InputEventJoypadButton:
		return Mode.JOYPAD
	if event is InputEventJoypadMotion:
		return Mode.JOYPAD if absf((event as InputEventJoypadMotion).axis_value) >= AXIS_THRESHOLD else -1
	if event is InputEventKey or event is InputEventMouseButton:
		return Mode.KEYBOARD
	if event is InputEventMouseMotion:
		return Mode.KEYBOARD if (event as InputEventMouseMotion).relative.length() > 4.0 else -1
	return -1


## Label for a [enum Preference] (menus).
static func preference_label(value: Preference) -> String:
	return ["Auto-detect", "Keyboard & mouse", "Joypad"][value]


func _apply_preference() -> void:
	if preference == Preference.KEYBOARD:
		mode = Mode.KEYBOARD
	elif preference == Preference.JOYPAD:
		mode = Mode.JOYPAD
	# AUTO keeps the current mode until the player touches a device.
	mode_changed.emit(mode)

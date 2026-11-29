class_name UiTheme
extends RefCounted
## One visual style for every menu and HUD panel (UX review item 4).
##
## Menus set [code]theme = UiTheme.get_theme()[/code] on their root Control, so
## panels, buttons, tabs, sliders and option buttons all share it. HUD groups
## use [method hud_panel] for translucent backing panels (UX review item 3).
## Colors are display-only constants, not gameplay values.

## Chameleon green: borders, focus rings, selected tab, slider grabbers.
const ACCENT := Color(0.55, 1.0, 0.6)
const TEXT := Color(0.93, 0.95, 0.98)
const TEXT_DIM := Color(0.93, 0.95, 0.98, 0.6)
## Section headers inside menus.
const HEADER := Color(1.0, 0.85, 0.5)
const MENU_BG := Color(0.07, 0.08, 0.12, 1.0)
const HUD_BG := Color(0.04, 0.05, 0.09, 0.62)
const BUTTON_BG := Color(0.13, 0.15, 0.2)
const BUTTON_HOVER := Color(0.18, 0.21, 0.28)
const RADIUS := 8
## Gap between a menu panel and the screen edge, px.
const MENU_MARGIN := 16.0

static var _theme: Theme


## The shared menu theme (built once).
static func get_theme() -> Theme:
	if _theme == null:
		_theme = _build()
	return _theme


## Opaque menu panel style: dark, accent border, rounded.
static func menu_panel_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = MENU_BG
	s.border_color = Color(ACCENT, 0.55)
	s.set_border_width_all(1)
	s.set_corner_radius_all(RADIUS)
	s.set_content_margin_all(16)
	return s


## A translucent HUD backing panel holding [param content] (keeps text readable
## over bright scenery). Returns the PanelContainer; position it yourself.
static func hud_panel(content: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = HUD_BG
	s.set_corner_radius_all(6)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	panel.add_theme_stylebox_override(&"panel", s)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(content)
	return panel


## A section header label in the theme's header color.
static func header(text: String, font_size: int = 17) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", HEADER)
	return label


static func _build() -> Theme:
	var t := Theme.new()
	t.set_stylebox(&"panel", &"PanelContainer", menu_panel_style())
	t.set_color(&"font_color", &"Label", TEXT)

	var normal := _box(BUTTON_BG)
	var hover := _box(BUTTON_HOVER)
	var pressed := _box(ACCENT.darkened(0.6))
	var disabled := _box(Color(BUTTON_BG, 0.5))
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = ACCENT
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(6)
	for type: StringName in [&"Button", &"OptionButton", &"CheckButton"]:
		t.set_stylebox(&"normal", type, normal)
		t.set_stylebox(&"hover", type, hover)
		t.set_stylebox(&"pressed", type, pressed)
		t.set_stylebox(&"disabled", type, disabled)
		t.set_stylebox(&"focus", type, focus)
		t.set_color(&"font_color", type, TEXT)
		t.set_color(&"font_hover_color", type, Color.WHITE)
		t.set_color(&"font_pressed_color", type, ACCENT.lightened(0.3))
		t.set_color(&"font_focus_color", type, Color.WHITE)
	# CheckButton rows read as plain rows; only the switch itself is the control.
	var flat := StyleBoxEmpty.new()
	t.set_stylebox(&"normal", &"CheckButton", flat)
	t.set_stylebox(&"hover", &"CheckButton", _box(Color(BUTTON_HOVER, 0.5)))
	t.set_stylebox(&"pressed", &"CheckButton", flat)

	var tab_selected := _box(BUTTON_BG)
	tab_selected.border_color = ACCENT
	tab_selected.border_width_bottom = 2
	t.set_stylebox(&"tab_selected", &"TabContainer", tab_selected)
	t.set_stylebox(&"tab_unselected", &"TabContainer", _box(Color(0, 0, 0, 0.25)))
	t.set_stylebox(&"tab_hovered", &"TabContainer", _box(BUTTON_HOVER))
	t.set_stylebox(&"panel", &"TabContainer", StyleBoxEmpty.new())
	t.set_color(&"font_selected_color", &"TabContainer", Color.WHITE)
	t.set_color(&"font_unselected_color", &"TabContainer", TEXT_DIM)
	t.set_color(&"font_hovered_color", &"TabContainer", TEXT)

	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.14)
	track.set_corner_radius_all(3)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	var filled := track.duplicate() as StyleBoxFlat
	filled.bg_color = Color(ACCENT, 0.55)
	t.set_stylebox(&"slider", &"HSlider", track)
	t.set_stylebox(&"grabber_area", &"HSlider", filled)
	t.set_stylebox(&"grabber_area_highlight", &"HSlider", filled)
	return t


static func _box(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(6)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

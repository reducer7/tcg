class_name MenuPanel
extends PanelContainer
## The box of choices shared by the main and pause menus. It holds one screen at
## a time: a heading over some buttons or the settings.

const WIDTH := 460.0
const THEME := preload("res://scenes/holo_desktop_theme.tres")

## Where Escape or Back leads from this screen. Empty on a menu's first screen.
var back := Callable()

var _items := VBoxContainer.new()


func _init() -> void:
	theme = THEME
	theme_type_variation = &"MenuPanel"
	custom_minimum_size.x = WIDTH
	_items.add_theme_constant_override("separation", 12)
	add_child(_items)


## Clears the panel for the next screen.
func show_screen(heading: String, go_back := Callable()) -> void:
	back = go_back
	for old in _items.get_children():
		_items.remove_child(old)
		old.queue_free()
	var label := add_text(heading)
	label.theme_type_variation = &"Heading"
	# Shrinks to fit a screen with less on it.
	reset_size()


func add_text(text: String, style := &"") -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = style
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_items.add_child(label)
	return label


## The first button which can be pressed takes the keyboard's focus.
func add_button(text: String, action: Callable, enabled := true) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = not enabled
	button.pressed.connect(action)
	_items.add_child(button)
	if enabled and not get_viewport().gui_get_focus_owner():
		button.grab_focus()
	return button


func add_field(id: String, placeholder: String) -> LineEdit:
	var field := LineEdit.new()
	field.name = id
	field.placeholder_text = placeholder
	field.max_length = 32
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_items.add_child(field)
	return field


func add_back() -> void:
	add_button("Back", back)


## Changes take effect and are kept straight away.
func show_settings(go_back: Callable) -> void:
	show_screen("Settings", go_back)

	var sensitivity := add_text("")
	var slider := HSlider.new()
	slider.name = "Sensitivity"
	slider.min_value = Settings.MIN_SENSITIVITY
	slider.max_value = Settings.MAX_SENSITIVITY
	slider.step = 0.05
	slider.value = Settings.mouse_sensitivity
	var describe := func(value: float) -> void:
		sensitivity.text = "Mouse sensitivity: %d%%" % roundi(value * 100.0)
	describe.call(slider.value)
	slider.value_changed.connect(func(value: float) -> void:
		Settings.mouse_sensitivity = value
		Settings.save_file()
		describe.call(value))
	_items.add_child(slider)
	slider.grab_focus()

	_add_toggle("InvertX", "Invert mouse X", Settings.invert_x, func(on: bool) -> void:
		Settings.invert_x = on)
	_add_toggle("InvertY", "Invert mouse Y", Settings.invert_y, func(on: bool) -> void:
		Settings.invert_y = on)
	add_back()


func _add_toggle(id: String, text: String, on: bool, apply: Callable) -> void:
	var toggle := CheckButton.new()
	toggle.name = id
	toggle.text = text
	toggle.button_pressed = on
	toggle.toggled.connect(func(pressed: bool) -> void:
		apply.call(pressed)
		Settings.save_file())
	_items.add_child(toggle)

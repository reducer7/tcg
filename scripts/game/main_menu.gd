class_name MainMenu
extends Control
## The title screen: New Game, Load Game, Settings and Quit.

const GAME := "res://scenes/bedroom.tscn"
const FLOAT_SHADER := preload("res://shaders/float_text.gdshader")

var panel := MenuPanel.new()


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.035, 0.016, 0.055)
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(backdrop)

	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 40)
	add_child(column)

	var title := Label.new()
	title.text = "Holo Dread"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.961, 0.902, 0.827))
	title.add_theme_font_size_override("font_size", 72)
	var foil := ShaderMaterial.new()
	foil.shader = FLOAT_SHADER
	foil.set_shader_parameter("yaw_amount", 0.04)
	foil.set_shader_parameter("pitch_amount", 0.08)
	foil.set_shader_parameter("bob", 1.0)
	title.material = foil
	title.resized.connect(func() -> void: foil.set_shader_parameter("center", title.size / 2.0))
	column.add_child(title)

	panel.size_flags_horizontal = SIZE_SHRINK_CENTER
	column.add_child(panel)
	_show_title()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and panel.back.is_valid():
		panel.back.call()
		get_viewport().set_input_as_handled()


func _show_title() -> void:
	panel.show_screen("Main menu")
	panel.add_button("New Game", _show_slots.bind(true))
	panel.add_button("Load Game", _show_slots.bind(false),
			range(1, SaveGame.SLOTS + 1).any(SaveGame.exists))
	panel.add_button("Settings", panel.show_settings.bind(_show_title))
	panel.add_button("Quit", get_tree().quit)


func _show_slots(new_game: bool) -> void:
	panel.show_screen("New Game" if new_game else "Load Game", _show_title)
	for slot in range(1, SaveGame.SLOTS + 1):
		var data := SaveGame.read(slot)
		var text := "Slot %d  ·  Empty" % slot
		if not data.is_empty():
			text = "Slot %d  ·  Day %d  ·  $%d\nSaved %s" % [
					slot, data.day, data.cash, String(data.saved_at).left(16)]
		elif SaveGame.exists(slot):
			text = "Slot %d  ·  Cannot be read" % slot
		if new_game:
			panel.add_button(text, _pick_new.bind(slot))
		else:
			panel.add_button(text, _load.bind(slot), not data.is_empty())
	panel.add_back()


func _pick_new(slot: int) -> void:
	if not SaveGame.exists(slot):
		_show_seed(slot)
		return
	panel.show_screen("Overwrite slot %d?" % slot, _show_slots.bind(true))
	panel.add_text("The game saved there will be lost.")
	panel.add_button("Keep it", panel.back)
	panel.add_button("Overwrite", _show_seed.bind(slot))


func _show_seed(slot: int) -> void:
	panel.show_screen("Card universe", _show_slots.bind(true))
	panel.add_text("Enter a seed, or leave it blank for a random one.", &"Muted")
	var field := panel.add_field("Seed", "Random")
	field.text_submitted.connect(func(_text: String) -> void: _start(slot, field.text))
	panel.add_button("Start", func() -> void: _start(slot, field.text))
	panel.add_back()
	field.grab_focus()


func _start(slot: int, universe_seed: String) -> void:
	SaveGame.start_new(slot, universe_seed.strip_edges())
	LoadingScreen.start(get_tree(), GAME)


func _load(slot: int) -> void:
	if SaveGame.start_saved(slot):
		LoadingScreen.start(get_tree(), GAME)
	else:
		_show_slots(false)

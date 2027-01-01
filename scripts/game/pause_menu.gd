class_name PauseMenu
extends CanvasLayer
## Escape while walking about stops the game and offers Resume, Settings, Quit to
## Menu and Quit Game. Elsewhere Escape backs out of whatever has the player.

const MENU := "res://scenes/main_menu.tscn"

@export var interaction: InteractionManager
@export var game: GameState
@export var hall: HallBounds

var panel := MenuPanel.new()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.01, 0.04, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	center.add_child(panel)
	hide()


# Unhandled, so anything else wanting Escape has had it first.
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if not visible:
		if interaction.state != InteractionManager.State.WALKING:
			return
		open()
	elif panel.back.is_valid():
		panel.back.call()
	else:
		resume()
	get_viewport().set_input_as_handled()


func open() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	_show_pause()


func resume() -> void:
	hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _show_pause() -> void:
	panel.show_screen("Paused")
	panel.add_button("Resume", resume)
	# There is no getting into bed from the hall.
	if not game.game_over and not hall.contains(interaction.player.global_position):
		panel.add_button("Fast sleep", _fast_sleep)
	panel.add_button("Settings", panel.show_settings.bind(_show_pause))
	panel.add_button("Quit to Menu", _confirm.bind("Quit to Menu", _to_menu))
	panel.add_button("Quit Game", _confirm.bind("Quit Game", get_tree().quit))
	panel.add_text("Seed: " + game.universe_seed, &"Muted")


func _fast_sleep() -> void:
	resume()
	game.bed.skip_night()


## Only sleeping saves, so leaving is checked first.
func _confirm(action: String, leave: Callable) -> void:
	panel.show_screen(action + "?", _show_pause)
	panel.add_text("Anything since you last slept will be lost." if SaveGame.slot > 0
			else "This game is not being saved.")
	panel.add_button("Stay", panel.back)
	panel.add_button(action, leave)


func _to_menu() -> void:
	get_tree().paused = false
	SaveGame.slot = 0
	get_tree().change_scene_to_file(MENU)

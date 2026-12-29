class_name InteractionManager
extends Node
## Owns the player's interaction state, and handles E and Escape.

enum State { WALKING, INSPECTING, SEATED, DIALOGUE }

@export var player: CharacterBody3D
@export var detector: InteractionDetector
@export var ui: InteractionUI

var state := State.WALKING


func _physics_process(_delta: float) -> void:
	if state == State.WALKING:
		var target := detector.get_target()
		ui.show_prompt(target.get_interaction_prompt() if target else "")


# _input runs before the player's handler, so Escape can close an interaction
# without also releasing the mouse.
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.physical_keycode == KEY_E:
		if state == State.WALKING:
			var target := detector.get_target()
			if target:
				target.interact(self)
		elif state == State.DIALOGUE and not ui.advance_dialogue():
			end_interaction()
		get_viewport().set_input_as_handled()
	elif (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE) and state != State.WALKING:
		end_interaction()
		get_viewport().set_input_as_handled()


## Interactions start from WALKING and end back there; they never stack.
func change_state(next: State) -> bool:
	if state != State.WALKING and next != State.WALKING:
		return false
	state = next
	player.controls_enabled = state == State.WALKING
	if state != State.WALKING:
		ui.show_prompt("")
	return true


func show_dialogue(lines: PackedStringArray) -> void:
	if not lines.is_empty() and change_state(State.DIALOGUE):
		ui.open_dialogue(lines)


func end_interaction() -> void:
	ui.close_dialogue()
	change_state(State.WALKING)

class_name InteractionManager
extends Node
## Owns the player's interaction state, and handles E and Escape.

enum State { WALKING, INSPECTING, SEATED, DIALOGUE, HIDING }

@export var player: CharacterBody3D
@export var detector: InteractionDetector
@export var ui: InteractionUI
@export var camera_controller: CameraController

var state := State.WALKING
var _inspected: InspectInteractable
var _returning := false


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
		elif state == State.INSPECTING or state == State.HIDING:
			end_interaction()
		elif state == State.DIALOGUE and not ui.advance_dialogue():
			end_interaction()
		get_viewport().set_input_as_handled()
	elif (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE) and state != State.WALKING:
		if _returning or not (_inspected and _inspected.handle_back()):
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


func inspect(target: InspectInteractable) -> void:
	if not change_state(target.get_state()):
		return
	_inspected = target
	ui.show_hint(target.get_exit_hint())
	var view := target.inspection_target.global_transform
	camera_controller.focus(view, target.fov).tween_callback(
		func() -> void: target.arrived(camera_controller.camera))


## From a camera view, the player stays locked until the camera is back.
func end_interaction() -> void:
	if state == State.DIALOGUE:
		ui.close_dialogue()
		change_state(State.WALKING)
	elif _inspected and not _returning:
		_returning = true
		var delay := _inspected.leaving()
		ui.show_hint("")
		camera_controller.release(delay).tween_callback(func() -> void:
			_returning = false
			_inspected = null
			change_state(State.WALKING))

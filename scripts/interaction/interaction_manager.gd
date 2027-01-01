class_name InteractionManager
extends Node
## Owns the player's interaction state, and handles E and Escape.

enum State { WALKING, INSPECTING, SEATED, DIALOGUE, HIDING, BROWSING, CHOOSING, SLEEPING, STEPPING }

const STEP_TIME := 0.45

@export var player: CharacterBody3D
@export var detector: InteractionDetector
@export var ui: InteractionUI
@export var camera_controller: CameraController
## While a booster pack is being opened, keys only move it along.
@export var opener: PackOpener

var state := State.WALKING
var _targeted: Interactable
var _inspected: InspectInteractable
var _held: Interactable
var _returning := false
var _mouse_mode := Input.MOUSE_MODE_CAPTURED


func _physics_process(_delta: float) -> void:
	if state == State.WALKING:
		var target := detector.get_target()
		ui.show_prompt(target.get_interaction_prompt() if target else "")
		_highlight(target)


func _highlight(target: Interactable) -> void:
	if target == _targeted:
		return
	if is_instance_valid(_targeted):
		_targeted.set_highlighted(false)
	_targeted = target
	if target:
		target.set_highlighted(true)


# _input runs before the player's handler, so Escape can close an interaction
# without also releasing the mouse. A left click does whatever E does.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _takes_click():
			_use()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if opener and opener.is_running():
		# Escape cannot skip cards, but does leave the grid at the end.
		if event.physical_keycode == KEY_E or (opener.is_showing_grid()
				and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE)):
			opener.advance()
		get_viewport().set_input_as_handled()
		return
	if event.physical_keycode == KEY_E:
		_use()
	elif (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE) and state != State.WALKING:
		if state != State.SLEEPING:
			_back()
		get_viewport().set_input_as_handled()


func _use() -> void:
	if state == State.WALKING:
		var target := detector.get_target()
		if target:
			target.interact(self)
	elif state in [State.INSPECTING, State.HIDING, State.BROWSING]:
		# E keeps or opens what is held, where Escape drops it.
		if _held:
			_held.decide(true)
		else:
			_back()
	elif state == State.DIALOGUE and not ui.advance_dialogue():
		end_interaction()
	elif state == State.CHOOSING:
		ui.press_choice()
	get_viewport().set_input_as_handled()


## The computer, card screens and choices handle their own clicks. While walking, the
## click which recaptures the mouse does nothing else.
func _takes_click() -> bool:
	if state == State.WALKING:
		return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	return state not in [State.SEATED, State.BROWSING, State.CHOOSING]


## Steps back within the view if it can, and otherwise leaves it.
func _back() -> void:
	if _held:
		_held.decide(false)
	elif _returning or not (_inspected and _inspected.handle_back()):
		end_interaction()


## Interactions start from WALKING and end back there; they never stack.
func change_state(next: State) -> bool:
	if state != State.WALKING and next != State.WALKING:
		return false
	state = next
	player.controls_enabled = state == State.WALKING
	ui.crosshair.visible = state == State.WALKING
	if state != State.WALKING:
		ui.show_prompt("")
		_highlight(null)
	return true


## Moves the player out of the way of something about to swing. Callbacks added
## to the returned tween run once they are clear and in control again.
func step_back(to: Vector3) -> Tween:
	change_state(State.STEPPING)
	var tween := create_tween()
	tween.tween_property(player, "global_position", to, STEP_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(change_state.bind(State.WALKING))
	return tween


func show_dialogue(lines: PackedStringArray) -> void:
	if not lines.is_empty() and change_state(State.DIALOGUE):
		ui.open_dialogue(lines)


## Offers a menu of labels, then uses the interactable or calls the Callable
## picked. A null one just closes.
func choose(options: Dictionary, message := "") -> void:
	if not change_state(State.CHOOSING):
		return
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ui.show_hint("[Esc] Cancel")
	ui.open_choice(PackedStringArray(options.keys()), func(label: String) -> void:
		end_interaction()
		var picked: Variant = options[label]
		if picked is Callable:
			picked.call()
		elif picked:
			picked.interact(self), message)


## Holds a card, booster pack or parcel up without moving the camera.
func hold(pickup: Interactable) -> void:
	if change_state(State.BROWSING):
		_held = pickup
		pickup.take_up()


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
	if _held:
		_held.put_away()
		_held = null
		change_state(State.WALKING)
	elif state == State.CHOOSING:
		ui.close_choice()
		ui.show_hint("")
		Input.mouse_mode = _mouse_mode
		change_state(State.WALKING)
	elif state == State.DIALOGUE:
		ui.close_dialogue()
		change_state(State.WALKING)
	elif _inspected and not _returning:
		_returning = true
		var delay := _inspected.leaving()
		ui.show_hint("")
		camera_controller.release(delay).tween_callback(func() -> void:
			var view := _inspected
			_returning = false
			_inspected = null
			change_state(State.WALKING)
			view.left())

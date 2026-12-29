class_name ComputerInteractable
extends InspectInteractable
## Sits the player at the computer and hands the mouse to its interface.

@export var interface: ComputerUI
## Unit cube scaled to the monitor's screen; the interface is fitted to it.
@export var screen: Node3D

var _mouse_mode := Input.MOUSE_MODE_CAPTURED


func _init() -> void:
	super()
	type = Type.COMPUTER


func get_state() -> InteractionManager.State:
	return InteractionManager.State.SEATED


func get_exit_hint() -> String:
	return "[Esc] Stand up"


func arrived(camera: Camera3D) -> void:
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	interface.open(camera, screen)


func leaving() -> float:
	if interface.visible:
		interface.close()
		Input.mouse_mode = _mouse_mode
	return 0.0

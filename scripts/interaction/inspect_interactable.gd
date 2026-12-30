class_name InspectInteractable
extends Interactable
## Moves the camera to inspection_target until the player presses E or Escape.

@export var fov := 55.0


func can_interact() -> bool:
	return super() and inspection_target != null


func interact(manager: InteractionManager) -> void:
	manager.inspect(self)


func get_state() -> InteractionManager.State:
	return InteractionManager.State.INSPECTING


func get_exit_hint() -> String:
	return "[E] Back"


## Called once the camera has reached the viewpoint.
func arrived(_camera: Camera3D) -> void:
	pass


## Lets a view use Escape to step back within itself. Returns true if it did.
func handle_back() -> bool:
	return false


## Called as the player backs out. Returns how long the camera should wait
## before it starts to return.
func leaving() -> float:
	return 0.0


## Called once the camera is back and the player can walk again.
func left() -> void:
	pass

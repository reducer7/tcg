class_name BinderInteractable
extends InspectInteractable
## Sits the player at the desk and opens the card binder.

@export var binder: CardBinder
## What the binder grows out of.
@export var books: Node3D
## Walking-mode controls text, which the binder would otherwise cover.
@export var hud: CanvasLayer

var _mouse_mode := Input.MOUSE_MODE_CAPTURED
var _open := false


## E backs out of this too, unlike the computer.
func get_state() -> InteractionManager.State:
	return InteractionManager.State.BROWSING


## The binder shows its own hint.
func get_exit_hint() -> String:
	return ""


func arrived(camera: Camera3D) -> void:
	_open = true
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.hide()
	binder.open(camera.unproject_position(books.global_position))


func handle_back() -> bool:
	if not binder.viewer.is_open():
		return false
	binder.put_back()
	return true


func leaving() -> float:
	if not _open:
		return 0.0
	_open = false
	Input.mouse_mode = _mouse_mode
	hud.show()
	return binder.close()

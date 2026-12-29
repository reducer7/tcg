class_name HideInteractable
extends InspectInteractable
## Hides the player in the wardrobe: the camera slips inside, the doors close
## to a slit, and the view can only turn a little.

const LOOK_YAW := deg_to_rad(30.0)
const LOOK_PITCH := deg_to_rad(20.0)

@export var wardrobe: WardrobeInteractable
## Shown while the doors are closed around the player.
@export var slit: Node3D

var _camera: Camera3D
var _look := Vector2.ZERO


func get_state() -> InteractionManager.State:
	return InteractionManager.State.HIDING


func get_exit_hint() -> String:
	return "[E] Get out"


func arrived(camera: Camera3D) -> void:
	_camera = camera
	_look = Vector2.ZERO
	slit.show()
	wardrobe.swing(WardrobeInteractable.AJAR_ANGLE)


func leaving() -> float:
	_camera = null
	slit.hide()
	return wardrobe.swing(WardrobeInteractable.OPEN_ANGLE)


func _unhandled_input(event: InputEvent) -> void:
	if not _camera or not event is InputEventMouseMotion:
		return
	_look -= event.relative * 0.002
	_look = _look.clamp(Vector2(-LOOK_YAW, -LOOK_PITCH), Vector2(LOOK_YAW, LOOK_PITCH))
	_camera.global_basis = inspection_target.global_basis * Basis.from_euler(Vector3(_look.y, _look.x, 0.0))

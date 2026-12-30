class_name HideInteractable
extends InspectInteractable
## Base for hiding places. While hidden, the view can only turn a little.

const LOOK_YAW := deg_to_rad(30.0)
const LOOK_PITCH := deg_to_rad(20.0)

var _camera: Camera3D
var _forward: Basis
var _look := Vector2.ZERO


func get_state() -> InteractionManager.State:
	return InteractionManager.State.HIDING


func get_exit_hint() -> String:
	return "[E] Get out"


func start_looking(camera: Camera3D, forward: Basis) -> void:
	_camera = camera
	_forward = forward
	_look = Vector2.ZERO


func stop_looking() -> void:
	_camera = null


func _unhandled_input(event: InputEvent) -> void:
	if not _camera or not event is InputEventMouseMotion:
		return
	_look -= Settings.look(event.relative)
	_look = _look.clamp(Vector2(-LOOK_YAW, -LOOK_PITCH), Vector2(LOOK_YAW, LOOK_PITCH))
	_camera.global_basis = _forward * Basis.from_euler(Vector3(_look.y, _look.x, 0.0))

class_name SleepInteractable
extends InspectInteractable
## Sits on the bed, lies back and sleeps through to the next day. Nothing
## interrupts it once it has started.

const LIE_DOWN := 1.6
const ASLEEP := 1.5
const GET_UP := 1.1

## Where the head rests; inspection_target is where the player sits.
@export var lying_view: Marker3D
@export var calendar: DeskCalendar
@export var hud: CanvasLayer

var _manager: InteractionManager


func interact(manager: InteractionManager) -> void:
	_manager = manager
	hud.hide()
	manager.inspect(self)


func get_state() -> InteractionManager.State:
	return InteractionManager.State.SLEEPING


func get_exit_hint() -> String:
	return ""


func arrived(camera: Camera3D) -> void:
	var ui := _manager.ui
	var standing := _manager.camera_controller.player_camera
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_glide(tween, camera, inspection_target.global_transform, lying_view.global_transform, LIE_DOWN)
	# Heavy lids: they droop, fight it once, then close.
	_lids(tween, ui, 1.0, 0.3, 0.7)
	_lids(tween, ui, 0.3, 0.6, 0.4)
	_lids(tween, ui, 0.6, 0.0, 0.9)
	tween.tween_interval(ASLEEP)
	_lids(tween, ui, 0.0, 0.5, 0.6)
	_lids(tween, ui, 0.5, 0.15, 0.3)
	_lids(tween, ui, 0.15, 1.0, 0.8)
	_glide(tween, camera, lying_view.global_transform, inspection_target.global_transform, GET_UP)
	_glide(tween, camera, inspection_target.global_transform, standing.global_transform, GET_UP)
	tween.tween_callback(_manager.end_interaction)


func left() -> void:
	# The HUD returns first, for the day announcement to put away and restore.
	hud.show()
	calendar.day += 1


func _glide(tween: Tween, camera: Camera3D, from: Transform3D, to: Transform3D, duration: float) -> void:
	tween.tween_method(func(weight: float) -> void:
		camera.global_transform = from.interpolate_with(to, weight),
		0.0, 1.0, duration)


func _lids(tween: Tween, ui: InteractionUI, from: float, to: float, duration: float) -> void:
	tween.tween_method(ui.set_lids, from, to, duration)

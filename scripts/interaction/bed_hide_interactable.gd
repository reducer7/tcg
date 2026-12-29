class_name BedHideInteractable
extends HideInteractable
## Drops the camera to the floor beside the bed, then fades through to looking
## out from underneath. Getting out does the same in reverse.

const FADE := 0.35

@export var under_view: Marker3D
@export var bed: Node3D
## Stands in for the bed, whose model leaves no room to see from beneath it.
@export var underside: Node3D

var _ui: InteractionUI
var _bed_camera: Camera3D
var _is_under := false
var _tween: Tween


func interact(manager: InteractionManager) -> void:
	_ui = manager.ui
	manager.inspect(self)


func arrived(camera: Camera3D) -> void:
	_bed_camera = camera
	_fade_through(_crawl_under)


func leaving() -> float:
	stop_looking()
	if _is_under:
		_fade_through(_crawl_out)
		return FADE * 2.0
	# Backed out before getting underneath.
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_ui.fade, "modulate:a", 0.0, FADE)
	return 0.0


func _fade_through(change: Callable) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_ui.fade, "modulate:a", 1.0, FADE)
	_tween.tween_callback(change)
	_tween.tween_property(_ui.fade, "modulate:a", 0.0, FADE)


func _crawl_under() -> void:
	_is_under = true
	bed.hide()
	underside.show()
	_bed_camera.global_transform = under_view.global_transform
	start_looking(_bed_camera, under_view.global_basis)


func _crawl_out() -> void:
	_is_under = false
	bed.show()
	underside.hide()
	_bed_camera.global_transform = inspection_target.global_transform

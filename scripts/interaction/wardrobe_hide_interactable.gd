class_name WardrobeHideInteractable
extends HideInteractable
## The camera slips into the wardrobe and the doors close behind it, with one
## left ajar.

@export var wardrobe: WardrobeInteractable


func arrived(camera: Camera3D) -> void:
	start_looking(camera, inspection_target.global_basis)
	wardrobe.swing(WardrobeInteractable.AJAR_ANGLE, 0.0)


func leaving() -> float:
	stop_looking()
	return wardrobe.swing(WardrobeInteractable.OPEN_ANGLE)

class_name WardrobeHideInteractable
extends HideInteractable
## The camera slips into the wardrobe and the doors close behind it, with one
## left ajar. Getting out, the player steps forward rather than returning to where
## they stood.

@export var wardrobe: WardrobeInteractable
@export var player: CharacterBody3D
## Where the player ends up, facing out as they did while hidden.
@export var step_out: Marker3D


func arrived(camera: Camera3D) -> void:
	start_looking(camera, inspection_target.global_basis)
	wardrobe.swing(WardrobeInteractable.AJAR_ANGLE, 0.0)


func leaving() -> float:
	stop_looking()
	player.global_position = step_out.global_position
	player.global_rotation.y = inspection_target.global_rotation.y
	(player.get_node("Camera3D") as Camera3D).rotation.x = 0.0
	return wardrobe.swing(WardrobeInteractable.OPEN_ANGLE)

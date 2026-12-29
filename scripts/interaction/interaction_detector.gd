class_name InteractionDetector
extends RayCast3D
## Casts from the centre of the camera. Walls and furniture block the ray.

const MAX_DISTANCE := 2.5


func _ready() -> void:
	target_position = Vector3(0, 0, -MAX_DISTANCE)
	collision_mask = 1 | Interactable.LAYER
	collide_with_areas = true


func get_target() -> Interactable:
	force_raycast_update()
	var target := get_collider() as Interactable
	return target if target and target.can_interact() else null

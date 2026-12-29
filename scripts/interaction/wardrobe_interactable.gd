class_name WardrobeInteractable
extends Interactable
## Swings the two wardrobe doors. Looking into the open wardrobe offers to hide.

const OPEN_ANGLE := deg_to_rad(100.0)
## Leaves a slit between the doors while hiding.
const AJAR_ANGLE := deg_to_rad(5.0)
## Door width plus the player's radius.
const SWING_CLEARANCE := 1.11
const DURATION := 0.7

## Hinge of the door that opens with a negative turn, then the positive one.
@export var left_hinge: Node3D
@export var right_hinge: Node3D
@export var hiding_spot: HideInteractable

var is_open := false
var _tween: Tween


func _init() -> void:
	super()
	type = Type.TOGGLE


func can_interact() -> bool:
	return super() and not (_tween and _tween.is_running())


func get_interaction_prompt() -> String:
	return "[E] Hide" if is_open else "[E] Open wardrobe"


func interact(manager: InteractionManager) -> void:
	if not is_open:
		toggle(manager)
	elif _has_room(manager):
		manager.inspect(hiding_spot)


func toggle(manager: InteractionManager) -> void:
	if _has_room(manager):
		is_open = not is_open
		swing(OPEN_ANGLE if is_open else 0.0)


## Returns how long the doors will take to get there.
func swing(angle: float) -> float:
	if _tween:
		_tween.kill()
	if is_equal_approx(right_hinge.rotation.y, angle):
		return 0.0
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(left_hinge, "rotation:y", -angle, DURATION)
	_tween.tween_property(right_hinge, "rotation:y", angle, DURATION)
	return DURATION


func _has_room(manager: InteractionManager) -> bool:
	for hinge in [left_hinge, right_hinge]:
		var offset: Vector3 = manager.player.global_position - hinge.global_position
		if Vector2(offset.x, offset.z).length() < SWING_CLEARANCE:
			manager.show_dialogue(PackedStringArray(["I need to step back first."]))
			return false
	return true

class_name WardrobeInteractable
extends Interactable
## Swings the two wardrobe doors. Looking into the open wardrobe offers to hide.

const OPEN_ANGLE := deg_to_rad(100.0)
## How far one door is left open while hiding.
const AJAR_ANGLE := deg_to_rad(20.0)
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
	else:
		manager.inspect(hiding_spot)


func toggle(manager: InteractionManager) -> void:
	var from := manager.player.global_position
	var to := _clear_spot(from)
	if to.is_equal_approx(from):
		_flip()
	else:
		manager.step_back(to).tween_callback(_flip)


func _flip() -> void:
	is_open = not is_open
	swing(OPEN_ANGLE if is_open else 0.0)


## Returns how long the doors will take to get there.
func swing(right_angle: float, left_angle := right_angle) -> float:
	if _tween:
		_tween.kill()
	if is_equal_approx(right_hinge.rotation.y, right_angle) and is_equal_approx(left_hinge.rotation.y, -left_angle):
		return 0.0
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(left_hinge, "rotation:y", -left_angle, DURATION)
	_tween.tween_property(right_hinge, "rotation:y", right_angle, DURATION)
	return DURATION


## Where someone at `at` must stand for both doors to swing, which may be where
## they already are.
func _clear_spot(at: Vector3) -> Vector3:
	var x := at.x
	for hinge in [left_hinge, right_hinge]:
		var offset: Vector3 = at - hinge.global_position
		if Vector2(offset.x, offset.z).length() < SWING_CLEARANCE:
			x = minf(x, hinge.global_position.x
					- sqrt(SWING_CLEARANCE * SWING_CLEARANCE - offset.z * offset.z) - 0.02)
	at.x = x
	return at

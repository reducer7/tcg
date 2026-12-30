class_name DoorInteractable
extends Interactable
## Swings the front door into the room.

const OPEN_ANGLE := deg_to_rad(-95.0)
## Door width plus the player's radius.
const SWING_CLEARANCE := 1.12
const DURATION := 0.8

@export var hinge: Node3D

var is_open := false
var _tween: Tween


func _init() -> void:
	super()
	type = Type.TOGGLE


func can_interact() -> bool:
	return super() and not (_tween and _tween.is_running())


func get_interaction_prompt() -> String:
	return "[E] Close door" if is_open else "[E] Open door"


## Puts the door where a saved game left it, without the swing.
func set_open(open: bool) -> void:
	if _tween:
		_tween.kill()
	is_open = open
	hinge.rotation.y = OPEN_ANGLE if open else 0.0


func interact(manager: InteractionManager) -> void:
	var offset := manager.player.global_position - hinge.global_position
	# The door sweeps the floor in front of it, and closes across the doorway.
	if offset.x < 0.3 and offset.z < 0.6 and Vector2(offset.x, offset.z).length() < SWING_CLEARANCE:
		manager.show_dialogue(PackedStringArray(["I need to step back first."]))
		return
	is_open = not is_open
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(hinge, "rotation:y", OPEN_ANGLE if is_open else 0.0, DURATION)

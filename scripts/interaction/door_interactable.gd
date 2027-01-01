class_name DoorInteractable
extends Interactable
## Swings the front door into the room.

const OPEN_ANGLE := deg_to_rad(-95.0)
## Door width plus the player's radius.
const SWING_CLEARANCE := 1.12
const DURATION := 0.8

@export var hinge: Node3D
## The landlord's note on the door.
@export var notice: Node3D

var is_open := false
var _tween: Tween
var _rent_notice := ""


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


func slam_shut() -> Tween:
	if _tween:
		_tween.kill()
	is_open = false
	_tween = create_tween()
	_tween.tween_property(hinge, "rotation:y", 0.0, 0.2) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	return _tween


## text is what is said on opening the door; note is what is printed on the paper.
func set_rent_notice(text: String, note := {}) -> void:
	_rent_notice = text
	if notice:
		notice.visible = not text.is_empty()
		var zoom: NoteInteractable = notice.get_node("Zoom")
		zoom.set_note(note)
		# A hidden note must not block the door's own interaction.
		(zoom.get_node("Shape") as CollisionShape3D).disabled = text.is_empty()


func interact(manager: InteractionManager) -> void:
	var from := manager.player.global_position
	var to := _clear_spot(from)
	if to.is_equal_approx(from):
		_swing(manager)
	else:
		manager.step_back(to).tween_callback(_swing.bind(manager))


## Where someone at `at` must stand for the door to swing, which may be where they
## already are.
func _clear_spot(at: Vector3) -> Vector3:
	var offset := at - hinge.global_position
	if offset.z >= 0.0:
		# In the doorway from the hall side, only the closed door can touch them.
		if offset.z < 0.3:
			at.z = hinge.global_position.z + 0.31
	# The door sweeps the floor in front of it, and closes across the doorway.
	elif offset.x < 0.3 and Vector2(offset.x, offset.z).length() < SWING_CLEARANCE:
		at.z = hinge.global_position.z \
				- sqrt(SWING_CLEARANCE * SWING_CLEARANCE - offset.x * offset.x) - 0.02
	return at


func _swing(manager: InteractionManager) -> void:
	is_open = not is_open
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(hinge, "rotation:y", OPEN_ANGLE if is_open else 0.0, DURATION)
	if is_open and not _rent_notice.is_empty():
		manager.show_dialogue(PackedStringArray([_rent_notice]))

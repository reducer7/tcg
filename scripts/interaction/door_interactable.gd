class_name DoorInteractable
extends Interactable
## Swings the front door into the room.

const OPEN_ANGLE := deg_to_rad(-95.0)
## Door width plus the player's radius.
const SWING_CLEARANCE := 1.12
const DURATION := 0.8

@export var hinge: Node3D
@export var notice_label: Label3D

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


func set_rent_notice(text: String) -> void:
	_rent_notice = text
	if notice_label:
		notice_label.text = text
		notice_label.visible = not text.is_empty()
		# A hidden note must not block the door's own interaction.
		var zoom := notice_label.get_node_or_null("Zoom/Shape") as CollisionShape3D
		if zoom:
			zoom.disabled = text.is_empty()


func interact(manager: InteractionManager) -> void:
	var offset := manager.player.global_position - hinge.global_position
	# The door sweeps the floor in front of it, and closes across the doorway.
	if offset.x < 0.3 and offset.z < 0.6 and Vector2(offset.x, offset.z).length() < SWING_CLEARANCE:
		manager.show_dialogue(PackedStringArray(["I need to step back first."]))
		return
	is_open = not is_open
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(hinge, "rotation:y", OPEN_ANGLE if is_open else 0.0, DURATION)
	if is_open and not _rent_notice.is_empty():
		manager.show_dialogue(PackedStringArray([_rent_notice]))

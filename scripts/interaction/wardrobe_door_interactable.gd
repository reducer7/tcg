class_name WardrobeDoorInteractable
extends Interactable
## Lets the player close the wardrobe by looking at one of its open doors.

@export var wardrobe: WardrobeInteractable


func _init() -> void:
	super()
	type = Type.TOGGLE


func can_interact() -> bool:
	return super() and wardrobe.is_open and wardrobe.can_interact()


func interact(manager: InteractionManager) -> void:
	wardrobe.toggle(manager)

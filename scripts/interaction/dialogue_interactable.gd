class_name DialogueInteractable
extends Interactable
## Shows one or more lines of dialogue.

@export var lines: PackedStringArray


func can_interact() -> bool:
	return super() and not lines.is_empty()


func interact(manager: InteractionManager) -> void:
	manager.show_dialogue(lines)

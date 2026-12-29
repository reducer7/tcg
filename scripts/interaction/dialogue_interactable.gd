class_name DialogueInteractable
extends Interactable
## Shows one or more lines of dialogue.

@export var lines: PackedStringArray
## A card turned up the first time this is used, in place of the dialogue.
## Keep it hidden and on no collision layer so it cannot be seen or aimed at.
@export var hidden_card: CardPickup


func can_interact() -> bool:
	return super() and not lines.is_empty()


func interact(manager: InteractionManager) -> void:
	if is_instance_valid(hidden_card):
		hidden_card.interact(manager)
	else:
		manager.show_dialogue(lines)

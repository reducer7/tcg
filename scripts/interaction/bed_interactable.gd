class_name BedInteractable
extends Interactable
## Asks what the player wants the bed for.

@export var sleep_spot: SleepInteractable
@export var hiding_spot: BedHideInteractable


func interact(manager: InteractionManager) -> void:
	manager.choose({"Sleep": sleep_spot, "Hide": hiding_spot, "Cancel": null})

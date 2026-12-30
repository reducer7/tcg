class_name BringInsideInteractable
extends Interactable
## On a trade box left outside. Using either one brings both in.

var delivery: Delivery


func interact(_manager: InteractionManager) -> void:
	delivery.bring_inside()

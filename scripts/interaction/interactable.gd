class_name Interactable
extends Area3D
## A surface the player can look at and use. Give it a CollisionShape3D that
## sits just proud of the object, and override interact().

enum Type { DIALOGUE, INSPECT, COMPUTER, TOGGLE }

## Interactables have their own physics layer, so nothing walks into them.
const LAYER := 2

@export var prompt := "Interact"
@export var type := Type.DIALOGUE
@export var enabled := true
## Camera viewpoint for interactions that move the camera.
@export var inspection_target: Marker3D


func _init() -> void:
	collision_layer = LAYER
	collision_mask = 0
	monitoring = false


func get_interaction_prompt() -> String:
	return "[E] " + prompt


func can_interact() -> bool:
	return enabled


## Called as the player's aim moves onto and off this.
func set_highlighted(_on: bool) -> void:
	pass


func interact(_manager: InteractionManager) -> void:
	pass

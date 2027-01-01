class_name HallBounds
extends Node3D
## Lets the player a few steps out into the corridor. The origin matches the
## Hallway's: on the floor at the outer face of the door wall, mid doorway.

## How far either side of the doorway the player can get.
const REACH := 1.8
const DEPTH := 1.6
## Half the width of the gap left in the door wall.
const DOORWAY := 0.46

@export var interaction: InteractionManager


func _ready() -> void:
	var width := (REACH + 0.6) * 2.0
	var side := width / 2.0 - DOORWAY
	_add_block(Vector3(width, 0.2, DEPTH), Vector3(0.0, -0.1, DEPTH / 2.0))
	_add_block(Vector3(width, 2.2, 0.1), Vector3(0.0, 1.1, DEPTH + 0.05))
	for x in [-1.0, 1.0]:
		_add_block(Vector3(side, 2.2, 0.05), Vector3(x * (DOORWAY + side / 2.0), 1.1, -0.025))


func _physics_process(_delta: float) -> void:
	if interaction.state != InteractionManager.State.WALKING:
		return
	var player := interaction.player
	var at := to_local(player.global_position)
	if at.z > 0.0 and absf(at.x) > REACH:
		at.x = signf(at.x) * (REACH - 0.1)
		player.global_position = to_global(at)
		interaction.show_dialogue(PackedStringArray(["I don't feel well..."]))


## Whether a point is through the front door, doorway included.
func contains(point: Vector3) -> bool:
	return to_local(point).z > -0.2


func _add_block(size: Vector3, centre: Vector3) -> void:
	var body := StaticBody3D.new()
	# The player collides with this layer; the interaction ray passes through it.
	body.collision_layer = 4
	body.position = centre
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)

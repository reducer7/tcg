class_name Delivery
extends Node
## The overnight delivery. Both trade boxes go out to the doorstep, whatever was for
## sale is taken, and anything bought turns up in the buys box. They stay out until
## the player brings them inside. The notes stay on the wall.

## The part of each trade box which moves, holding a "Contents" node.
@export var buys_box: Node3D
@export var selling_box: Node3D
@export var buys_doorstep: Marker3D
@export var selling_doorstep: Marker3D
## Lights the side of the boxes facing the door, while they are out there.
@export var doorstep_light: Light3D
## Booster packs bought but not yet delivered. Some to start with, for testing.
@export var packs_on_order: Array[PackedScene] = []
## Put in the selling box at the start, for testing.
@export var test_sale: PackedScene
## What a delivered parcel is opened with.
@export var parcel_viewer: ParcelViewer
@export var booster_viewer: BoosterViewer
@export var shelf: BoosterShelf
@export var hud: CanvasLayer

## The most booster packs delivered in one night.
const MAX_PACKS := 5

var boxes_outside := false

var _handles: Array[BringInsideInteractable] = []


func _ready() -> void:
	if test_sale:
		var pack := MeshInstance3D.new()
		pack.mesh = BoosterShelf.bake(test_sale, self)
		pack.position.y = 0.02
		pack.rotation = Vector3(-PI / 2.0, 0.3, 0.0)
		selling_box.get_node("Contents").add_child(pack)
	for box in [buys_box, selling_box]:
		_handles.append(_add_handle(box))


func overnight() -> void:
	for item in selling_box.get_node("Contents").get_children():
		item.free()
	var contents := buys_box.get_node("Contents")
	if not packs_on_order.is_empty():
		var parcel := DeliveryParcel.new()
		parcel.delivery = self
		parcel.packs.assign(packs_on_order.slice(0, MAX_PACKS))
		packs_on_order.assign(packs_on_order.slice(MAX_PACKS))
		var count := contents.get_child_count()
		parcel.position = Vector3(0.0, 0.012 + 0.087 * count, 0.0)
		# The front faces into the room.
		parcel.rotation.y = PI + (0.12 if count % 2 == 0 else -0.1)
		contents.add_child(parcel)
	_place(true)


func bring_inside() -> void:
	_place(false)


## Whether any booster packs are still waiting in the buys box.
func has_boosters() -> bool:
	for parcel: DeliveryParcel in buys_box.get_node("Contents").get_children():
		if not parcel.packs.is_empty():
			return true
	return false


func _place(outside: bool) -> void:
	boxes_outside = outside
	doorstep_light.visible = outside
	buys_box.global_transform = buys_doorstep.global_transform if outside \
			else buys_box.get_parent().global_transform
	selling_box.global_transform = selling_doorstep.global_transform if outside \
			else selling_box.get_parent().global_transform
	for box in [buys_box, selling_box]:
		# The hall and the bedroom are lit separately, by render layer.
		for mesh in box.find_children("*", "GeometryInstance3D", true, false):
			mesh.layers = 2 if outside else 1
	# Parcels can only be picked up indoors.
	for parcel: DeliveryParcel in buys_box.get_node("Contents").get_children():
		parcel.enabled = not outside
		parcel.collision_layer = 0 if outside else Interactable.LAYER
	for handle in _handles:
		handle.enabled = outside
		handle.collision_layer = Interactable.LAYER if outside else 0


## Sits just proud of the box, so that aiming at it finds this first.
func _add_handle(box: Node3D) -> BringInsideInteractable:
	var handle := BringInsideInteractable.new()
	handle.delivery = self
	handle.prompt = "Bring inside"
	handle.enabled = false
	handle.collision_layer = 0
	var size := BoxShape3D.new()
	size.size = Vector3(0.42, 0.27, 0.34)
	var shape := CollisionShape3D.new()
	shape.shape = size
	shape.position.y = 0.135
	handle.add_child(shape)
	box.add_child(handle)
	return handle

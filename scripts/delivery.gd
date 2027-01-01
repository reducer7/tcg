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
## Booster packs bought but not yet delivered.
var packs_on_order: Array[Booster] = []
## What a delivered parcel is opened with.
@export var parcel_viewer: ParcelViewer
@export var booster_viewer: BoosterViewer
@export var shelf: BoosterShelf
@export var hud: CanvasLayer

## The most booster packs in one parcel.
const MAX_PACKS := 5

var boxes_outside := false

var _handles: Array[BringInsideInteractable] = []


func _ready() -> void:
	for box in [buys_box, selling_box]:
		_handles.append(_add_handle(box))


func overnight() -> void:
	_clear_sale()
	while not packs_on_order.is_empty():
		var packs := packs_on_order.slice(0, MAX_PACKS)
		_add_parcel(packs, _slip_for(packs))
		packs_on_order.assign(packs_on_order.slice(MAX_PACKS))
	_place(true)


func bring_inside() -> void:
	_place(false)


## The packs in each parcel still in the buys box.
func get_parcels() -> Array:
	var parcels := []
	for parcel: DeliveryParcel in buys_box.get_node("Contents").get_children():
		if not parcel.is_queued_for_deletion():
			parcels.append(parcel.packs)
	return parcels


## The sales slip in each of those parcels.
func get_slips() -> Array:
	var slips := []
	for parcel: DeliveryParcel in buys_box.get_node("Contents").get_children():
		if not parcel.is_queued_for_deletion():
			slips.append(parcel.slip)
	return slips


## Whether there is still something for sale in the selling box.
func has_sale() -> bool:
	return selling_box.get_node("Contents").get_child_count() > 0


## Bundles cards into the selling box, or empties it.
func set_sale(full: bool) -> void:
	if full == has_sale():
		return
	if not full:
		_clear_sale()
		return
	var bundle := Node3D.new()
	bundle.position.y = 0.03
	bundle.rotation.y = 0.3
	# A stack of cards with a paper band about it.
	for part in [[Vector3(0.07, 0.035, 0.1), Color("f5e6d3")], [Vector3(0.072, 0.037, 0.022), Color("72506e")]]:
		var mesh := BoxMesh.new()
		mesh.size = part[0]
		var material := StandardMaterial3D.new()
		material.albedo_color = part[1]
		var piece := MeshInstance3D.new()
		piece.mesh = mesh
		piece.material_override = material
		piece.layers = 2 if boxes_outside else 1
		bundle.add_child(piece)
	selling_box.get_node("Contents").add_child(bundle)


## Puts a saved game's boxes back as they were.
func restore(parcels: Array, slips: Array, outside: bool) -> void:
	for i in parcels.size():
		_add_parcel(parcels[i], slips[i] if i < slips.size() else {})
	_place(outside)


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


## What the slip in a parcel of these packs says, or nothing if none were bought.
func _slip_for(packs: Array[Booster]) -> Dictionary:
	var lines := []
	var day := 0
	for pack in packs:
		if pack.price > 0:
			lines.append([pack.series, PackRules.type_of(pack.design), pack.price])
			day = pack.ordered
	return {} if lines.is_empty() else {day = day, lines = lines}


func _add_parcel(packs: Array[Booster], slip: Dictionary) -> void:
	var contents := buys_box.get_node("Contents")
	var parcel := DeliveryParcel.new()
	parcel.delivery = self
	parcel.packs.assign(packs)
	parcel.slip = slip
	var count := contents.get_child_count()
	parcel.position = Vector3(0.0, 0.012 + 0.087 * count, 0.0)
	# The front faces into the room.
	parcel.rotation.y = PI + (0.12 if count % 2 == 0 else -0.1)
	contents.add_child(parcel)


func _clear_sale() -> void:
	for item in selling_box.get_node("Contents").get_children():
		item.free()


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

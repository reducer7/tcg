class_name DeliveryParcel
extends Interactable
## A parcel of booster packs in the buys box. Using it holds it up, to be dropped
## back or opened. Opening it lifts out one pack at a time, each to be added to
## the collection or dropped back in. An emptied parcel is destroyed.

enum Stage { CHOOSING, BUSY, SLIP, PACK }

var packs: Array[Booster] = []
## The sales slip it came with, which lists what was first in it.
var slip := {}
var delivery: Delivery
var box := ParcelBox.new()

var _manager: InteractionManager
var _mouse_mode := Input.MOUSE_MODE_CAPTURED
var _stage := Stage.BUSY
## The pack being looked at, then how many have been and how many there were.
var _index := 0
var _seen := 0
var _total := 0


func _ready() -> void:
	prompt = "Pick up parcel"
	add_child(box)
	box.set_packs(packs)
	# Covers the whole buys box, whose own collision would otherwise be hit first.
	var size := BoxShape3D.new()
	size.size = Vector3(0.42, 0.27, 0.34)
	var shape := CollisionShape3D.new()
	shape.shape = size
	shape.position.y = 0.135 - position.y
	shape.rotation.y = -rotation.y
	add_child(shape)


func interact(manager: InteractionManager) -> void:
	_manager = manager
	manager.hold(self)


func take_up() -> void:
	hide()
	delivery.hud.hide()
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_stage = Stage.CHOOSING
	delivery.parcel_viewer.chosen.connect(decide)
	delivery.parcel_viewer.present(packs, global_position + Vector3.UP * ParcelBox.SIZE.y / 2.0,
			not slip.is_empty())


## Yes opens the parcel or keeps the pack in hand; no puts either back.
func decide(yes: bool) -> void:
	if _stage == Stage.CHOOSING and delivery.parcel_viewer.is_presented():
		if yes:
			_open()
		else:
			_set_down()
	elif _stage == Stage.SLIP:
		delivery.parcel_viewer.slip.hide()
		_unload()
	elif _stage == Stage.PACK and delivery.booster_viewer.is_presented():
		_stow(yes)


func put_away() -> void:
	delivery.parcel_viewer.chosen.disconnect(decide)
	delivery.hud.show()
	Input.mouse_mode = _mouse_mode
	if not packs.is_empty():
		box.set_packs(packs)
		show()
		return
	enabled = false
	queue_free()


func _set_down() -> void:
	_stage = Stage.BUSY
	await delivery.parcel_viewer.dismiss().finished
	_manager.end_interaction()


func _open() -> void:
	_stage = Stage.BUSY
	_index = 0
	_seen = 0
	_total = packs.size()
	delivery.parcel_viewer.set_menu(false)
	await delivery.parcel_viewer.set_lid(true).finished
	# The slip is read before any pack is lifted out.
	if slip.is_empty():
		_unload()
	else:
		delivery.parcel_viewer.slip.present(slip)
		_stage = Stage.SLIP


func _unload() -> void:
	_stage = Stage.BUSY
	delivery.booster_viewer.chosen.connect(decide)
	delivery.booster_viewer.open_requested.connect(_unpack)
	_lift()


## Opens the pack in hand there and then.
func _unpack(order: PackOpener.Order) -> void:
	if _stage != Stage.PACK:
		return
	_stage = Stage.BUSY
	packs.remove_at(_index)
	await delivery.booster_viewer.unpack(order)
	delivery.parcel_viewer.set_packs(packs)
	_lift()


## Takes the next pack out of the box, or finishes once all have been seen.
func _lift() -> void:
	if _index >= packs.size():
		_finish()
		return
	var rest := packs.duplicate()
	rest.remove_at(_index)
	delivery.parcel_viewer.set_packs(rest)
	_seen += 1
	delivery.booster_viewer.open_pack(packs[_index], delivery.parcel_viewer.get_mouth_rect(),
			"%d of %d" % [_seen, _total])
	_stage = Stage.PACK


func _stow(keep: bool) -> void:
	_stage = Stage.BUSY
	var to := Rect2()
	if keep:
		delivery.shelf.store(packs[_index])
		packs.remove_at(_index)
		# A kept pack leaves off the bottom of the screen, not back into the box.
		var screen := get_viewport().get_visible_rect().size
		to = Rect2(screen.x / 2.0 - 40.0, screen.y * 1.2, 80.0, 140.0)
	else:
		_index += 1
	await delivery.booster_viewer.close(to).finished
	delivery.parcel_viewer.set_packs(packs)
	_lift()


func _finish() -> void:
	delivery.booster_viewer.chosen.disconnect(decide)
	delivery.booster_viewer.open_requested.disconnect(_unpack)
	if packs.is_empty():
		await delivery.parcel_viewer.destroy().finished
	else:
		await delivery.parcel_viewer.set_lid(false).finished
		await delivery.parcel_viewer.dismiss().finished
	_manager.end_interaction()

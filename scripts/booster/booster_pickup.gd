class_name BoosterPickup
extends Interactable
## A booster pack lying about the room. Using it shows the pack off, to be added to
## the collection on the booster shelf or dropped back where it was. The pack
## faces the node's +Z.

const GLOW_MARGIN := 0.03
const GLOW_SHADER := preload("res://shaders/pickup_glow.gdshader")

## The wrapper's design and the series of the cards inside.
@export var pack: PackedScene
@export var series := "A"
@export var shelf: BoosterShelf
@export var viewer: BoosterViewer
## Walking-mode controls text, hidden while the pack is held.
@export var hud: CanvasLayer

## Whether putting the pack away adds it to the collection, rather than dropping it.
var keep := false

var _opened := false
var _manager: InteractionManager
var _mouse_mode := Input.MOUSE_MODE_CAPTURED
var _glow: MeshInstance3D


func _ready() -> void:
	prompt = "Pick up booster pack"
	var body := MeshInstance3D.new()
	body.mesh = BoosterShelf.bake(pack, self, series)
	add_child(body)
	var bounds := body.mesh.get_aabb()
	var size := Vector2(bounds.size.x, bounds.size.y)

	var material := ShaderMaterial.new()
	material.shader = GLOW_SHADER
	material.set_shader_parameter("half_size", size / 2.0)
	material.set_shader_parameter("margin", GLOW_MARGIN)
	var quad := QuadMesh.new()
	quad.size = size + Vector2.ONE * GLOW_MARGIN * 2.0
	_glow = MeshInstance3D.new()
	_glow.mesh = quad
	_glow.material_override = material
	_glow.position.z = bounds.position.z
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.hide()
	add_child(_glow)

	var box := BoxShape3D.new()
	box.size = Vector3(size.x + 0.02, size.y + 0.02, 0.03)
	var shape := CollisionShape3D.new()
	shape.shape = box
	add_child(shape)


func set_highlighted(on: bool) -> void:
	_glow.visible = on


func is_highlighted() -> bool:
	return _glow.visible


func interact(manager: InteractionManager) -> void:
	_manager = manager
	manager.hold(self)


func take_up() -> void:
	var camera := get_viewport().get_camera_3d()
	var from := Rect2(camera.unproject_position(global_position) - Vector2(20, 35), Vector2(40, 70))
	keep = false
	hide()
	hud.hide()
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	viewer.open_pack(Booster.make(pack, series), from)
	viewer.chosen.connect(decide)
	viewer.open_requested.connect(_unpack)


func put_away() -> void:
	viewer.chosen.disconnect(decide)
	viewer.open_requested.disconnect(_unpack)
	viewer.close()
	hud.show()
	Input.mouse_mode = _mouse_mode
	if not keep and not _opened:
		show()
		return
	if keep:
		shelf.store(Booster.make(pack, series))
	enabled = false
	queue_free()


func decide(add: bool) -> void:
	keep = add
	_manager.end_interaction()


func _unpack(order: PackOpener.Order) -> void:
	_opened = true
	await viewer.unpack(order)
	_manager.end_interaction()

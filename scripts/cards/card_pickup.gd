class_name CardPickup
extends Interactable
## A card lying about the room. Using it shows the card off, to be added to the
## binder or dropped back where it was. The card faces the node's +Z.

const HEIGHT := 0.16
const GLOW_MARGIN := 0.03
const GLOW_SHADER := preload("res://shaders/pickup_glow.gdshader")

@export var card: CardData
@export var binder: CardBinder
## Walking-mode controls text, hidden while the card is held.
@export var hud: CanvasLayer

## Whether putting the card away adds it to the binder, rather than dropping it.
var keep := false

var _manager: InteractionManager
## A card searched out of a box stays out of sight if dropped.
var _was_visible := true
var _mouse_mode := Input.MOUSE_MODE_CAPTURED
var _glow: MeshInstance3D


func _ready() -> void:
	prompt = "Pick up card"
	if card:
		set_card(card)


## Which card is lying here. Called once, as it cannot be swapped afterwards.
func set_card(found: CardData) -> void:
	card = found
	var size := Vector2(HEIGHT * card.get_aspect(), HEIGHT)

	var region := card.get_uv_region()
	var face := StandardMaterial3D.new()
	face.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	face.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	face.albedo_texture = card.art
	# Sits in the dim room, without the glare of a screen.
	face.albedo_color = Color(0.75, 0.72, 0.8)
	face.uv1_offset = Vector3(region.position.x, region.position.y, 0.0)
	face.uv1_scale = Vector3(region.size.x, region.size.y, 1.0)
	_add_quad(size, face, 0.0)

	var glow := ShaderMaterial.new()
	glow.shader = GLOW_SHADER
	glow.set_shader_parameter("half_size", size / 2.0)
	glow.set_shader_parameter("margin", GLOW_MARGIN)
	_glow = _add_quad(size + Vector2.ONE * GLOW_MARGIN * 2.0, glow, -0.002)
	_glow.hide()

	var box := BoxShape3D.new()
	# Generous, as the card is small to aim at.
	box.size = Vector3(size.x + 0.06, size.y + 0.04, 0.04)
	var shape := CollisionShape3D.new()
	shape.shape = box
	add_child(shape)


func set_highlighted(on: bool) -> void:
	if _glow:
		_glow.visible = on


func is_highlighted() -> bool:
	return _glow != null and _glow.visible


func interact(manager: InteractionManager) -> void:
	_manager = manager
	manager.hold(self)


func take_up() -> void:
	var camera := get_viewport().get_camera_3d()
	var from := Rect2(camera.unproject_position(global_position) - Vector2(20, 30), Vector2(40, 60))
	keep = false
	_was_visible = visible
	hide()
	hud.hide()
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	binder.viewer.open(card, from, "New card: " + card.get_label())
	binder.viewer.offer_choice("card")
	binder.viewer.chosen.connect(decide)


func put_away() -> void:
	binder.viewer.chosen.disconnect(decide)
	binder.viewer.close()
	hud.show()
	Input.mouse_mode = _mouse_mode
	if not keep:
		visible = _was_visible
		return
	binder.add(card)
	enabled = false
	queue_free()


func decide(add: bool) -> void:
	keep = add
	_manager.end_interaction()


func _add_quad(size: Vector2, material: Material, depth: float) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = size
	var quad := MeshInstance3D.new()
	quad.mesh = mesh
	quad.material_override = material
	quad.position.z = depth
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(quad)
	return quad

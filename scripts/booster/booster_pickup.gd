class_name BoosterPickup
extends Interactable
## A booster pack lying about the room. Using it sends it to the booster shelf.
## The pack faces the node's +Z.

const GLOW_MARGIN := 0.03
const GLOW_SHADER := preload("res://shaders/pickup_glow.gdshader")

@export var pack: PackedScene
@export var shelf: BoosterShelf

var _glow: MeshInstance3D


func _ready() -> void:
	prompt = "Pick up booster pack"
	var body := MeshInstance3D.new()
	body.mesh = BoosterShelf.bake(pack, self)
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
	var finish: String = shelf.store_and_name(pack)
	enabled = false
	manager.show_dialogue(PackedStringArray(
			["A %s booster. It's in the box on the shelf now." % finish.to_lower()]))
	queue_free()

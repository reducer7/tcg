class_name ParcelBox
extends Node3D
## A Card - S - Mart parcel with a hinged lid and booster packs lying inside. It
## stands on the node, with its front towards +Z.

const SIZE := Vector3(0.24, 0.08, 0.2)
const WALL := 0.005
const LID_ANGLE := deg_to_rad(115.0)
const OFF_WHITE := Color(0.95, 0.93, 0.86)
const BrandSign := preload("res://scripts/brand_sign.gd")

## 0 is shut, 1 is wide open.
var lid_open := 0.0:
	set(value):
		lid_open = value
		if _lid:
			_lid.rotation.x = -value * LID_ANGLE

var _lid: Node3D
var _packs := Node3D.new()


func _ready() -> void:
	var cardboard := _material(Color(0.52, 0.33, 0.18))
	var tape := _material(Color(0.3, 0.17, 0.09))
	_add_part(self, Vector3(SIZE.x, WALL, SIZE.z), Vector3(0.0, WALL / 2.0, 0.0), cardboard)
	for side in [-1.0, 1.0]:
		_add_part(self, Vector3(SIZE.x, SIZE.y, WALL),
				Vector3(0.0, SIZE.y / 2.0, side * (SIZE.z - WALL) / 2.0), cardboard)
		_add_part(self, Vector3(WALL, SIZE.y, SIZE.z - WALL * 2.0),
				Vector3(side * (SIZE.x - WALL) / 2.0, SIZE.y / 2.0, 0.0), cardboard)
	add_child(_packs)
	_add_logo(self, 0.00024, Vector3(0.0, 0.03, SIZE.z / 2.0 + 0.001), 0.0)

	_lid = Node3D.new()
	_lid.position = Vector3(0.0, SIZE.y, -SIZE.z / 2.0)
	add_child(_lid)
	_add_part(_lid, Vector3(SIZE.x, WALL, SIZE.z), Vector3(0.0, WALL / 2.0, SIZE.z / 2.0), cardboard)
	for side in [-1.0, 1.0]:
		_add_part(_lid, Vector3(0.014, 0.001, SIZE.z),
				Vector3(side * 0.106, WALL + 0.0005, SIZE.z / 2.0), tape)
	_add_logo(_lid, 0.00027, Vector3(0.0, WALL + 0.0015, SIZE.z / 2.0 + 0.008), -PI / 2.0)
	lid_open = lid_open


## Lays these packs in the box, fanned out so that each can be seen.
func set_packs(packs: Array[Booster]) -> void:
	for old in _packs.get_children():
		old.free()
	for i in packs.size():
		var pack := MeshInstance3D.new()
		pack.mesh = BoosterShelf.bake(packs[i].design, self, packs[i].series)
		var offset := i - (packs.size() - 1) / 2.0
		pack.position = Vector3(offset * 0.028, WALL + 0.004 + i * 0.007, 0.0)
		pack.rotation = Vector3(-PI / 2.0, offset * -0.05, 0.0)
		# The same render layer as the box, which changes out in the hall.
		pack.layers = (get_child(0) as MeshInstance3D).layers
		_packs.add_child(pack)


## Tucks the sales slip inside the lid.
func add_slip() -> void:
	var paper := _material(Color(0.93, 0.89, 0.8))
	var ink := _material(Color(0.25, 0.2, 0.28))
	_add_part(_lid, Vector3(0.13, 0.001, 0.15), Vector3(0.0, -0.001, SIZE.z / 2.0), paper)
	for i in 9:
		_add_part(_lid, Vector3(0.05 if i % 3 == 2 else 0.1, 0.0005, 0.003),
				Vector3(0.0, -0.0018, 0.05 + i * 0.012), ink)


func _add_logo(parent: Node3D, pixel_size: float, at: Vector3, pitch: float) -> void:
	var logo: Node3D = BrandSign.new()
	logo.pixel_size = pixel_size
	logo.colour = OFF_WHITE
	logo.shaded = true
	logo.position = at
	logo.rotation.x = pitch
	parent.add_child(logo)


func _add_part(parent: Node3D, size: Vector3, centre: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = centre
	part.material_override = material
	parent.add_child(part)


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material

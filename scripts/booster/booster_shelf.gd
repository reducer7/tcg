class_name BoosterShelf
extends Node3D
## Open boxes holding the player's booster packs, one slot per finish with
## duplicates stacked behind. The packs face the node's +X, and its origin is on
## the shelf under the middle box.

const BOXES := 3
const BOX_SPACING := 0.29
const BOX_DEPTH := 0.12
const BOX_WIDTH := 0.25
const FLOOR := 0.006
const WALL := 0.004
const SLOT_OFFSET := 0.056
const PACK_HALF_HEIGHT := 0.0865
const FRONT_X := 0.035
const STACK_STEP := Vector3(-0.011, 0.009, 0.0)
const STACK_SHOWN := 8

## Slot order, from the viewer's left.
@export var finishes: Array[PackedScene] = []
@export var box_material: Material

var _packs: Array[Booster] = []
var _meshes := {}
var _instances: Array[MeshInstance3D] = []


func _ready() -> void:
	_build_boxes()


func store(pack: Booster) -> void:
	_packs.append(pack)
	_place(pack, count(pack.design) - 1)


## Takes this pack off the shelf, the rest of its stack moving up.
func remove(pack: Booster) -> void:
	var index := _packs.find(pack)
	if index < 0:
		return
	_packs.remove_at(index)
	set_packs(_packs.duplicate())


func get_packs() -> Array[Booster]:
	return _packs.duplicate()


## Puts exactly these packs on the shelf.
func set_packs(packs: Array[Booster]) -> void:
	_packs = packs
	for instance in _instances:
		instance.free()
	_instances.clear()
	var placed := {}
	for kept in _packs:
		_place(kept, placed.get(kept.design, 0))
		placed[kept.design] = placed.get(kept.design, 0) + 1


## The nearest pack under this point on the camera's screen, or null.
func pick(camera: Camera3D, point: Vector2) -> MeshInstance3D:
	var origin := camera.project_ray_origin(point)
	var direction := camera.project_ray_normal(point)
	var found: MeshInstance3D = null
	var nearest := INF
	for instance in _instances:
		# Where it rests, so that raising it under the mouse does not lose it.
		var at := global_transform * Transform3D(instance.basis, instance.get_meta("rest"))
		var inverse := at.affine_inverse()
		var hit: Variant = instance.mesh.get_aabb().intersects_ray(inverse * origin, inverse.basis * direction)
		if hit != null and origin.distance_to(at * (hit as Vector3)) < nearest:
			nearest = origin.distance_to(at * (hit as Vector3))
			found = instance
	return found


## The front pack of each stack, in the order they were first stored.
func get_front_packs() -> Array[MeshInstance3D]:
	var fronts: Array[MeshInstance3D] = []
	var seen := []
	for instance in _instances:
		var design: PackedScene = (instance.get_meta("pack") as Booster).design
		if design not in seen:
			seen.append(design)
			fronts.append(instance)
	return fronts


func _place(pack: Booster, behind: int) -> void:
	var slot := finishes.find(pack.design)
	if slot < 0:
		finishes.append(pack.design)
		slot = finishes.size() - 1

	var printed := [pack.design, pack.series]
	if not _meshes.has(printed):
		_meshes[printed] = bake(pack.design, self, pack.series)
	var instance := MeshInstance3D.new()
	instance.mesh = _meshes[printed]
	# Two slots to a box, filled from +Z, which is the viewer's left.
	var box := slot / 2 % BOXES
	var side := 1.0 if slot % 2 == 0 else -1.0
	instance.position = Vector3(FRONT_X, FLOOR + PACK_HALF_HEIGHT,
			(1 - box) * BOX_SPACING + side * SLOT_OFFSET)
	instance.position += STACK_STEP * mini(behind, STACK_SHOWN - 1)
	instance.rotation.y = PI / 2.0
	instance.set_meta("pack", pack)
	instance.set_meta("rest", instance.position)
	add_child(instance)
	_instances.append(instance)


## How many packs there are, or how many in one design.
func count(design: PackedScene = null) -> int:
	if design == null:
		return _packs.size()
	return _packs.filter(func(pack: Booster) -> bool: return pack.design == design).size()


## Merges a pack's many foil and crimp nodes into one mesh, a surface per
## material, so that a shelf full of them stays cheap to draw.
static func bake(pack: PackedScene, parent: Node, series := "") -> ArrayMesh:
	var source: Node3D = pack.instantiate()
	source.set("series", series)
	parent.add_child(source)
	var tools := {}
	for part: MeshInstance3D in source.find_children("*", "MeshInstance3D", false, false):
		# The foil and the ridges have different vertex formats, so never share.
		var key := [part.name == "FoilBody", part.material_override]
		if not tools.has(key):
			tools[key] = SurfaceTool.new()
		(tools[key] as SurfaceTool).append_from(part.mesh, 0, part.transform)
	var mesh := ArrayMesh.new()
	for key in tools:
		(tools[key] as SurfaceTool).commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, key[1])
	parent.remove_child(source)
	source.free()
	return mesh


func _build_boxes() -> void:
	for index in BOXES:
		var z := (1 - index) * BOX_SPACING
		_add_panel(Vector3(BOX_DEPTH, FLOOR, BOX_WIDTH), Vector3(0.0, FLOOR / 2.0, z))
		# A low front lip, so most of each pack shows.
		_add_panel(Vector3(WALL, 0.04, BOX_WIDTH), Vector3((BOX_DEPTH - WALL) / 2.0, 0.02, z))
		_add_panel(Vector3(WALL, 0.11, BOX_WIDTH), Vector3((WALL - BOX_DEPTH) / 2.0, 0.055, z))
		for side in [-1.0, 1.0]:
			_add_panel(Vector3(BOX_DEPTH, 0.07, WALL),
					Vector3(0.0, 0.035, z + side * (BOX_WIDTH - WALL) / 2.0))


func _add_panel(size: Vector3, center: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var panel := MeshInstance3D.new()
	panel.mesh = mesh
	panel.position = center
	panel.material_override = box_material
	add_child(panel)

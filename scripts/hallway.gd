@tool
extends Node3D
## The corridor outside the front door, running both ways to a turn. The origin is
## on the floor at the outer face of the door wall, in line with the doorway.

const WIDTH := 1.6
const HEIGHT := 2.5
## Distance from the door to where each arm turns.
const ARM := 22.0
const TURN_LENGTH := 3.5
const DOOR_WIDTH := 0.82
const DOOR_HEIGHT := 2.04
## Long surfaces are cut up, as each mesh can only be lit by a few lights.
const SECTION := 4.0
const SKIN := 0.02
const DADO := 1.0
## Its own render layer, so its lights do not shine through into the bedroom.
## Bedroom lights leave this layer out of their cull mask for the same reason.
const LAYER := 2

var _wall := _material(Color(0.6, 0.64, 0.56), 0.9)
var _dado := _material(Color(0.33, 0.42, 0.38), 0.75)
var _floor := _material(Color(0.27, 0.29, 0.27), 0.35)
var _ceiling := _material(Color(0.72, 0.74, 0.7), 0.95)
var _skirting := _material(Color(0.1, 0.11, 0.12), 0.7)
var _tube := _material(Color(0.9, 0.97, 1.0), 0.5)


func _ready() -> void:
	_tube.emission_enabled = true
	_tube.emission = Color(0.8, 0.93, 1.0)
	_tube.emission_energy_multiplier = 1.6

	var outer := ARM + WIDTH
	var turn_end := WIDTH + TURN_LENGTH
	_add_floor_and_ceiling(-outer, outer, 0.0, WIDTH)
	_add_wall_along_x(-outer, -DOOR_WIDTH / 2.0, 0.0, 1.0)
	_add_wall_along_x(DOOR_WIDTH / 2.0, outer, 0.0, 1.0)
	_add_slab(Vector3(DOOR_WIDTH, HEIGHT - DOOR_HEIGHT, SKIN),
			Vector3(0.0, (HEIGHT + DOOR_HEIGHT) / 2.0, SKIN / 2.0), _wall)
	_add_wall_along_x(-ARM, ARM, WIDTH, -1.0)

	for side in [-1.0, 1.0]:
		var middle: float = side * (ARM + WIDTH / 2.0)
		_add_floor_and_ceiling(middle - WIDTH / 2.0, middle + WIDTH / 2.0, WIDTH, turn_end)
		_add_wall_along_z(side * outer, 0.0, turn_end, -side)
		_add_wall_along_z(side * ARM, WIDTH, turn_end, side)
		_add_wall_along_x(middle - WIDTH / 2.0, middle + WIDTH / 2.0, turn_end, -1.0)
		_add_light(Vector3(middle, HEIGHT, WIDTH + TURN_LENGTH / 2.0), PI / 2.0)

	for step in range(-5, 6):
		_add_light(Vector3(step * SECTION, HEIGHT, WIDTH / 2.0), 0.0)


func _add_floor_and_ceiling(from_x: float, to_x: float, from_z: float, to_z: float) -> void:
	for span in _sections(from_x, to_x):
		var size := Vector3(span.y - span.x, 0.1, to_z - from_z)
		var centre := Vector3((span.x + span.y) / 2.0, -0.05, (from_z + to_z) / 2.0)
		_add_slab(size, centre, _floor)
		centre.y = HEIGHT + 0.05
		_add_slab(size, centre, _ceiling)


## A painted wall whose face is at z, looking towards `facing`.
func _add_wall_along_x(from_x: float, to_x: float, z: float, facing: float) -> void:
	for span in _sections(from_x, to_x):
		var length := span.y - span.x
		var centre := Vector3((span.x + span.y) / 2.0, 0.0, z)
		for band in _bands():
			_add_slab(Vector3(length, band[1], SKIN),
					centre + Vector3(0.0, band[0], facing * band[3]), band[2])


## The same, for a wall whose face is at x.
func _add_wall_along_z(x: float, from_z: float, to_z: float, facing: float) -> void:
	for span in _sections(from_z, to_z):
		var length := span.y - span.x
		var centre := Vector3(x, 0.0, (span.x + span.y) / 2.0)
		for band in _bands():
			_add_slab(Vector3(SKIN, band[1], length),
					centre + Vector3(facing * band[3], band[0], 0.0), band[2])


# [centre height, height, material, how far its middle sits out from the face]
func _bands() -> Array:
	return [
		[DADO / 2.0, DADO, _dado, SKIN / 2.0],
		[(HEIGHT + DADO) / 2.0, HEIGHT - DADO, _wall, SKIN / 2.0],
		[0.05, 0.1, _skirting, SKIN],
	]


func _sections(from: float, to: float) -> Array[Vector2]:
	var count := ceili((to - from) / SECTION)
	var spans: Array[Vector2] = []
	for index in count:
		spans.append(Vector2(lerpf(from, to, float(index) / count),
				lerpf(from, to, float(index + 1) / count)))
	return spans


func _add_light(ceiling_point: Vector3, yaw: float) -> void:
	var fitting := _add_slab(Vector3(1.2, 0.04, 0.22), ceiling_point - Vector3(0.0, 0.02, 0.0), _tube)
	fitting.rotation.y = yaw
	var light := OmniLight3D.new()
	light.position = ceiling_point - Vector3(0.0, 0.25, 0.0)
	light.light_color = Color(0.82, 0.94, 1.0)
	light.light_energy = 1.3
	light.omni_range = 4.0
	light.light_cull_mask = LAYER
	add_child(light)


func _add_slab(size: Vector3, centre: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var slab := MeshInstance3D.new()
	slab.mesh = mesh
	slab.position = centre
	slab.material_override = material
	slab.layers = LAYER
	# No owner is set, so nothing built here is saved into the scene file.
	add_child(slab)
	return slab


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	# The bedroom's purple ambient light has no place out here.
	material.disable_ambient_light = true
	return material

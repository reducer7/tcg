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
## Tubes that flicker, counted in sections from the door; positive is to the left.
const FLICKERING := [2, 4, -3]
const STENCIL := preload("res://assets/fonts/AllertaStencil-Regular.ttf")
const PAINT := Color(0.04, 0.045, 0.045)
const FADED_PAINT := Color(0.2, 0.215, 0.215)

var _flickers: Array[Flicker] = []

var _wall := _material(Color(0.6, 0.64, 0.56), 0.9)
var _dado := _material(Color(0.33, 0.42, 0.38), 0.75)
var _floor := _material(Color(0.27, 0.29, 0.27), 0.35)
var _ceiling := _material(Color(0.72, 0.74, 0.7), 0.95)
var _skirting := _material(Color(0.1, 0.11, 0.12), 0.7)
var _tube := _material(Color(0.9, 0.97, 1.0), 0.5)
var _paint := _material(PAINT, 0.9)
var _sign_green := _glow(Color(0.0, 0.5, 0.24))
var _sign_white := _glow(Color(0.92, 1.0, 0.94))


class Flicker:
	var tube: StandardMaterial3D
	var light: OmniLight3D
	var wait := randf_range(0.5, 2.0)
	var blinks := 0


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
		var light := _add_light(Vector3(step * SECTION, HEIGHT, WIDTH / 2.0), 0.0)
		if step in FLICKERING:
			_add_flicker(light)

	_add_signs()
	set_process(not Engine.is_editor_hint())


## A failing tube stays lit for a while, then stutters a few times.
func _process(delta: float) -> void:
	for flicker in _flickers:
		flicker.wait -= delta
		if flicker.wait > 0.0:
			continue
		if flicker.blinks == 0:
			flicker.blinks = 2 * randi_range(2, 4)
		flicker.blinks -= 1
		var lit := flicker.blinks % 2 == 0
		flicker.light.light_energy = 1.3 if lit else 0.15
		flicker.tube.emission_energy_multiplier = 1.6 if lit else 0.1
		flicker.wait = randf_range(0.03, 0.14) if flicker.blinks > 0 else randf_range(0.6, 3.5)


func _add_flicker(light: OmniLight3D) -> void:
	var fitting: MeshInstance3D = get_child(light.get_index() - 1)
	var flicker := Flicker.new()
	flicker.light = light
	flicker.tube = _tube.duplicate()
	fitting.material_override = flicker.tube
	_flickers.append(flicker)


## Seen from the doorway, +X is to the left and the far wall faces back at -Z.
func _add_signs() -> void:
	var wall := WIDTH - SKIN - 0.003

	_add_stencil("LG", Vector3(4.2, 1.5, wall), 0.0068)

	# The middle part of each word is painted a little greyer. Read down, they
	# say something else.
	var rows := [["KITC", "HE", "N", 1.65], ["", "L", "OBBY", 1.4], ["FACI", "L", "ITIES", 1.15]]
	for row in rows:
		_add_directions(row.slice(0, 3), Vector3(0.6, row[3], wall))

	for y in [1.65, 1.4]:
		_add_slab(Vector3(0.15, 0.035, 0.004), Vector3(-0.41, y, wall), _paint)
		_add_arrow_head(Vector3(-0.55, y, wall)).rotation.z = PI / 2.0

	# Right, then up.
	_add_slab(Vector3(0.228, 0.035, 0.004), Vector3(-0.449, 1.11, wall), _paint)
	_add_slab(Vector3(0.035, 0.0625, 0.004), Vector3(-0.545, 1.13375, wall), _paint)
	_add_arrow_head(Vector3(-0.545, 1.225, wall))

	# Toward the far wall, so the door frame does not hide it.
	_add_exit_sign(Vector3(5.6, 2.2, 1.1))


## A word reading from `at`, in three parts of which the second is greyer.
func _add_directions(parts: Array, at: Vector3) -> void:
	var pixel_size := 0.0013
	var before := ""
	for i in parts.size():
		var advance := STENCIL.get_string_size(before, HORIZONTAL_ALIGNMENT_LEFT, -1, 128).x
		var label := _add_stencil(parts[i], at + Vector3(-advance * pixel_size, 0.0, 0.0), pixel_size)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		if i == 1:
			label.modulate = FADED_PAINT
		before += parts[i]


## Points up until it is turned.
func _add_arrow_head(at: Vector3) -> MeshInstance3D:
	var head := PrismMesh.new()
	head.size = Vector3(0.11, 0.1, 0.004)
	return _add_mesh(head, at, _paint)


func _add_stencil(text: String, at: Vector3, pixel_size: float) -> Label3D:
	var label := _add_text(self, text, at, pixel_size, PAINT)
	label.font = STENCIL
	label.shaded = true
	label.rotation.y = PI
	return label


## Hangs across the corridor, readable from both directions.
func _add_exit_sign(at: Vector3) -> void:
	_add_slab(Vector3(0.05, 0.26, 0.64), at, _sign_green)
	for side in [-1.0, 1.0]:
		_add_slab(Vector3(0.012, HEIGHT - at.y - 0.13, 0.012),
				Vector3(at.x, (HEIGHT + at.y + 0.13) / 2.0, at.z + side * 0.24), _skirting)

		var face := Node3D.new()
		face.position = at + Vector3(side * 0.027, 0.0, 0.0)
		face.rotation.y = side * PI / 2.0
		add_child(face)
		_add_text(face, "EXIT", Vector3(0.09, 0.0, 0.002), 0.0015, _sign_white.albedo_color)
		_add_running_man(face, Vector2(-0.2, 0.0))


func _add_running_man(face: Node3D, centre: Vector2) -> void:
	var head := SphereMesh.new()
	head.radius = 0.024
	head.height = 0.048
	var ball := _add_mesh(head, Vector3(centre.x + 0.035, centre.y + 0.075, 0.0), _sign_white, face)
	ball.scale.z = 0.1

	# Torso, two arms and two legs, each a chain of points.
	var limbs := [
		[Vector2(0.015, 0.045), Vector2(-0.015, -0.015)],
		[Vector2(0.01, 0.04), Vector2(-0.035, 0.035), Vector2(-0.055, 0.0)],
		[Vector2(0.01, 0.04), Vector2(0.04, 0.01), Vector2(0.07, 0.02)],
		[Vector2(-0.015, -0.015), Vector2(0.03, -0.045), Vector2(0.025, -0.095)],
		[Vector2(-0.015, -0.015), Vector2(-0.035, -0.06), Vector2(-0.08, -0.075)],
	]
	for index in limbs.size():
		var points: Array = limbs[index]
		for i in points.size() - 1:
			var line: Vector2 = points[i + 1] - points[i]
			var middle: Vector2 = centre + (points[i] + points[i + 1]) / 2.0
			var thickness := 0.038 if index == 0 else 0.022
			var stroke := _add_slab(Vector3(line.length() + thickness / 2.0, thickness, 0.003),
					Vector3(middle.x, middle.y, 0.0), _sign_white, face)
			stroke.rotation.z = line.angle()


func _add_text(parent: Node3D, text: String, at: Vector3, pixel_size: float,
		color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.position = at
	label.pixel_size = pixel_size
	label.font_size = 128
	label.outline_size = 0
	label.modulate = color
	label.double_sided = false
	label.layers = LAYER
	parent.add_child(label)
	return label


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


func _add_light(ceiling_point: Vector3, yaw: float) -> OmniLight3D:
	var fitting := _add_slab(Vector3(1.2, 0.04, 0.22), ceiling_point - Vector3(0.0, 0.02, 0.0), _tube)
	fitting.rotation.y = yaw
	var light := OmniLight3D.new()
	light.position = ceiling_point - Vector3(0.0, 0.25, 0.0)
	light.light_color = Color(0.82, 0.94, 1.0)
	light.light_energy = 1.3
	light.omni_range = 4.0
	light.light_cull_mask = LAYER
	add_child(light)
	return light


func _add_slab(size: Vector3, centre: Vector3, material: Material,
		parent: Node3D = self) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add_mesh(mesh, centre, material, parent)


func _add_mesh(mesh: Mesh, centre: Vector3, material: Material,
		parent: Node3D = self) -> MeshInstance3D:
	var slab := MeshInstance3D.new()
	slab.mesh = mesh
	slab.position = centre
	slab.material_override = material
	slab.layers = LAYER
	# No owner is set, so nothing built here is saved into the scene file.
	parent.add_child(slab)
	return slab


func _glow(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	# The bedroom's purple ambient light has no place out here.
	material.disable_ambient_light = true
	return material

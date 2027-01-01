@tool
extends Node3D

# Marks the children this script creates, so a rebuild never touches any others.
const GENERATED_META := &"booster_pack_generated"
const PRINT_LIGHT := Color("f5e6d3")
const PRINT_DARK := Color("09040e")
## Height of the middle of each line of print, as a fraction of the pack's.
const PRINT_AT := 0.25
## Print wider than this fraction of the foil body is shrunk to fit.
const PRINT_WIDTH := 0.8
## How far the print sits above the foil, to stay clear of its curve.
const PRINT_LIFT := 0.0003
const PRINT_MAX_EDGE := 0.004

## Shown to the player. Each finish scene sets its own.
@export var finish_name := "Blank"
## Printed on the wrapper along with the finish. Empty prints the finish alone.
@export var series := "":
	set(value):
		series = value
		_queue_rebuild()
@export var pack_width := 0.097:
	set(value):
		pack_width = value
		_queue_rebuild()
@export var pack_height := 0.173:
	set(value):
		pack_height = value
		_queue_rebuild()
## Overall depth, reached by the middle belly.
@export var pack_thickness := 0.006:
	set(value):
		pack_thickness = value
		_queue_rebuild()
@export var shoulder_thickness := 0.003:
	set(value):
		shoulder_thickness = value
		_queue_rebuild()
@export var belly_plateau_half_length := 0.015:
	set(value):
		belly_plateau_half_length = value
		_queue_rebuild()
@export var belly_half_length := 0.048:
	set(value):
		belly_half_length = value
		_queue_rebuild()
@export var body_width := 0.093:
	set(value):
		body_width = value
		_queue_rebuild()
@export var seal_height := 0.0115:
	set(value):
		seal_height = value
		_queue_rebuild()
@export var flare_height := 0.015:
	set(value):
		flare_height = value
		_queue_rebuild()
@export_range(4, 32, 1) var column_segments := 12:
	set(value):
		column_segments = value
		_queue_rebuild()
@export_range(6, 32, 1) var body_row_segments := 12:
	set(value):
		body_row_segments = value
		_queue_rebuild()
@export var face_bulge := 0.00015:
	set(value):
		face_bulge = value
		_queue_rebuild()
@export var seal_puff_depth := 0.00065:
	set(value):
		seal_puff_depth = value
		_queue_rebuild()
@export var seal_puff_width := 0.005:
	set(value):
		seal_puff_width = value
		_queue_rebuild()
@export var seal_puff_offset := 0.005:
	set(value):
		seal_puff_offset = value
		_queue_rebuild()
## How much thinner the sealed tips are than the flat foil.
@export_range(0.0, 0.5) var end_taper := 0.15:
	set(value):
		end_taper = value
		_queue_rebuild()
@export var ridge_relief := 0.0001:
	set(value):
		ridge_relief = value
		_queue_rebuild()
@export_range(2, 64, 1) var ridge_count := 49:
	set(value):
		ridge_count = value
		_queue_rebuild()
@export var first_ridge_x := -0.045:
	set(value):
		first_ridge_x = value
		_queue_rebuild()
@export var ridge_spacing := 0.001875:
	set(value):
		ridge_spacing = value
		_queue_rebuild()
@export var ridge_width := 0.000225:
	set(value):
		ridge_width = value
		_queue_rebuild()
@export var ridge_height := 0.0105:
	set(value):
		ridge_height = value
		_queue_rebuild()
@export var body_material: Material:
	set(value):
		body_material = value
		_queue_rebuild()
@export var bright_material: Material:
	set(value):
		bright_material = value
		_queue_rebuild()
@export var shadow_material: Material:
	set(value):
		shadow_material = value
		_queue_rebuild()

var _rebuild_queued := false


func _ready() -> void:
	_rebuild()


func _queue_rebuild() -> void:
	# Values loaded with the scene arrive before _ready, which builds them itself.
	if not is_node_ready() or _rebuild_queued:
		return
	_rebuild_queued = true
	_rebuild.call_deferred()


func _rebuild() -> void:
	_rebuild_queued = false
	for child in get_children():
		if child.has_meta(GENERATED_META):
			# Removed immediately so the replacements can reuse the names.
			remove_child(child)
			child.queue_free()

	var body := MeshInstance3D.new()
	body.name = "FoilBody"
	body.mesh = _build_body_mesh()
	body.material_override = body_material
	_add_generated(body)

	var seal_center_y := pack_height * 0.5 - seal_height * 0.5
	_add_ridges("TopCrimp", seal_center_y, bright_material, shadow_material,
			_build_ridge_mesh(seal_center_y))
	_add_ridges("BottomCrimp", -seal_center_y, bright_material, shadow_material,
			_build_ridge_mesh(-seal_center_y))
	if finish_name != "Blank":
		_add_print()


## The finish above the middle and the series below it, leaving room for artwork.
func _add_print() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_print_line(surface, finish_name.to_upper().replace(" ", "\n"), 0.0002, pack_height * PRINT_AT)
	if not series.is_empty():
		_print_line(surface, "SERIES " + series, 0.00017, -pack_height * PRINT_AT)

	var material := StandardMaterial3D.new()
	material.albedo_color = PRINT_DARK if _foil_colour().get_luminance() > 0.4 else PRINT_LIGHT
	material.roughness = 0.5
	var print_mesh := MeshInstance3D.new()
	print_mesh.name = "Print"
	print_mesh.mesh = surface.commit()
	print_mesh.material_override = material
	_add_generated(print_mesh)


func _foil_colour() -> Color:
	if body_material is BaseMaterial3D:
		return body_material.albedo_color
	var shaded := body_material as ShaderMaterial
	var colour: Variant = shaded.get_shader_parameter("base_color") if shaded else null
	return colour if colour is Color else Color.BLACK


func _print_line(surface: SurfaceTool, text: String, pixel_size: float, y: float) -> void:
	var source := TextMesh.new()
	source.text = text
	source.font_size = 64
	source.pixel_size = pixel_size
	source.depth = 0.0
	var arrays := source.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var fit := minf(1.0, body_width * PRINT_WIDTH / source.get_aabb().size.x)
	var at := Vector3(0.0, y, 0.0)
	for i in range(0, indices.size(), 3):
		_add_print_triangle(surface, vertices[indices[i]] * fit + at,
				vertices[indices[i + 1]] * fit + at, vertices[indices[i + 2]] * fit + at)


## Splits a triangle until it is small enough to follow the foil, then lays it on.
func _add_print_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var longest := maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a)))
	if longest > PRINT_MAX_EDGE:
		if longest == a.distance_to(b):
			_add_print_triangle(surface, a, (a + b) / 2.0, c)
			_add_print_triangle(surface, (a + b) / 2.0, b, c)
		elif longest == b.distance_to(c):
			_add_print_triangle(surface, a, b, (b + c) / 2.0)
			_add_print_triangle(surface, a, (b + c) / 2.0, c)
		else:
			_add_print_triangle(surface, a, b, (c + a) / 2.0)
			_add_print_triangle(surface, (c + a) / 2.0, b, c)
		return
	for point in [a, b, c]:
		var u := clampf(point.x / body_width + 0.5, 0.0, 1.0)
		var depth := _face_half_depth(u, point.y, point.y / pack_height + 0.5)
		surface.set_normal(Vector3.BACK)
		surface.add_vertex(Vector3(point.x, point.y, depth + PRINT_LIFT))


func _build_ridge_mesh(center_y: float) -> ArrayMesh:
	var box := BoxMesh.new()
	box.size = Vector3(ridge_width, ridge_height, shoulder_thickness)
	var arrays := box.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for index in range(vertices.size()):
		var vertex := vertices[index]
		vertex.z = signf(vertex.z) * _end_half_depth(center_y + vertex.y)
		vertices[index] = vertex
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _build_body_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(body_material)
	surface.set_smooth_group(0)
	var rows := _get_body_rows()
	var columns := column_segments + 1
	var front: Array[Vector3] = []
	var back: Array[Vector3] = []

	for row in range(rows.size()):
		var v := float(row) / float(rows.size() - 1)
		var y: float = rows[row]
		var half_width := _half_width_at_y(y)
		for column in range(columns):
			var u := float(column) / float(columns - 1)
			var x := lerpf(-half_width, half_width, u)
			var face_depth := _face_half_depth(u, y, v)
			front.append(Vector3(x, y, face_depth))
			back.append(Vector3(x, y, -face_depth))

	for row in range(rows.size() - 1):
		var v0 := float(row) / float(rows.size() - 1)
		var v1 := float(row + 1) / float(rows.size() - 1)
		for column in range(columns - 1):
			var u0 := float(column) / float(columns - 1)
			var u1 := float(column + 1) / float(columns - 1)
			var lower_left := row * columns + column
			var lower_right := lower_left + 1
			var upper_left := lower_left + columns
			var upper_right := upper_left + 1

			_add_triangle(surface, front[lower_left], Vector2(u0, v0),
					front[lower_right], Vector2(u1, v0),
					front[upper_right], Vector2(u1, v1))
			_add_triangle(surface, front[lower_left], Vector2(u0, v0),
					front[upper_right], Vector2(u1, v1),
					front[upper_left], Vector2(u0, v1))
			_add_triangle(surface, back[lower_left], Vector2(u0, v0),
					back[upper_left], Vector2(u0, v1),
					back[upper_right], Vector2(u1, v1))
			_add_triangle(surface, back[lower_left], Vector2(u0, v0),
					back[upper_right], Vector2(u1, v1),
					back[lower_right], Vector2(u1, v0))

	var perimeter: Array[int] = []
	for column in range(columns):
		perimeter.append(column)
	for row in range(1, rows.size()):
		perimeter.append(row * columns + columns - 1)
	for column in range(columns - 2, -1, -1):
		perimeter.append((rows.size() - 1) * columns + column)
	for row in range(rows.size() - 2, 0, -1):
		perimeter.append(row * columns)
	for edge in range(perimeter.size()):
		var current := perimeter[edge]
		var next := perimeter[(edge + 1) % perimeter.size()]
		var u0 := float(edge) / float(perimeter.size())
		var u1 := float(edge + 1) / float(perimeter.size())
		_add_triangle(surface, front[current], Vector2(u0, 0.0),
				back[current], Vector2(u0, 1.0),
				back[next], Vector2(u1, 1.0))
		_add_triangle(surface, front[current], Vector2(u0, 0.0),
				back[next], Vector2(u1, 1.0),
				front[next], Vector2(u1, 0.0))

	surface.index()
	surface.generate_normals()
	return surface.commit()


func _get_body_rows() -> Array[float]:
	var half_height := pack_height * 0.5
	var seal_inner_y := half_height - seal_height
	var body_edge_y := seal_inner_y - flare_height
	var rows: Array[float] = [-half_height, -seal_inner_y, -body_edge_y]
	for step in range(1, body_row_segments):
		rows.append(lerpf(-body_edge_y, body_edge_y,
				float(step) / float(body_row_segments)))
	rows.append(body_edge_y)
	rows.append(seal_inner_y)
	rows.append(half_height)
	var puff_center_y := _puff_center_y()
	rows.append(-puff_center_y)
	rows.append(puff_center_y)
	rows.sort()
	return rows


func _puff_center_y() -> float:
	return pack_height * 0.5 - seal_height - flare_height - seal_puff_offset


func _flat_half_depth() -> float:
	return shoulder_thickness * 0.5 - face_bulge - seal_puff_depth


func _end_half_depth(y: float) -> float:
	var start_y := _puff_center_y()
	var amount := clampf((absf(y) - start_y) / (pack_height * 0.5 - start_y), 0.0, 1.0)
	return lerpf(shoulder_thickness * 0.5, _flat_half_depth() * (1.0 - end_taper), amount)


func _face_half_depth(u: float, y: float, v: float) -> float:
	var base := _flat_half_depth()
	var start_y := _puff_center_y()
	if absf(y) < start_y:
		var foil := base + _face_bulge_at(u, y, v)
		var belly := base + (pack_thickness * 0.5 - base) * pow(maxf(sin(PI * u), 0.0), 0.35)
		var weight := 1.0 - smoothstep(belly_plateau_half_length, belly_half_length, absf(y))
		return lerpf(foil, belly, weight)
	# Flattens the cross-section so the whole width meets the crimp.
	var seal_inner_y := pack_height * 0.5 - seal_height
	var flatten := clampf((absf(y) - start_y) / (seal_inner_y - start_y), 0.0, 1.0)
	var across := pow(maxf(sin(PI * u), 0.0), 0.35 * (1.0 - flatten))
	return lerpf(base, _end_half_depth(y) - ridge_relief * flatten, across)


func _face_bulge_at(u: float, y: float, v: float) -> float:
	var distance_from_puff := (absf(y) - _puff_center_y()) / seal_puff_width
	var puff := seal_puff_depth * exp(-distance_from_puff * distance_from_puff)
	return face_bulge * sin(PI * u) * sin(PI * v) + puff * pow(sin(PI * u), 0.35)


func _half_width_at_y(y: float) -> float:
	var half_width := body_width * 0.5
	var body_edge_y := pack_height * 0.5 - seal_height - flare_height
	var amount := clampf((absf(y) - body_edge_y) / flare_height, 0.0, 1.0)
	return lerpf(half_width, pack_width * 0.5, amount)


func _add_triangle(
		surface: SurfaceTool,
		a: Vector3,
		uv_a: Vector2,
		b: Vector3,
		uv_b: Vector2,
		c: Vector3,
		uv_c: Vector2
) -> void:
	surface.set_uv(uv_a)
	surface.add_vertex(a)
	surface.set_uv(uv_b)
	surface.add_vertex(b)
	surface.set_uv(uv_c)
	surface.add_vertex(c)


func _add_ridges(
		node_prefix: String,
		center_y: float,
		bright: Material,
		shadow: Material,
		ridge_mesh: Mesh
) -> void:
	for index in range(ridge_count):
		var ridge := MeshInstance3D.new()
		ridge.name = "%s%02d" % [node_prefix, index]
		ridge.position = Vector3(first_ridge_x + float(index) * ridge_spacing, center_y, 0.0)
		ridge.mesh = ridge_mesh
		ridge.material_override = bright if index % 2 == 0 else shadow
		_add_generated(ridge)


# No owner is set, so generated nodes are never saved into the scene file.
func _add_generated(node: Node) -> void:
	node.set_meta(GENERATED_META, true)
	add_child(node)

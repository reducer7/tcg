extends Node3D

const CARS := [
	preload("res://assets/kaykit_city/car_hatchback.gltf"),
	preload("res://assets/kaykit_city/car_sedan.gltf"),
	preload("res://assets/kaykit_city/car_stationwagon.gltf"),
]
const PINE_TREES := [
	preload("res://assets/quaternius_nature/PineTree_1.obj"),
	preload("res://assets/quaternius_nature/PineTree_2.obj"),
	preload("res://assets/quaternius_nature/PineTree_3.obj"),
]
const BARE_TREES := [
	preload("res://assets/quaternius_nature/BirchTree_Dead_1.obj"),
	preload("res://assets/quaternius_nature/CommonTree_Dead_1.obj"),
	preload("res://assets/quaternius_nature/CommonTree_Dead_3.obj"),
]
const BUSHES := [
	preload("res://assets/quaternius_nature/Bush_1.obj"),
	preload("res://assets/quaternius_nature/Bush_2.obj"),
]
const GROUND_HEIGHT := -0.1
const SKY_ROTATION_SECONDS := 90.0 * 60.0
const SODIUM := Color(1.0, 0.55, 0.16)
# Lamp numbers in build order; 16 is in the front row, in view of the window.
const DEAD_LAMPS := [2, 12]
const FAULTY_LAMPS := [6, 10, 16]
const MOTES_PER_LAMP := 60
const DRIZZLE_ENABLED := false
# One diffuser each side of the post, tucked under the 0.25 m lamp cover.
const DIFFUSER_SIZE := Vector3(1.0, 0.06, 0.5)
const DIFFUSER_OFFSET := 0.65
const DIFFUSER_BOTTOM := 7.0 - 0.125 - DIFFUSER_SIZE.y
# Each beam leans away from the post as it widens (half extents on the ground).
const BEAM_SPREAD := Vector2(1.5, 2.2)
const BEAM_LEAN := 0.65
# The imported sedan is approximately 0.94 m long before scaling.
const CAR_MODEL_SCALE := 4.8
const BRAND_SIGN := preload("res://scripts/brand_sign.gd")
const LITTER_PALETTE := preload("res://assets/lowpoly_props/MasterMaterial1px.png")

var _batches: Dictionary = {}
var _lamp_count := 0
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	_random.seed = 72613
	_make_materials()
	_build_site()
	_build_store()
	_build_parking()
	_build_landscape()
	_build_litter()
	_finish_batches()


func _process(delta: float) -> void:
	var environment := get_world_3d().environment
	if environment:
		environment.sky_rotation.y = fposmod(environment.sky_rotation.y + TAU * delta / SKY_ROTATION_SECONDS, TAU)


func _make_materials() -> void:
	var box := BoxMesh.new()
	var rock := SphereMesh.new()
	rock.radius = 0.5
	rock.height = 1.0
	rock.radial_segments = 6
	rock.rings = 3
	_batch("Ground", box, Color(0.055, 0.15, 0.16))
	_batch("Asphalt", box, Color(0.075, 0.105, 0.15))
	_batch("Sidewalk", box, Color(0.19, 0.24, 0.28))
	_batch("Markings", box, Color(0.50, 0.65, 0.61))
	_batch("RoadLines", box, Color(0.76, 0.54, 0.27))
	_batch("StoreWalls", box, Color(0.095, 0.14, 0.22))
	_batch("StoreTrim", box, Color(0.13, 0.18, 0.27))
	_batch("StoreWindows", box, Color(0.80, 0.70, 0.38))
	_batch("LampPosts", box, Color(0.075, 0.14, 0.18))
	_batch("SignFace", box, Color(0.36, 0.17, 0.05))
	_shader_batch("LampLights", box, preload("res://shaders/lamp_head.gdshader"))
	(_batches["LampLights"]["mesh"] as PrimitiveMesh).material.render_priority = 1
	_glow_batch("LampHalos", Color(SODIUM, 0.55))
	_glow_batch("LampPools", Color(SODIUM, 0.75), 1.3)
	_batches["LampBeams"] = {"mesh": _beam_mesh(Vector2(DIFFUSER_SIZE.x, DIFFUSER_SIZE.z) * 0.5,
		BEAM_SPREAD, DIFFUSER_BOTTOM, BEAM_LEAN), "transforms": [], "custom": []}
	var mote := QuadMesh.new()
	mote.size = Vector2(0.07, 0.12)
	_shader_batch("LightMotes", mote, preload("res://shaders/light_motes.gdshader"))
	_batch("Banners", box, Color(0.34, 0.12, 0.38))
	for i in PINE_TREES.size():
		_plant_batch("Pines%d" % (i + 1), PINE_TREES[i], Color(0.035, 0.20, 0.20))
		_plant_batch("PinesFar%d" % (i + 1), PINE_TREES[i], Color(0.055, 0.24, 0.26))
	for i in BARE_TREES.size():
		_plant_batch("BareTrees%d" % (i + 1), BARE_TREES[i], Color(0.055, 0.24, 0.26),
			Color(0.14, 0.22, 0.23))
	for i in BUSHES.size():
		_plant_batch("Shrubs%d" % (i + 1), BUSHES[i], Color(0.10, 0.30, 0.25))
	_batch("Rocks", rock, Color(0.24, 0.22, 0.35))
	_batch("Water", box, Color(0.17, 0.49, 0.53))


func _batch(batch_name: String, mesh: Mesh, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	var batch_mesh := mesh.duplicate() as Mesh
	batch_mesh.material = material
	_batches[batch_name] = {"mesh": batch_mesh, "transforms": []}


func _plant_batch(batch_name: String, source: Mesh, foliage_color: Color, bark_color: Color = Color(0.09, 0.15, 0.16)) -> void:
	var mesh := source.duplicate() as Mesh
	for surface in mesh.get_surface_count():
		var source_material := source.surface_get_material(surface)
		var material := ShaderMaterial.new()
		material.shader = preload("res://shaders/exterior_tree.gdshader")
		var color := bark_color
		if source_material.resource_name == "Green":
			color = foliage_color
		material.set_shader_parameter("tree_color", color)
		mesh.surface_set_material(surface, material)
	_batches[batch_name] = {"mesh": mesh, "transforms": []}


func _glow_batch(batch_name: String, color: Color, falloff: float = 2.5) -> void:
	var mesh := QuadMesh.new()
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/street_glow.gdshader")
	material.set_shader_parameter("glow_color", color)
	material.set_shader_parameter("falloff", falloff)
	mesh.material = material
	_batches[batch_name] = {"mesh": mesh, "transforms": [], "custom": []}


func _shader_batch(batch_name: String, source: PrimitiveMesh, shader: Shader) -> void:
	var mesh := source.duplicate() as PrimitiveMesh
	var material := ShaderMaterial.new()
	material.shader = shader
	mesh.material = material
	_batches[batch_name] = {"mesh": mesh, "transforms": [], "custom": []}


func _beam_mesh(source_half: Vector2, ground_half: Vector2, height: float, lean: float) -> QuadMesh:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(2, 1)
	mesh.center_offset = Vector3(0, 0.5, 0)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/light_beam.gdshader")
	material.set_shader_parameter("source_half", source_half)
	material.set_shader_parameter("ground_half", ground_half)
	material.set_shader_parameter("beam_height", height)
	material.set_shader_parameter("lean", lean)
	mesh.material = material
	return mesh


func _lit(batch_name: String, transform: Transform3D, custom: Color = Color(0, 0, 0, 0)) -> void:
	_batches[batch_name]["transforms"].append(transform)
	_batches[batch_name]["custom"].append(custom)


func _box(batch_name: String, center: Vector3, size: Vector3, angle: float = 0.0) -> void:
	var transform := Transform3D(Basis(Vector3.UP, angle) * Basis.from_scale(size), center)
	_batches[batch_name]["transforms"].append(transform)


func _finish_batches() -> void:
	for batch_name in _batches:
		var data: Dictionary = _batches[batch_name]
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.use_custom_data = data.has("custom")
		instances.mesh = data["mesh"]
		instances.instance_count = data["transforms"].size()
		for i in instances.instance_count:
			instances.set_instance_transform(i, data["transforms"][i])
			if instances.use_custom_data:
				# Boxes added with _box() have no entry and stay steadily lit.
				var custom: Array = data["custom"]
				instances.set_instance_custom_data(i, custom[i] if i < custom.size() else Color(0, 0, 0, 0))
		var node := MultiMeshInstance3D.new()
		if batch_name == "LightMotes":
			node.visible = DRIZZLE_ENABLED
			# The shader moves motes away from their instance origins.
			node.custom_aabb = AABB(Vector3(-90, -1, -140), Vector3(180, 12, 130))
		node.name = batch_name
		if batch_name == "LampBeams":
			# The shader builds each beam well outside its flat source quad.
			node.custom_aabb = AABB(Vector3(-90, -1, -140), Vector3(180, 12, 130))
		node.multimesh = instances
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func _build_site() -> void:
	# The bedroom faces north (-Z), across the public road toward the store.
	_box("Ground", Vector3(0, GROUND_HEIGHT - 0.2, -210), Vector3(800, 0.4, 600))
	_box("Asphalt", Vector3(0, -0.04, -13), Vector3(450, 0.12, 11))
	_box("Sidewalk", Vector3(0, 0.04, -20), Vector3(260, 0.16, 3))
	_box("Sidewalk", Vector3(0, 0.04, -6.5), Vector3(260, 0.16, 2))
	for x in range(-220, 221, 8):
		_box("RoadLines", Vector3(x, 0.04, -13), Vector3(4, 0.025, 0.12))
	# Parking apron and the service loop around the entire building.
	_box("Asphalt", Vector3(0, -0.02, -52), Vector3(132, 0.14, 63))
	_box("Asphalt", Vector3(-68, -0.02, -91), Vector3(12, 0.14, 86))
	_box("Asphalt", Vector3(68, -0.02, -91), Vector3(12, 0.14, 86))
	_box("Asphalt", Vector3(0, -0.02, -129), Vector3(146, 0.14, 12))
	_box("Sidewalk", Vector3(0, 0.08, -78), Vector3(116, 0.22, 3))
	for z in range(-22, -77, -2):
		_box("Markings", Vector3(0, 0.065, z), Vector3(3.2, 0.025, 0.8))


func _build_store() -> void:
	_box("StoreWalls", Vector3(0, 4, -99), Vector3(112, 8, 38))
	_box("StoreTrim", Vector3(0, 8.13, -99), Vector3(113, 0.4, 39))
	_box("StoreTrim", Vector3(0, 5.73, -79.7), Vector3(31, 3.33, 1.5))
	_box("StoreWindows", Vector3(0, 2.07, -79.45), Vector3(25, 2.8, 0.12))
	for x in range(-12, 13, 3):
		_box("StoreTrim", Vector3(x, 2.07, -79.35), Vector3(0.18, 2.87, 0.14))
	_box("StoreTrim", Vector3(0, 2.2, -79.3), Vector3(25, 0.11, 0.15))
	for x in [-48, -39, 39, 48]:
		_box("StoreWindows", Vector3(x, 1.87, -79.45), Vector3(6, 1.67, 0.12))
	for x in [-48, -42, -36]:
		_box("StoreTrim", Vector3(x, 1.53, -118.1), Vector3(4.6, 3.07, 0.15))
		_box("Markings", Vector3(x, 0.06, -122), Vector3(4.8, 0.02, 0.12))
	var sign := BRAND_SIGN.new()
	sign.name = "StoreSign"
	sign.position = Vector3(0, 5.45, -78.86)
	add_child(sign)
	_box("SignFace", Vector3(0, 6.1, -78.92), Vector3(16, 2.6, 0.04))
	_lit("LampHalos", Transform3D(Basis.from_scale(Vector3(27, 8, 1)), Vector3(0, 6.0, -78.7)))
	# One wide spill from under the sign down over the entrance.
	var spill := MeshInstance3D.new()
	spill.name = "SignSpill"
	spill.mesh = _beam_mesh(Vector2(8.0, 0.3), Vector2(16.0, 5.0), 4.5, 0.0)
	(spill.mesh as QuadMesh).material.set_shader_parameter("strength", 0.9)
	spill.position = Vector3(0, 0, -77.5)
	spill.custom_aabb = AABB(Vector3(-17, 0, -17), Vector3(34, 4.5, 34))
	spill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spill)
	var spill_motes := Transform3D(Basis.from_scale(Vector3(17, 4.5, 6)), Vector3(0, 2.25, -77.5))
	for i in 300:
		_lit("LightMotes", spill_motes, Color(0, 0, 0.65, 0))
	_lit("LampPools", Transform3D(Basis(Vector3.RIGHT, -PI / 2.0).scaled(Vector3(34, 1, 11)),
		Vector3(0, 0.21, -75)))


func _build_litter() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_texture = LITTER_PALETTE
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	# [model, x, z, yaw degrees, tipped over]
	var litter := [
		["Packaging_01", -1.5, -4.6, 25.0, false],
		["Drinks_06", -1.05, -4.35, 70.0, true],
		["Packaging_05", 0.35, -4.4, -30.0, false],
		["Straw_01", 0.75, -4.2, 55.0, false],
		["Packaging_02", 1.45, -4.9, 40.0, true],
		["DrinkLid_01", -0.35, -5.1, 0.0, false],
		["Drinks_06", 1.0, -6.0, 0.0, false],
		["Packaging_06", -0.7, -6.3, 15.0, false],
		["Packet_01", 0.15, -6.8, -65.0, true],
		["Drinks_06", -2.3, -7.0, 110.0, true],
		["Packaging_05", 2.2, -6.7, 100.0, false],
	]
	for item in litter:
		var model: Node3D = load("res://assets/lowpoly_props/Mesh_%s.fbx" % item[0]).instantiate()
		var tilt := Basis(Vector3.BACK, PI / 2.0) if item[4] else Basis.IDENTITY
		model.basis = Basis(Vector3.UP, deg_to_rad(item[3])) * tilt
		add_child(model)
		var bounds := AABB()
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = material
			var part: AABB = mesh.global_transform * mesh.mesh.get_aabb()
			bounds = part if bounds.size == Vector3.ZERO else bounds.merge(part)
		# Rest the lowest point on the footpath or the verge behind it.
		var ground := 0.12 if item[2] < -5.5 else GROUND_HEIGHT
		model.position = Vector3(item[1], ground - bounds.position.y, item[2])


func _build_parking() -> void:
	for side in [-1, 1]:
		for lane in range(3):
			var x: float = side * (9.0 + lane * 17.0)
			_box("Markings", Vector3(x, 0.065, -50.25), Vector3(0.10, 0.025, 42.5))
			for spot in 18:
				var z := -29.0 - spot * 2.5
				_box("Markings", Vector3(x, 0.065, z), Vector3(11, 0.025, 0.10))
				if spot < 17:
					for bay in [-1, 1]:
						if _random.randf() < 0.12:
							var car: Node3D = CARS[_random.randi_range(0, CARS.size() - 1)].instantiate()
							car.position = Vector3(x + bay * 2.75 + _random.randf_range(-0.2, 0.2), 0.35, z - 1.25)
							car.rotation.y = PI / 2.0
							car.scale = Vector3.ONE * CAR_MODEL_SCALE
							add_child(car)
			_island(Vector3(x, 0.0, -73), 12.5)
			_island(Vector3(x, 0.0, -24), 12.5)
		for z in [-28, -49, -70, -108, -128]:
			_lamp(Vector3(side * 62, 0, z))
	for x in [-43, -9, 25, 49]:
		_lamp(Vector3(x, 0, -72))
	for x in [-47, -20, 20, 47]:
		_lamp(Vector3(x, 0, -26))


func _island(center: Vector3, width: float) -> void:
	_box("Sidewalk", center + Vector3(0, 0.13, 0), Vector3(width, 0.26, 3))
	_box("Ground", center + Vector3(0, 0.28, 0), Vector3(width - 0.5, 0.12, 2.5))
	for i in 3:
		var bush: Mesh = BUSHES[i % BUSHES.size()]
		var bounds := bush.get_aabb()
		var scale_factor := minf(1.2 / bounds.size.y, minf(2.4 / bounds.size.x, 2.1 / bounds.size.z))
		var base := center + Vector3((i - 1) * 0.32 * width, 0.34, 0)
		var offset := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * scale_factor
		_box("Shrubs%d" % (i % BUSHES.size() + 1), base - offset, Vector3.ONE * scale_factor)


func _lamp(pos: Vector3) -> void:
	_box("LampPosts", pos + Vector3(0, 3.5, 0), Vector3(0.25, 7, 0.25))
	_box("LampPosts", pos + Vector3(0, 7, 0), Vector3(2.4, 0.25, 0.6))
	_box("Banners", pos + Vector3(0.85, 5.4, 0), Vector3(1.3, 2, 0.08))
	var state := 0.0
	if _lamp_count in DEAD_LAMPS:
		state = 1.0
	elif _lamp_count in FAULTY_LAMPS:
		state = 0.5
	var custom := Color(state, fposmod(_lamp_count * 0.618, 1.0), 0.25, 0)
	_lamp_count += 1
	_lit("LampPools", Transform3D(Basis(Vector3.RIGHT, -PI / 2.0).scaled(Vector3(9, 1, 9)),
		pos + Vector3(0, 0.16, 0)), custom)
	for side in [-1, 1]:
		var diffuser := pos + Vector3(side * DIFFUSER_OFFSET, DIFFUSER_BOTTOM + DIFFUSER_SIZE.y * 0.5, 0)
		_lit("LampLights", Transform3D(Basis.from_scale(DIFFUSER_SIZE), diffuser), custom)
		var facing := Basis(Vector3.UP, 0.0 if side > 0 else PI)
		_lit("LampBeams", Transform3D(facing,
			pos + Vector3(side * DIFFUSER_OFFSET, 0, 0)), custom)
		var motes := Transform3D(Basis.from_scale(Vector3(BEAM_SPREAD.x, DIFFUSER_BOTTOM, BEAM_SPREAD.y)),
			pos + Vector3(side * (DIFFUSER_OFFSET + BEAM_LEAN * 0.5), DIFFUSER_BOTTOM * 0.5, 0))
		for i in MOTES_PER_LAMP / 2:
			_lit("LightMotes", motes, custom)


func _build_landscape() -> void:
	# Beside the house, left of the bedroom window and clear of its wall.
	var house_bush := MeshInstance3D.new()
	house_bush.name = "HouseBush"
	house_bush.mesh = _batches["Shrubs1"]["mesh"]
	var bush_bounds := house_bush.mesh.get_aabb()
	var bush_scale := 1.2 / bush_bounds.size.y
	var bush_base := Vector3(bush_bounds.get_center().x, bush_bounds.position.y, bush_bounds.get_center().z)
	var bush_position := Vector3(-2.1, GROUND_HEIGHT, -3.05 - bush_bounds.size.z * bush_scale * 0.5)
	house_bush.transform = Transform3D(Basis.from_scale(Vector3.ONE * bush_scale), bush_position - bush_base * bush_scale)
	add_child(house_bush)
	# Forest wraps around the site; the central clearing stays open for the loop road.
	for i in 1800:
		var x := _random.randf_range(-350, 350)
		var z := _random.randf_range(-390, -25)
		if absf(x) < 80 and z > -145:
			continue
		if x > -145 and x < -105 and z < -145:
			continue
		var height := _random.randf_range(8.0, 12.0)
		var variant := i % PINE_TREES.size()
		var tree: Mesh = PINE_TREES[variant]
		var bounds := tree.get_aabb()
		var scale_factor := height / bounds.size.y
		var batch_name := ("PinesFar" if z < -210 else "Pines") + str(variant + 1)
		_box(batch_name, Vector3(x, GROUND_HEIGHT - bounds.position.y * scale_factor, z),
			Vector3.ONE * scale_factor, float(i % 12) * TAU / 12.0)
	for i in 80:
		var x := _random.randf_range(-300, 300)
		var z := _random.randf_range(-370, -140)
		var size := _random.randf_range(2.0, 6.0)
		_box("Rocks", Vector3(x, size * 0.25, z), Vector3(size, size * 0.55, size * 0.8))
	# A winding stream along the west side of the complex.
	for i in 65:
		var z := -60.0 - i * 5.0
		var x := -125.0 + sin(i * 0.18) * 13.0
		var next_x := -125.0 + sin((i + 1) * 0.18) * 13.0
		var delta := Vector2(next_x - x, -5.0)
		_box("Water", Vector3((x + next_x) * 0.5, -0.06, z - 2.5),
			Vector3(6, 0.1, delta.length() + 0.5), atan2(delta.x, delta.y))
	# Bare trees grow among the pines behind the store.
	for i in 240:
		var x := _random.randf_range(-300, 300)
		var z := _random.randf_range(-185, -140)
		if x > -145 and x < -105:
			continue
		var tree: Mesh = BARE_TREES[i % BARE_TREES.size()]
		var bounds := tree.get_aabb()
		var scale_factor := _random.randf_range(8.0, 12.0) / bounds.size.y
		_box("BareTrees%d" % (i % BARE_TREES.size() + 1),
			Vector3(x, GROUND_HEIGHT - bounds.position.y * scale_factor, z),
			Vector3.ONE * scale_factor, float(i % 12) * TAU / 12.0)

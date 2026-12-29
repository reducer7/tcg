extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var bedroom: Node3D = load("res://scenes/bedroom.tscn").instantiate()
	root.add_child(bedroom)
	await process_frame
	var exterior: Node3D = bedroom.get_node("WindowView")
	var environment: Environment = bedroom.get_node("WorldEnvironment").environment
	if environment.background_mode != Environment.BG_SKY or environment.sky == null:
		_fail("The exterior sky is missing")
		return
	var sky_material := environment.sky.sky_material as ShaderMaterial
	if sky_material == null or sky_material.get_shader_parameter("panorama") != load("res://assets/BeforetheStorm/before_the_storm_4k.png"):
		_fail("The exterior sky must use the Before the Storm panorama")
		return
	if environment.ambient_light_source != Environment.AMBIENT_SOURCE_COLOR or not exterior.has_node("ExteriorFog"):
		_fail("The bedroom lighting or exterior fog has changed")
		return
	var scale_error := _exterior_scale_error(exterior)
	if not scale_error.is_empty():
		_fail(scale_error)
		return
	var requirements := {
		"Asphalt": 5,
		"Markings": 40,
		"StoreWindows": 5,
		"LampPosts": 20,
		"Water": 65,
	}
	for node_name in requirements:
		var batch := exterior.get_node_or_null(node_name) as MultiMeshInstance3D
		if batch == null or batch.multimesh.instance_count < requirements[node_name]:
			_fail("Missing or incomplete exterior batch: " + node_name)
			return
	for prefix in ["Pines", "PinesFar"]:
		var tree_count := 0
		for i in range(1, 4):
			var batch := exterior.get_node_or_null(prefix + str(i)) as MultiMeshInstance3D
			var source: Mesh = load("res://assets/quaternius_nature/PineTree_%d.obj" % i)
			if batch == null or batch.multimesh.mesh.get_surface_count() != source.get_surface_count():
				_fail("Missing Quaternius tree variant: " + prefix + str(i))
				return
			for surface in source.get_surface_count():
				if batch.multimesh.mesh.surface_get_array_len(surface) != source.surface_get_array_len(surface):
					_fail("Tree mesh geometry does not match the Quaternius model")
					return
			tree_count += batch.multimesh.instance_count
		if tree_count < 300:
			_fail("Not enough trees in " + prefix)
			return
	var bare_paths := [
		"res://assets/quaternius_nature/BirchTree_Dead_1.obj",
		"res://assets/quaternius_nature/CommonTree_Dead_1.obj",
		"res://assets/quaternius_nature/CommonTree_Dead_3.obj",
	]
	var bare_count := 0
	for i in bare_paths.size():
		var batch := exterior.get_node_or_null("BareTrees%d" % (i + 1)) as MultiMeshInstance3D
		var source: Mesh = load(bare_paths[i])
		if batch == null or batch.multimesh.mesh.get_surface_count() != source.get_surface_count():
			_fail("Missing Quaternius bare tree variant: %d" % (i + 1))
			return
		for surface in source.get_surface_count():
			if batch.multimesh.mesh.surface_get_array_len(surface) != source.surface_get_array_len(surface):
				_fail("Bare tree geometry does not match the Quaternius model")
				return
		bare_count += batch.multimesh.instance_count
	if bare_count < 180 or exterior.has_node("MountainsFar") or exterior.has_node("MountainsNear") or exterior.has_node("Snow"):
		_fail("The mountain ridges must be replaced with bare trees")
		return
	var shrub_count := 0
	for i in range(1, 3):
		var batch := exterior.get_node_or_null("Shrubs%d" % i) as MultiMeshInstance3D
		var source: Mesh = load("res://assets/quaternius_nature/Bush_%d.obj" % i)
		if batch == null or batch.multimesh.mesh.get_surface_count() != source.get_surface_count():
			_fail("Missing Quaternius bush variant: %d" % i)
			return
		for surface in source.get_surface_count():
			if batch.multimesh.mesh.surface_get_array_len(surface) != source.surface_get_array_len(surface):
				_fail("Shrub geometry does not match the Quaternius model")
				return
		shrub_count += batch.multimesh.instance_count
	if shrub_count != 36:
		_fail("Parking islands are missing shrubs")
		return
	if exterior.has_node("Presence"):
		_fail("The exterior must not contain the old presence")
		return
	var asphalt: MultiMeshInstance3D = exterior.get_node("Asphalt")
	var windows: MultiMeshInstance3D = exterior.get_node("StoreWindows")
	if asphalt.multimesh.mesh.material == windows.multimesh.mesh.material:
		_fail("Exterior batches must retain their own materials")
		return
	if bedroom.get_node("Player/Camera3D").far < 500.0:
		_fail("The camera clips the distant landscape")
		return
	print("Exterior site checks passed.")
	quit(0)


func _exterior_scale_error(exterior: Node3D) -> String:
	var batches: Dictionary = exterior.get("_batches")
	var ground: Dictionary = batches["Ground"]
	var ground_bounds: AABB = (exterior.global_transform * ground["transforms"][0]) * ground["mesh"].get_aabb()
	if not is_equal_approx(ground_bounds.end.y, -0.1):
		return "Exterior ground height changed"
	for prefix in ["Pines", "PinesFar", "BareTrees"]:
		for i in range(1, 4):
			var data: Dictionary = batches[prefix + str(i)]
			var mesh: Mesh = data["mesh"]
			for instance: Transform3D in data["transforms"]:
				var world: Transform3D = exterior.global_transform * instance
				var bounds: AABB = world * mesh.get_aabb()
				var scale := world.basis.get_scale()
				if bounds.size.y < 7.999 or bounds.size.y > 12.001:
					return "%s%d tree height is outside 8-12 m: %s" % [prefix, i, bounds.size.y]
				if not is_equal_approx(scale.x, scale.y) or not is_equal_approx(scale.y, scale.z):
					return "%s%d tree proportions are distorted" % [prefix, i]
				if absf(bounds.position.y - ground_bounds.end.y) > 0.001:
					return "%s%d tree is not on the terrain" % [prefix, i]
	var walls: Dictionary = batches["StoreWalls"]
	var store_bounds: AABB = (exterior.global_transform * walls["transforms"][0]) * walls["mesh"].get_aabb()
	if absf(store_bounds.size.y - 8.0) > 0.001 or absf(store_bounds.position.y) > 0.001:
		return "Store must stand 8 m tall at ground level"
	var poles: Dictionary = batches["LampPosts"]
	var tallest_pole := 0.0
	for instance: Transform3D in poles["transforms"]:
		var bounds: AABB = (exterior.global_transform * instance) * poles["mesh"].get_aabb()
		tallest_pole = maxf(tallest_pole, bounds.size.y)
	if absf(tallest_pole - 7.0) > 0.001:
		return "Streetlight poles must be 7 m tall"
	var car_count := 0
	for car in exterior.get_children():
		if not car.scene_file_path.begins_with("res://assets/kaykit_city/car_"):
			continue
		var bounds := AABB()
		var first := true
		for part in car.find_children("*", "MeshInstance3D", true, false):
			var mesh_part: MeshInstance3D = part
			var part_bounds: AABB = mesh_part.global_transform * mesh_part.mesh.get_aabb()
			bounds = part_bounds if first else bounds.merge(part_bounds)
			first = false
		if first or bounds.size.x < 3.8 or bounds.size.x > 4.6 or bounds.size.z < 1.8 or bounds.size.z > 2.2:
			return "Parked car dimensions are inconsistent with the road: %s" % bounds
		if absf(bounds.position.y - 0.05) > 0.02:
			return "Parked car is not on the asphalt"
		var in_bay := false
		for lane in [-43.0, -26.0, -9.0, 9.0, 26.0, 43.0]:
			if (bounds.position.x >= lane - 5.5 and bounds.end.x <= lane) or (bounds.position.x >= lane and bounds.end.x <= lane + 5.5):
				in_bay = true
				break
		var top: float = -29.0 - floor((-29.0 - car.position.z) / 2.5) * 2.5
		if not in_bay or bounds.end.z > top or bounds.position.z < top - 2.5:
			return "Parked car does not fit its marked bay: %s" % bounds
		car_count += 1
	if car_count == 0:
		return "No parked cars to check"
	return ""


func _fail(message: String) -> void:
	push_error(message)
	quit(1)

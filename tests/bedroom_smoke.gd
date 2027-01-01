extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var bedroom: Node3D = load("res://scenes/bedroom.tscn").instantiate()
	root.add_child(bedroom)
	current_scene = bedroom
	var player: CharacterBody3D = bedroom.get_node("Player")
	for i in 10:
		await physics_frame

	var furniture_error := _furniture_error(bedroom, player)
	if not furniture_error.is_empty():
		_fail(furniture_error)
		return

	var start := player.position
	_key(KEY_W, true)
	for i in 60:
		await physics_frame
	_key(KEY_W, false)
	if player.position.z >= start.z - 0.5:
		_fail("W did not move the player forward")
		return

	_key(KEY_W, true)
	for i in 180:
		await physics_frame
	_key(KEY_W, false)
	if player.position.y < 0.7:
		_fail("Player fell through the floor: %s" % player.position)
		return

	# [start, key, axis, expected stop, obstacle]
	var walks := [
		[Vector3(0.5, 0.875, -1.5), KEY_W, 2, -2.3, "window"],
		[Vector3(2.2, 0.875, 0.25), KEY_A, 0, 1.65, "desk"],
		[Vector3(-2.25, 0.875, 0.2), KEY_W, 2, -0.43, "bed"],
		[Vector3(-1.43, 0.875, -1.3), KEY_W, 2, -1.98, "bedside table"],
	]
	for walk in walks:
		player.position = walk[0]
		player.velocity = Vector3.ZERO
		await physics_frame
		_key(walk[1], true)
		for i in 90:
			await physics_frame
		_key(walk[1], false)
		if absf(player.position[walk[2]] - walk[3]) > 0.08:
			_fail("Player did not stop at the %s: %s" % [walk[4], player.position])
			return

	var calendar: DeskCalendar = bedroom.get_node("DeskCalendar")
	if not calendar.can_interact() or calendar.get_interaction_prompt() != "[E] Read calendar":
		_fail("The calendar cannot be inspected")
		return
	for date in [[1, "MON"], [7, "SUN"], [8, "MON"]]:
		calendar.day = date[0]
		var shown: String = "%s %s" % [calendar.get_node("Weekday").text, calendar.get_node("Number").text]
		if shown != "%s %d" % [date[1], date[0]]:
			_fail("Calendar shows %s on day %d" % [shown, date[0]])
			return
	calendar.interact(bedroom.get_node("Interaction"))
	if bedroom.get_node("Interaction").state != InteractionManager.State.INSPECTING:
		_fail("Reading the calendar did not bring it into close view")
		return

	print("Bedroom scale, movement and collision checks passed.")
	quit(0)


func _furniture_error(bedroom: Node3D, player: CharacterBody3D) -> String:
	# SCALE.md reference sizes (width, height, depth)
	var sizes := {
		"Bed": Vector3(1.0, 0.72, 2.0),
		"Desk": Vector3(1.8, 0.75, 0.65),
		"Chair": Vector3(0.787, 0.9, 0.787), # 0.6 x 0.6 turned 23 degrees
		"Door/Panel": Vector3(0.82, 2.04, 0.04),
		"Wardrobe": Vector3(0.07, 2.2, 1.8),
		"Keyboard": Vector3(0.44, 0.03, 0.14),
		"Mouse": Vector3(0.065, 0.038, 0.12),
		"PCTower": Vector3(0.22, 0.45, 0.45),
	}
	for object_name in sizes:
		var size := _bounds(bedroom.get_node(object_name)).size
		if size.distance_to(sizes[object_name]) > 0.01:
			return "%s is the wrong size: %s" % [object_name, size]
	var room_width := _bounds(bedroom.get_node("RightWall")).position.x - _bounds(bedroom.get_node("LeftWall")).end.x
	var room_depth := _bounds(bedroom.get_node("BackWall")).position.z - _bounds(bedroom.get_node("WindowBelow")).end.z
	var room := Vector3(room_width, _bounds(bedroom.get_node("Ceiling")).position.y, room_depth)
	if room.distance_to(Vector3(5.5, 2.5, 5.5)) > 0.01:
		return "Room is the wrong size: %s" % room
	if absf(player.get_node("Camera3D").global_position.y - 1.65) > 0.02:
		return "Eye level is not 1.65 m"

	var models := {"Bed": "BedCollision", "Desk": "DeskCollision", "Chair": "ChairCollision",
		"Cabinet": "CabinetCollision", "Lamp": "LampCollision"}
	for model_name in models:
		var bounds := _bounds(bedroom.get_node(model_name))
		var collision: CollisionShape3D = bedroom.get_node(models[model_name] + "/Collision")
		var box := collision.shape as BoxShape3D
		var collision_bounds: AABB = collision.global_transform * AABB(-box.size / 2.0, box.size)
		if bounds.position.distance_to(collision_bounds.position) > 0.002 or bounds.size.distance_to(collision_bounds.size) > 0.002:
			return "Collision does not match %s: %s vs %s" % [model_name, bounds, collision_bounds]
		if model_name == "Lamp" and not bounds.has_point(bedroom.get_node("LampLight").global_position):
			return "Lamp light is not aligned with the lamp"
	var probes := [
		[Vector3(-2.25, 0.4, -0.4), Vector3(-2.25, 0.4, -1), "BedCollision"],
		[Vector3(1.4, 0.45, 1.25), Vector3(0.45, 0.45, 1.25), "ChairCollision"],
		[Vector3(-1.475, 0.3, -1.9), Vector3(-1.475, 0.3, -2.5), "CabinetCollision"],
		[Vector3(-1.475, 0.75, -1.9), Vector3(-1.475, 0.75, -2.5), "LampCollision"],
	]
	for probe in probes:
		var query := PhysicsRayQueryParameters3D.create(probe[0], probe[1])
		query.exclude = [player.get_rid()]
		var hit := bedroom.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or hit["collider"] != bedroom.get_node(probe[2]):
			return "Physics probe did not hit " + probe[2]
	return ""


func _bounds(node: Node3D) -> AABB:
	var bounds := AABB()
	var first := true
	for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var part_bounds: AABB = part.global_transform * part.mesh.get_aabb()
		bounds = part_bounds if first else bounds.merge(part_bounds)
		first = false
	return bounds


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)

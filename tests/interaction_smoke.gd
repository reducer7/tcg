extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var bedroom: Node3D = load("res://scenes/bedroom.tscn").instantiate()
	root.add_child(bedroom)
	current_scene = bedroom
	var player: CharacterBody3D = bedroom.get_node("Player")
	var manager: InteractionManager = bedroom.get_node("Interaction")
	var prompt: Control = bedroom.get_node("InteractionUI/Prompt")
	var dialogue: Control = bedroom.get_node("InteractionUI/Dialogue")
	var door: Node3D = bedroom.get_node("Door")
	var door_transform := door.global_transform

	await _look(player, Vector3(2.1, 0.875, 1.2), PI)
	if not prompt.visible or prompt.get_node("Text").text != "[E] Open door":
		_fail("No prompt when looking at the door")
		return
	await _look(player, Vector3(2.1, 0.875, 1.2), 0.0)
	if prompt.visible:
		_fail("Prompt stayed after looking away")
		return
	await _look(player, Vector3(2.1, 0.875, -0.2), PI)
	if prompt.visible:
		_fail("Prompt shown beyond 2.5 m")
		return

	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	wall.add_child(shape)
	wall.position = Vector3(2.1, 1.6, 2.1)
	bedroom.add_child(wall)
	await _look(player, Vector3(2.1, 0.875, 1.2), PI)
	if prompt.visible:
		_fail("Prompt shown through a solid object")
		return
	wall.free()

	await _look(player, Vector3(2.1, 0.875, 1.2), PI)
	await _tap(KEY_E)
	if manager.state != InteractionManager.State.DIALOGUE or not dialogue.visible or prompt.visible:
		_fail("E did not open the dialogue")
		return
	if dialogue.get_node("Lines/Text").text != "Not sure I want to go out there...":
		_fail("Wrong door dialogue")
		return
	var held := player.position
	var facing := player.rotation
	_key(KEY_S, true)
	var mouse := InputEventMouseMotion.new()
	mouse.relative = Vector2(200, 0)
	Input.parse_input_event(mouse)
	for i in 30:
		await physics_frame
	_key(KEY_S, false)
	if player.position.distance_to(held) > 0.01 or not player.rotation.is_equal_approx(facing):
		_fail("Player moved or turned during dialogue")
		return

	await _tap(KEY_E)
	if manager.state != InteractionManager.State.WALKING or dialogue.visible or not prompt.visible:
		_fail("E did not dismiss the dialogue")
		return
	await _tap(KEY_E)
	await _tap(KEY_ESCAPE)
	if manager.state != InteractionManager.State.WALKING or dialogue.visible:
		_fail("Escape did not dismiss the dialogue")
		return

	manager.show_dialogue(PackedStringArray(["One", "Two"]))
	await _tap(KEY_E)
	if not dialogue.visible or dialogue.get_node("Lines/Text").text != "Two":
		_fail("Multi-line dialogue did not advance")
		return
	await _tap(KEY_E)

	_key(KEY_S, true)
	for i in 20:
		await physics_frame
	_key(KEY_S, false)
	if player.position.distance_to(held) < 0.3:
		_fail("Movement did not resume after dialogue")
		return
	if not door.global_transform.is_equal_approx(door_transform):
		_fail("The door moved")
		return

	print("Interaction checks passed.")
	quit(0)


func _look(player: CharacterBody3D, position: Vector3, yaw: float) -> void:
	player.position = position
	player.velocity = Vector3.ZERO
	player.rotation.y = yaw
	for i in 4:
		await physics_frame


func _tap(code: Key) -> void:
	_key(code, true)
	for i in 3:
		await physics_frame
	_key(code, false)
	for i in 3:
		await physics_frame


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)

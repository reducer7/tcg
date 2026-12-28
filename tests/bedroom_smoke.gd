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

	player.position = Vector3(1.5, 0.86, -1.0)
	player.velocity = Vector3.ZERO
	await physics_frame
	_key(KEY_W, true)
	for i in 180:
		await physics_frame
	_key(KEY_W, false)
	if player.position.z < -2.95 or player.position.z > -2.5:
		_fail("Player did not stop at the window: %s" % player.position)
		return

	player.position = Vector3(0, 0.86, 2.7)
	player.velocity = Vector3.ZERO
	await physics_frame
	_key(KEY_W, true)
	for i in 60:
		await physics_frame
	_key(KEY_W, false)
	if player.position.z < 2.45:
		_fail("Player walked through the relocated chair: %s" % player.position)
		return

	player.position = Vector3(2.0, 0.86, 0.7)
	player.velocity = Vector3.ZERO
	await physics_frame
	_key(KEY_A, true)
	for i in 60:
		await physics_frame
	_key(KEY_A, false)
	if player.position.x < 1.3:
		_fail("Player walked through the relocated desk: %s" % player.position)
		return

	print("Bedroom movement and collision checks passed.")
	quit(0)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)

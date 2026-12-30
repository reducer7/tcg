extends CharacterBody3D

const WALK_SPEED := 2.8
const GRAVITY := 18.0

## Turned off while an interaction has the player's attention.
var controls_enabled := true

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and controls_enabled:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and controls_enabled and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var turn := Settings.look(event.relative)
		rotate_y(-turn.x)
		camera.rotation.x = clampf(camera.rotation.x - turn.y, -1.5, 1.5)


func _physics_process(delta: float) -> void:
	# Stay put, so nothing moving nearby (the wardrobe doors) can shove the player.
	if not controls_enabled:
		velocity = Vector3.ZERO
		return
	var input := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	).normalized()
	var direction := global_basis * Vector3(input.x, 0.0, input.y)
	velocity.x = direction.x * WALK_SPEED
	velocity.z = direction.z * WALK_SPEED
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()

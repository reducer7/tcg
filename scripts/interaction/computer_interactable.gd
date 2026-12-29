class_name ComputerInteractable
extends InspectInteractable
## Sits the player at the computer and hands the mouse to its interface.

@export var interface: ComputerUI
## Unit cube scaled to the monitor's screen; the desktop grows out of it.
@export var screen: Node3D
## Walking-mode controls text, which the desktop would otherwise cover.
@export var hud: CanvasLayer

var _mouse_mode := Input.MOUSE_MODE_CAPTURED
var _manager: InteractionManager
var _open := false


func _init() -> void:
	super()
	type = Type.COMPUTER


func _ready() -> void:
	interface.stand_up_requested.connect(func() -> void: _manager.end_interaction())


func interact(manager: InteractionManager) -> void:
	_manager = manager
	manager.inspect(self)


func get_state() -> InteractionManager.State:
	return InteractionManager.State.SEATED


## The desktop shows its own hint.
func get_exit_hint() -> String:
	return ""


func arrived(camera: Camera3D) -> void:
	_open = true
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.hide()
	interface.open(camera, screen)
	_brighten_screen()


func leaving() -> float:
	if not _open:
		return 0.0
	_open = false
	Input.mouse_mode = _mouse_mode
	hud.show()
	return interface.close()


func handle_back() -> bool:
	return interface.go_back()


func _brighten_screen() -> void:
	var material: StandardMaterial3D = screen.get_node("Mesh").material_override
	var tween := create_tween()
	tween.tween_property(material, "emission_energy_multiplier", 2.0, ComputerUI.OPEN_TIME / 2.0)
	tween.tween_property(material, "emission_energy_multiplier", 1.0, ComputerUI.OPEN_TIME / 2.0)

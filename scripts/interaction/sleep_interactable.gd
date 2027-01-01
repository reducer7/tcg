class_name SleepInteractable
extends InspectInteractable
## Sits on the bed, lies back and sleeps through to the next day. Nothing
## interrupts it once it has started.

## Up and standing again, on the new day.
signal woke

const LIE_DOWN := 1.6
const ASLEEP := 1.5
const GET_UP := 1.1
## How bright the room's own lights are while the player sleeps.
const NIGHT := 0.2

## Where the head rests; inspection_target is where the player sits.
@export var lying_view: Marker3D
@export var calendar: DeskCalendar
@export var hud: CanvasLayer
@export var delivery: Delivery
## The front door, which is risky to leave open.
@export var door: DoorInteractable
## The lights inside the room, but not the glow from outside.
@export var room_lights: Array[Light3D] = []
## Its ambient light is dimmed along with them.
@export var world: WorldEnvironment

var _manager: InteractionManager
var _energies: Array[float] = []
var _ambient := 0.0


func _ready() -> void:
	for light in room_lights:
		_energies.append(light.light_energy)
	_ambient = world.environment.ambient_light_energy


func interact(manager: InteractionManager) -> void:
	var warnings := PackedStringArray()
	if delivery.has_boosters():
		warnings.append("There are boosters still in the buys box.\nThey may be stolen overnight if left out.")
	if door.is_open:
		warnings.append("The front door is open.\nIt's risky to sleep with the door open.")
	if warnings.is_empty():
		_sleep(manager)
	else:
		manager.choose({"Not yet": null, "Sleep anyway": _sleep.bind(manager)}, "\n\n".join(warnings))


func _sleep(manager: InteractionManager) -> void:
	_manager = manager
	hud.hide()
	manager.inspect(self)


func get_state() -> InteractionManager.State:
	return InteractionManager.State.SLEEPING


func get_exit_hint() -> String:
	return ""


func arrived(camera: Camera3D) -> void:
	var ui := _manager.ui
	var standing := _manager.camera_controller.player_camera
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_glide(tween, camera, inspection_target.global_transform, lying_view.global_transform, LIE_DOWN)
	# Heavy lids: they droop, fight it once, then close.
	_lids(tween, ui, 1.0, 0.3, 0.7)
	_lids(tween, ui, 0.3, 0.6, 0.4)
	# That was the first blink, so the lights go down as the eyes close.
	_lids(tween, ui, 0.6, 0.0, 0.9)
	tween.parallel().tween_method(_set_room_light, 1.0, NIGHT, 0.5)
	tween.tween_callback(delivery.overnight)
	tween.tween_interval(ASLEEP)
	_lids(tween, ui, 0.0, 0.5, 0.6)
	_lids(tween, ui, 0.5, 0.15, 0.3)
	tween.parallel().tween_method(_set_room_light, NIGHT, 1.0, 0.8)
	_lids(tween, ui, 0.15, 1.0, 0.8)
	_glide(tween, camera, lying_view.global_transform, inspection_target.global_transform, GET_UP)
	_glide(tween, camera, inspection_target.global_transform, standing.global_transform, GET_UP)
	tween.tween_callback(_manager.end_interaction)


func left() -> void:
	# The HUD returns first, for the day announcement to put away and restore.
	hud.show()
	_start_new_day()


## The night passes at once, without getting into bed.
func skip_night() -> void:
	delivery.overnight()
	_start_new_day()


func _start_new_day() -> void:
	calendar.day += 1
	woke.emit()


func _set_room_light(level: float) -> void:
	for i in room_lights.size():
		room_lights[i].light_energy = _energies[i] * level
	world.environment.ambient_light_energy = _ambient * level


func _glide(tween: Tween, camera: Camera3D, from: Transform3D, to: Transform3D, duration: float) -> void:
	tween.tween_method(func(weight: float) -> void:
		camera.global_transform = from.interpolate_with(to, weight),
		0.0, 1.0, duration)


func _lids(tween: Tween, ui: InteractionUI, from: float, to: float, duration: float) -> void:
	tween.tween_method(ui.set_lids, from, to, duration)

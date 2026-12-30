class_name BoosterShelfInteractable
extends InspectInteractable
## A close-up of the booster shelf, where each pack can be clicked to take it out,
## then put back or opened.

## How far the pack under the mouse is raised.
const RAISE := Vector3(0.012, 0.02, 0.0)

@export var shelf: BoosterShelf
@export var viewer: BoosterViewer
## Walking-mode controls text, which the viewer's would otherwise run into.
@export var hud: CanvasLayer

var _camera: Camera3D
var _mouse_mode := Input.MOUSE_MODE_CAPTURED
var _hovered: MeshInstance3D
## The pack taken out to look at.
var _taken: MeshInstance3D


func _ready() -> void:
	set_process(false)
	set_process_unhandled_input(false)


func get_state() -> InteractionManager.State:
	return InteractionManager.State.BROWSING


func get_exit_hint() -> String:
	return "Click a pack to take it out    |    [E] Back"


func arrived(camera: Camera3D) -> void:
	_camera = camera
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.hide()
	viewer.chosen.connect(_on_chosen)
	viewer.open_requested.connect(_unpack)
	set_process(true)
	set_process_unhandled_input(true)


func handle_back() -> bool:
	if not viewer.visible:
		return false
	_put_back()
	return true


func leaving() -> float:
	if not is_processing():
		return 0.0
	set_process(false)
	set_process_unhandled_input(false)
	_hover(null)
	viewer.chosen.disconnect(_on_chosen)
	viewer.open_requested.disconnect(_unpack)
	Input.mouse_mode = _mouse_mode
	hud.show()
	return 0.0


func take_out(pack: MeshInstance3D) -> void:
	if viewer.visible:
		return
	_hover(null)
	_taken = pack
	var at := _camera.unproject_position(pack.global_position)
	pack.hide()
	viewer.open_pack(pack.get_meta("pack"), Rect2(at - Vector2(40, 70), Vector2(80, 140)), "", true)


func _process(_delta: float) -> void:
	var busy := viewer.visible or viewer.opener.is_running()
	_hover(null if busy else shelf.pick(_camera, get_viewport().get_mouse_position()))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pack := shelf.pick(_camera, event.position)
		if pack:
			take_out(pack)


func _hover(pack: MeshInstance3D) -> void:
	if pack == _hovered:
		return
	if is_instance_valid(_hovered):
		_hovered.position = _hovered.get_meta("rest")
	_hovered = pack
	if pack:
		pack.position = pack.get_meta("rest") + RAISE
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if pack else Input.CURSOR_ARROW)


## The only choice for a pack already owned is to put it back.
func _on_chosen(_keep: bool) -> void:
	_put_back()


func _put_back() -> void:
	if not viewer.is_open():
		return
	var pack := _taken
	viewer.close().tween_callback(func() -> void:
		if is_instance_valid(pack):
			pack.show())


func _unpack(order: PackOpener.Order) -> void:
	shelf.remove(_taken.get_meta("pack"))
	await viewer.unpack(order)

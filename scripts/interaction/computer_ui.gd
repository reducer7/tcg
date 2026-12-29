class_name ComputerUI
extends CanvasLayer
## Placeholder desktop, drawn over the monitor while the player is seated.

@onready var _desktop: Control = $Desktop
@onready var _apps: Control = $Desktop/Lines/Apps
@onready var _status: Label = $Desktop/Lines/Status

var _camera: Camera3D
var _screen: Node3D


func _ready() -> void:
	for app: Button in _apps.get_children():
		app.pressed.connect(func() -> void: _status.text = "%s is not available yet." % app.text)
	close()


func open(camera: Camera3D, screen: Node3D) -> void:
	_camera = camera
	_screen = screen
	_status.text = "Choose an app."
	_fit()
	show()
	set_process(true)


func close() -> void:
	hide()
	set_process(false)


# Refitted every frame so that resizing the window keeps it on the monitor.
func _process(_delta: float) -> void:
	_fit()


func _fit() -> void:
	var top_left := _camera.unproject_position(_screen.global_transform * Vector3(-0.5, 0.5, 0.5))
	var bottom_right := _camera.unproject_position(_screen.global_transform * Vector3(0.5, -0.5, 0.5))
	_desktop.position = top_left
	_desktop.scale = (bottom_right - top_left) / _desktop.size

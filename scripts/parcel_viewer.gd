class_name ParcelViewer
extends CanvasLayer
## Brings a parcel up from where it lies, to be dropped or opened.

signal chosen(open: bool)

const FOV := 30.0
const DISTANCE := 0.75
const MOVE_TIME := 0.6
const LID_TIME := 0.7
const DESTROY_TIME := 0.5
## How the parcel is turned to the player, showing its lid.
const TURN := Vector3(0.75, 0.22, 0.0)
const REST := Vector3(0.0, -0.06, 0.0)

## The sales slip, read over the opened parcel.
var slip := PackingSlip.new()

var _view: SubViewport
var _camera: Camera3D
var _box: ParcelBox
var _tween: Tween
## 0 is where the parcel lies in the room, 1 is held up.
var _progress := 0.0
var _start := Vector3.ZERO
var _start_scale := 1.0

@onready var _root: Control = $Root
@onready var _dim: ColorRect = $Root/Dim
@onready var _picture: TextureRect = $Root/Picture
@onready var _title: Label = $Root/Title
@onready var _hint: Label = $Root/Hint
@onready var _buttons: HBoxContainer = $Root/Buttons


func _ready() -> void:
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)

	var environment := Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.9, 0.87, 0.82)
	environment.ambient_light_energy = 0.7
	var world := WorldEnvironment.new()
	world.environment = environment
	_view.add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(-0.8, -0.5, 0.0)
	light.light_energy = 0.8
	_view.add_child(light)
	_camera = Camera3D.new()
	_camera.fov = FOV
	_camera.position.z = DISTANCE
	_view.add_child(_camera)

	_picture.texture = _view.get_texture()
	_root.add_child(slip)
	$Root/Buttons/Drop.pressed.connect(func() -> void: chosen.emit(false))
	$Root/Buttons/Open.pressed.connect(func() -> void: chosen.emit(true))
	hide()


## at is the parcel's place in the room, as seen by the player's camera.
func present(packs: Array[Booster], at: Vector3, has_slip: bool) -> void:
	var camera := get_viewport().get_camera_3d()
	var view := _root.size
	_view.size = Vector2i(view)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if _box:
		_box.free()
	_box = ParcelBox.new()
	_view.add_child(_box)
	_box.set_packs(packs)
	if has_slip:
		_box.add_slip()

	var distance := maxf(camera.global_position.distance_to(at), 0.1)
	_start_scale = DISTANCE * tan(deg_to_rad(FOV / 2.0)) / (distance * tan(deg_to_rad(camera.fov / 2.0)))
	var metres_per_pixel := 2.0 * DISTANCE * tan(deg_to_rad(FOV / 2.0)) / view.y
	var offset := (camera.unproject_position(at) - view / 2.0) * metres_per_pixel
	_start = Vector3(offset.x, -offset.y, 0.0)

	_set_progress(0.0)
	set_menu(true)
	show()
	_move(1.0)


## Held still in front of the player, ready for a choice.
func is_presented() -> bool:
	return visible and is_equal_approx(_progress, 1.0)


## The words and buttons around the parcel.
func set_menu(on: bool) -> void:
	_title.visible = on
	_hint.visible = on
	_buttons.visible = on


func set_packs(packs: Array[Booster]) -> void:
	_box.set_packs(packs)


func set_lid(open: bool) -> Tween:
	_tween = _replace(_tween)
	_tween.tween_property(_box, "lid_open", 1.0 if open else 0.0, LID_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return _tween


## Where a pack being lifted out of the box starts, on screen.
func get_mouth_rect() -> Rect2:
	var mouth := _box.global_position + _box.global_basis.y * ParcelBox.SIZE.y
	var height := 0.173 * _view.size.y / (2.0 * DISTANCE * tan(deg_to_rad(FOV / 2.0)))
	var size := Vector2(height * 0.6, height)
	return Rect2(_camera.unproject_position(mouth) - size / 2.0, size)


## Sends the parcel back where it lay.
func dismiss() -> Tween:
	set_menu(false)
	_move(0.0)
	_tween.tween_callback(_close)
	return _tween


## Crumples the empty parcel away.
func destroy() -> Tween:
	set_menu(false)
	_tween = _replace(_tween)
	_tween.tween_property(_box, "scale", Vector3(1.15, 0.12, 1.15), DESTROY_TIME * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_tween.tween_property(_box, "scale", Vector3.ZERO, DESTROY_TIME * 0.4)
	_tween.parallel().tween_property(_dim, "modulate:a", 0.0, DESTROY_TIME * 0.4)
	_tween.tween_callback(_close)
	return _tween


func _move(to: float) -> void:
	_tween = _replace(_tween)
	_tween.tween_method(_set_progress, _progress, to, MOVE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _set_progress(value: float) -> void:
	_progress = value
	_box.position = _start.lerp(REST, value)
	_box.scale = Vector3.ONE * lerpf(_start_scale, 1.0, value)
	_box.rotation = TURN * value
	_dim.modulate.a = value


func _close() -> void:
	hide()
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _replace(tween: Tween) -> Tween:
	if tween:
		tween.kill()
	return create_tween()

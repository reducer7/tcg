class_name BoosterViewer
extends CardViewer
## Presents a booster pack as CardViewer does a card, but with the 3D pack in place
## of the card.

const FOV := 20.0
## Which card finish lends its confetti and light to each pack finish.
const STYLES := {
	"Standard": CardData.Finish.STANDARD,
	"Light": CardData.Finish.FOIL,
	"Premium holo": CardData.Finish.HOLO,
	"Special pastel": CardData.Finish.REVERSE_HOLO,
	"Rare gold": CardData.Finish.GOLD,
	"Noir": CardData.Finish.DEEP_BLACK,
}

var _view: SubViewport
var _picture: TextureRect
var _pivot: Node3D


func _ready() -> void:
	super()
	_card.hide()
	_build_view()
	visibility_changed.connect(func() -> void:
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED)


## from is where the pack is on screen before it is picked up. count says which
## of several it is.
func open_pack(pack: PackedScene, from: Rect2, count := "") -> void:
	for old in _pivot.get_children():
		old.free()
	var model: Node3D = pack.instantiate()
	_pivot.add_child(model)
	var finish: String = model.get("finish_name")
	_present(CardStyle.of(STYLES.get(finish, CardData.Finish.STANDARD)), from,
			"New booster%s: %s" % [" (%s)" % count if count else "", finish], "")
	offer_choice("pack")


func _build_view() -> void:
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)

	var environment := Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.7, 0.9)
	environment.ambient_light_energy = 0.55
	var world := WorldEnvironment.new()
	world.environment = environment
	_view.add_child(world)
	for angle in [Vector2(-0.5, -0.6), Vector2(0.2, 0.9)]:
		var light := DirectionalLight3D.new()
		light.rotation = Vector3(angle.x, angle.y, 0.0)
		light.light_energy = 0.7
		_view.add_child(light)

	var camera := Camera3D.new()
	camera.fov = FOV
	_view.add_child(camera)
	_pivot = Node3D.new()
	_view.add_child(_pivot)

	_picture = TextureRect.new()
	_picture.texture = _view.get_texture()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Takes the card's place, so that the confetti still falls in front.
	_card.add_sibling(_picture)


func _layout() -> void:
	super()
	var full := get_card_rect()
	var size := Vector2i(_card.size)
	if _view.size != size:
		_view.size = size
		# Far enough back that the pack is as tall as a card would be.
		var height: float = _pivot.get_child(0).get("pack_height") * _card.size.y / full.size.y
		_view.get_camera_3d().position.z = height / 2.0 / tan(deg_to_rad(FOV / 2.0))
	_picture.size = _card.size
	_picture.position = _card.position
	_picture.pivot_offset = _card.pivot_offset
	_picture.scale = _card.scale
	var spin := 0.0 if _closing else (1.0 - _progress) * TAU
	_pivot.rotation = Vector3(_tilt.y * _progress, spin + _flip + _tilt.x * _progress, 0.0)

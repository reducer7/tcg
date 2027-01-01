class_name BoosterViewer
extends CardViewer
## Presents a booster pack as CardViewer does a card, but with the 3D pack in place
## of the card.

const FOV := 20.0
## Pack height and top edge as fractions of the screen's, smaller than a card to
## leave room around it for the title and buttons.
const PACK_HEIGHT := 0.64
const PACK_TOP := 0.14
## Which card finish lends its confetti and light to each pack finish.
const STYLES := {
	"Standard": CardData.Finish.STANDARD,
	"Light": CardData.Finish.FOIL,
	"Premium holo": CardData.Finish.HOLO,
	"Special pastel": CardData.Finish.REVERSE_HOLO,
	"Rare gold": CardData.Finish.GOLD,
	"Noir": CardData.Finish.DEEP_BLACK,
}

## One of the ways of opening the pack was picked.
signal open_requested(order: PackOpener.Order)

@export var opener: PackOpener

var _view: SubViewport
var _picture: TextureRect
var _pivot: Node3D
var _pack: Booster
var _openers: VBoxContainer


func _ready() -> void:
	super()
	_card.hide()
	_build_view()
	_build_openers()
	_buttons.offset_top = -108.0
	_buttons.offset_bottom = -64.0
	_buttons.add_theme_constant_override("separation", 48)
	_buttons.get_node("Keep").text = "Add to Collection  [E]"
	visibility_changed.connect(func() -> void:
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED)


## from is where the pack is on screen before it is picked up. count says which
## of several it is. An owned pack is already in the collection, so can only be
## put back or opened.
func open_pack(pack: Booster, from: Rect2, count := "", owned := false) -> void:
	_pack = pack
	for old in _pivot.get_children():
		old.free()
	var model: Node3D = pack.design.instantiate()
	model.set("series", pack.series)
	_pivot.add_child(model)
	var finish: String = model.get("finish_name")
	_present(CardStyle.of(STYLES.get(finish, CardData.Finish.STANDARD)), from,
			"%s booster%s: %s · %s" % ["Your" if owned else "New", " (%s)" % count if count else "",
			pack.get_title(), finish], "")
	offer_choice("pack")
	_buttons.get_node("Keep").visible = not owned
	_buttons.get_node("Drop").text = "Put back  [E / Esc]" if owned else "Drop  [Esc]"
	_hint.text = "Click the pack to flip it"


func get_card_rect() -> Rect2:
	var view := _root.size
	var size := Vector2(view.y * PACK_HEIGHT * 2.0 / 3.0, view.y * PACK_HEIGHT)
	return Rect2(Vector2((view.x - size.x) / 2.0, view.y * PACK_TOP), size)


## Opens the pack on show, taking its place on screen. Finishes once every card
## has been seen.
func unpack(order: PackOpener.Order) -> void:
	for tween in [_tween, _flip_tween]:
		if tween:
			tween.kill()
	hide()
	set_process(false)
	await opener.open(_pack, order, get_card_rect())


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var order := [KEY_1, KEY_2, KEY_3, KEY_4].find(event.physical_keycode)
		if order >= 0 and is_presented():
			get_viewport().set_input_as_handled()
			open_requested.emit(order)


func _build_openers() -> void:
	_openers = VBoxContainer.new()
	_openers.name = "Openers"
	_openers.add_theme_constant_override("separation", 14)
	_openers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_labels.add_child(_openers)
	_openers.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_openers.offset_left = -304.0
	_openers.offset_right = -56.0
	_openers.offset_top = -150.0
	_openers.offset_bottom = 150.0
	_openers.alignment = BoxContainer.ALIGNMENT_CENTER
	var heading := Label.new()
	heading.text = "Open this pack"
	heading.theme_type_variation = &"Muted"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_openers.add_child(heading)
	for choice in [["Shuffle", "Shuffle open  [1]", PackOpener.Order.SHUFFLE],
			["AsPacked", "Open  [2]", PackOpener.Order.AS_PACKED],
			["Reverse", "Reverse open  [3]", PackOpener.Order.REVERSE],
			["Fast", "Fast open  [4]", PackOpener.Order.FAST]]:
		if choice[2] == PackOpener.Order.FAST:
			# Set apart from the ways which go through the cards one by one.
			var gap := Control.new()
			gap.custom_minimum_size.y = 16.0
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_openers.add_child(gap)
		var button := Button.new()
		button.name = choice[0]
		button.text = choice[1]
		button.custom_minimum_size.y = 46.0
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(func() -> void:
			if is_presented():
				open_requested.emit(choice[2]))
		_openers.add_child(button)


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

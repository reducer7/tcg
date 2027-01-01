class_name PackOpener
extends CanvasLayer
## Opens a booster pack: slices off the top, draws out the cards face down,
## shuffles or reverses them if asked, destroys the sleeve and then turns the
## cards over one at a time. A fast open skips all that. Either way it ends with
## every card laid out in a grid. Nothing here can be backed out of, and the
## cards are in the collection from the moment the pack is cut.

## SHUFFLE moves the front two cards to the back, AS_PACKED leaves them alone and
## REVERSE pulls from the back first. FAST goes straight to the grid.
enum Order { SHUFFLE, AS_PACKED, REVERSE, FAST }

signal _advanced

const CARD_SHADER := preload("res://shaders/card.gdshader")
const CUT_SHADER := preload("res://shaders/pack_cut.gdshader")
const FOV := 20.0
## The pack's picture is this much larger than the pack, as CardViewer's cards are.
const PADDING := 1.6
## Where the top comes off, as a fraction of the pack's height.
const CUT := 0.09
## Card height as a fraction of the pack's.
const CARD_HEIGHT := 0.76
const SHUFFLED := 2
const GRID_COLUMNS := 5
## Room above the grid for the title, and below it for the button and hint.
const GRID_TOP := 88.0
const GRID_BOTTOM := 84.0
const CAPTION_HEIGHT := 48.0
## How far a card in the grid grows and tilts under the mouse.
const HOVER_GROW := 0.07
const HOVER_TILT := Vector2(0.4, 0.3)

@export var binder: CardBinder
## Deals each pack its cards from the universe.
@export var game: GameState

var _running := false
var _waiting := false
## The grid has assembled and can be dismissed.
var _grid_ready := false
var _view: SubViewport
var _camera: Camera3D
var _model: Node3D
var _tween: Tween
## Where the pack is, on screen.
var _pack_rect := Rect2()
## The face down cards, the one to be seen first leading.
var _stack: Array[ColorRect] = []
## The cards laid out in the grid, each with where it lies on screen.
var _grid: Array[Dictionary] = []
var _hovered := -1
var _mouse := Vector2.ZERO
## Seconds since the mouse came to rest on the hovered card.
var _hover_time := 0.0

@onready var _root: Control = $Root
@onready var _cards: Control = $Root/Cards
@onready var _sleeve: TextureRect = $Root/Sleeve
@onready var _top: TextureRect = $Root/Top
@onready var _slash: ColorRect = $Root/Slash
@onready var _title: Label = $Root/Title
@onready var _hint: Label = $Root/Hint
@onready var _done: Button = $Root/Done


func _ready() -> void:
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
	_camera = Camera3D.new()
	_camera.fov = FOV
	_view.add_child(_camera)

	for part: TextureRect in [_sleeve, _top]:
		part.texture = _view.get_texture()
		var material := ShaderMaterial.new()
		material.shader = CUT_SHADER
		# The picture has a margin around the pack.
		material.set_shader_parameter("cut", (1.0 - 1.0 / PADDING) / 2.0 + CUT / PADDING)
		material.set_shader_parameter("top", part == _top)
		part.material = material
	_root.gui_input.connect(func(event: InputEvent) -> void:
		# A stray click must not dismiss the grid; only Done and keys do.
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
				and not _grid_ready:
			advance())
	_done.pressed.connect(advance)
	binder.viewer.close_requested.connect(advance)
	set_process(false)
	hide()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse = (_root.make_input_local(event) as InputEventMouseMotion).position


## A hovered card jiggles, then settles into leaning towards the mouse.
func _process(delta: float) -> void:
	var over := -1
	for i in _grid.size():
		if (_grid[i].rect as Rect2).has_point(_mouse):
			over = i
	if over != _hovered:
		_hovered = over
		_hover_time = 0.0
	_hover_time += delta
	var ease_in := 1.0 - exp(-12.0 * delta)
	for i in _grid.size():
		var entry := _grid[i]
		var rect: Rect2 = entry.rect
		var lift := 0.0
		var target := Vector2.ZERO
		if i == _hovered:
			lift = 1.0
			var offset := ((_mouse - rect.get_center()) / (rect.size / 2.0)).clamp(-Vector2.ONE, Vector2.ONE)
			target = offset * HOVER_TILT
		entry.lift = lerpf(entry.lift, lift, ease_in)
		entry.tilt = (entry.tilt as Vector2).lerp(target, ease_in)
		var wobble := Vector2.ZERO
		if i == _hovered:
			wobble = Vector2(sin(_hover_time * 16.0) * 0.35, sin(_hover_time * 12.0) * 0.2) * exp(-_hover_time * 4.0)
		var face: ColorRect = entry.face
		face.scale = Vector2.ONE * entry.scale * (1.0 + HOVER_GROW * entry.lift)
		var material := face.material as ShaderMaterial
		material.set_shader_parameter("yaw", entry.tilt.x + wobble.x)
		material.set_shader_parameter("pitch", -entry.tilt.y + wobble.y)
		material.set_shader_parameter("glow", entry.lift)
		CardData.lure(material, _mouse, rect, delta)


## The same cards, in the order they will be seen.
func arrange(packed: Array[CardData], order: Order) -> Array[CardData]:
	var seen := packed.duplicate()
	if order == Order.SHUFFLE:
		for i in mini(SHUFFLED, seen.size()):
			seen.append(seen.pop_front())
	elif order == Order.REVERSE:
		seen.reverse()
	return seen


func is_running() -> bool:
	return _running


func is_showing_grid() -> bool:
	return _grid_ready


## Moves on from the card being looked at, or from the grid.
func advance() -> void:
	if _waiting and binder.viewer.is_presented():
		_waiting = false
		_advanced.emit()
	elif _grid_ready:
		_grid_ready = false
		_advanced.emit()


## from is where the pack is on screen. Finishes once the grid is dismissed.
func open(pack: Booster, order: Order, from: Rect2) -> void:
	_running = true
	var packed := game.draw_pack(pack)
	var seen := arrange(packed, order)
	for found in seen:
		binder.add(found)
	_show_pack(pack, from)
	var blanks := CardUniverse.CARDS_PER_PACK - packed.size()
	if blanks > 0:
		_title.text += " · %d blank%s discarded" % [blanks, "" if blanks == 1 else "s"]
	_deal(packed)
	if order == Order.FAST:
		await _tear_open()
	else:
		await _slice()
		await _draw_out()
		# The last packs of a universe may run short.
		if order == Order.SHUFFLE and _stack.size() > SHUFFLED:
			await _shuffle()
		elif order == Order.REVERSE and _stack.size() > 1:
			await _reverse()
		await _destroy_sleeve()
		await _reveal(seen)
	await _show_grid(seen, order == Order.FAST)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	hide()
	_running = false


func _show_pack(pack: Booster, from: Rect2) -> void:
	if _model:
		_model.free()
	_model = pack.design.instantiate()
	_model.set("series", pack.series)
	_view.add_child(_model)
	_title.text = "Opening: %s · %s" % [pack.get_title(), _model.get("finish_name")]
	_hint.text = ""

	_pack_rect = from
	_done.hide()
	var size := _pack_rect.size * PADDING
	_view.size = Vector2i(size)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var height: float = _model.get("pack_height") * PADDING
	_camera.position.z = height / 2.0 / tan(deg_to_rad(FOV / 2.0))
	for part: TextureRect in [_sleeve, _top]:
		part.size = size
		part.position = _pack_rect.get_center() - size / 2.0
		part.pivot_offset = size / 2.0
		part.scale = Vector2.ONE
		part.rotation = 0.0
		part.modulate.a = 1.0
		part.show()
	_slash.hide()
	show()


## Puts the cards inside the sleeve, face down.
func _deal(packed: Array[CardData]) -> void:
	for old in _cards.get_children():
		old.free()
	_stack.clear()
	_grid.clear()
	_hovered = -1
	var size := _card_size() * PADDING
	for i in packed.size():
		var face := ColorRect.new()
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var material := ShaderMaterial.new()
		material.shader = CARD_SHADER
		packed[i].apply(material)
		material.set_shader_parameter("yaw", PI)
		material.set_shader_parameter("glow", 0.0)
		face.material = material
		face.size = size
		face.pivot_offset = size / 2.0
		face.set_meta("card", packed[i])
		_cards.add_child(face)
		# Later children are drawn in front.
		_cards.move_child(face, 0)
		_stack.append(face)
	var inside := Vector2(_pack_rect.get_center().x,
			_pack_rect.position.y + _pack_rect.size.y * (CUT + 0.03) + _card_size().y / 2.0)
	for i in _stack.size():
		_stack[i].position = _slot(i, inside)


func _card_size() -> Vector2:
	var height := _pack_rect.size.y * CARD_HEIGHT
	return Vector2(height * 2.0 / 3.0, height)


## Where the card this deep in the stack sits, the stack being centred on a point.
func _slot(depth: int, center: Vector2) -> Vector2:
	var offset := depth - (_stack.size() - 1) / 2.0
	return center - _card_size() * PADDING / 2.0 + Vector2(offset, -offset) * 0.5


func _slice() -> void:
	var cut_y := _pack_rect.position.y + _pack_rect.size.y * CUT
	_slash.position = Vector2(_pack_rect.position.x - 20.0, cut_y - 2.0)
	_slash.size = Vector2(0.0, 4.0)
	_slash.modulate.a = 1.0
	_slash.show()
	_tween = create_tween()
	_tween.tween_interval(0.25)
	_tween.tween_property(_slash, "size:x", _pack_rect.size.x + 40.0, 0.3).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(_slash, "modulate:a", 0.0, 0.15)
	_tween.tween_property(_top, "position", _top.position + Vector2(120.0, -160.0), 0.45).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(_top, "rotation", 0.5, 0.45)
	_tween.parallel().tween_property(_top, "modulate:a", 0.0, 0.45).set_ease(Tween.EASE_IN)
	# The first card shows its top edge above the cut.
	var peek := _pack_rect.size.y * 0.07
	for i in _stack.size():
		var up := _tween.tween_property if i == 0 else _tween.parallel().tween_property
		up.call(_stack[i], "position:y", _stack[i].position.y - peek, 0.3).set_trans(Tween.TRANS_BACK)
	_tween.tween_interval(0.35)
	await _tween.finished


## The sleeve falls away, leaving the stack in the middle of the screen.
func _draw_out() -> void:
	var center := _pack_rect.get_center()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_sleeve, "position:y", _sleeve.position.y + _pack_rect.size.y * 0.95, 0.6)
	for i in _stack.size():
		_tween.tween_property(_stack[i], "position", _slot(i, center), 0.6)
	await _tween.finished


## The front two cards go to the back, one after the other.
func _shuffle() -> void:
	_title.text = "Shuffling"
	var center := _pack_rect.get_center()
	for turn in SHUFFLED:
		var front: ColorRect = _stack.pop_front()
		_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_tween.tween_property(front, "position:x", front.position.x + _card_size().x * 1.1, 0.3)
		await _tween.finished
		_cards.move_child(front, 0)
		_stack.append(front)
		_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		for i in _stack.size():
			_tween.tween_property(_stack[i], "position", _slot(i, center), 0.3)
		await _tween.finished


## The stack is fanned out, swaps end for end and closes up again.
func _reverse() -> void:
	_title.text = "Reversing"
	var center := _pack_rect.get_center()
	var spread := Vector2(_card_size().x * 0.16, 0.0)
	var middle := (_stack.size() - 1) / 2.0
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in _stack.size():
		_tween.tween_property(_stack[i], "position", _slot(i, center) + spread * (i - middle), 0.45)
	await _tween.finished
	_stack.reverse()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in _stack.size():
		_tween.tween_property(_stack[i], "position", _slot(i, center) + spread * (i - middle), 0.6)
		# Each changes places in the pile as it crosses the middle.
		_tween.tween_callback(_cards.move_child.bind(_stack[i], _stack.size() - 1 - i)).set_delay(0.3)
	await _tween.finished
	for i in _stack.size():
		_cards.move_child(_stack[i], 0)
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in _stack.size():
		_tween.tween_property(_stack[i], "position", _slot(i, center), 0.45)
	await _tween.finished


## The empty sleeve crumples to nothing.
func _destroy_sleeve() -> void:
	_tween = create_tween()
	_tween.tween_property(_sleeve, "scale", Vector2(1.15, 0.4), 0.2).set_trans(Tween.TRANS_BACK)
	_tween.tween_property(_sleeve, "scale", Vector2.ZERO, 0.3)
	_tween.parallel().tween_property(_sleeve, "rotation", -1.2, 0.3)
	_tween.parallel().tween_property(_sleeve, "modulate:a", 0.0, 0.3)
	await _tween.finished
	_sleeve.hide()
	_top.hide()


## The top and sleeve fall away at once.
func _tear_open() -> void:
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.tween_property(_top, "position", _top.position + Vector2(120.0, -160.0), 0.25)
	_tween.tween_property(_top, "rotation", 0.5, 0.25)
	_tween.tween_property(_top, "modulate:a", 0.0, 0.25)
	_tween.tween_property(_sleeve, "position:y", _sleeve.position.y + _pack_rect.size.y * 0.6, 0.25)
	_tween.tween_property(_sleeve, "modulate:a", 0.0, 0.25)
	await _tween.finished
	_sleeve.hide()
	_top.hide()


## Every card spreads out face up, in the order seen, each captioned. Finishes
## once dismissed.
func _show_grid(seen: Array[CardData], face_down: bool) -> void:
	var faces := {}
	for face: ColorRect in _cards.get_children():
		faces[face.get_meta("card")] = face
	var screen := _root.size
	var cell := Vector2(0.0, (screen.y - GRID_TOP - GRID_BOTTOM) / 2.0)
	var card_height := cell.y - CAPTION_HEIGHT - 12.0
	cell.x = minf(card_height * 2.0 / 3.0 + 52.0, (screen.x - 48.0) / GRID_COLUMNS)
	var captions: Array[Label] = []
	var total := 0
	_title.text = _title.text.replace("Opening:", "Opened:")
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i in seen.size():
		var card := seen[i]
		var face: ColorRect = faces[card]
		@warning_ignore("integer_division")
		var row := i / GRID_COLUMNS
		var in_row := mini(GRID_COLUMNS, seen.size() - row * GRID_COLUMNS)
		var left := (screen.x - cell.x * in_row) / 2.0 + cell.x * (i % GRID_COLUMNS)
		var top := GRID_TOP + cell.y * row
		var center := Vector2(left + cell.x / 2.0, top + card_height / 2.0)
		if not face_down:
			face.position = _pack_rect.get_center() - face.size / 2.0
			(face.material as ShaderMaterial).set_shader_parameter("yaw", 0.0)
		face.show()
		var card_scale := card_height / _card_size().y
		var card_size := Vector2(card_height * 2.0 / 3.0, card_height)
		_grid.append({face = face, rect = Rect2(center - card_size / 2.0, card_size),
				scale = card_scale, lift = 0.0, tilt = Vector2.ZERO})
		var delay := i * 0.03
		_tween.tween_property(face, "position", center - face.size / 2.0, 0.35).set_delay(delay)
		_tween.tween_property(face, "scale", Vector2.ONE * card_scale, 0.35).set_delay(delay)
		if face_down:
			_tween.tween_property(face.material, "shader_parameter/yaw", 0.0, 0.35).set_delay(delay)

		var caption := Label.new()
		caption.text = "%s\n%s · %s" % [
				card.card_name if card.finish == CardData.Finish.STANDARD \
						else "%s · %s" % [card.card_name, card.get_finish_name()],
				CardUniverse.RARITY_NAMES[card.rarity], CardUniverse.money(card.value)]
		caption.theme_type_variation = &"Muted"
		caption.add_theme_font_size_override("font_size", 14)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.position = Vector2(left, top + card_height + 4.0)
		caption.size = Vector2(cell.x, CAPTION_HEIGHT)
		caption.modulate.a = 0.0
		_cards.add_child(caption)
		captions.append(caption)
		_tween.tween_property(caption, "modulate:a", 1.0, 0.2).set_delay(delay + 0.25)
		total += maxi(card.value, 0)
	await _tween.finished
	_hint.text = "%d cards added to your collection, worth %s    |    [E] or [Esc] to continue" \
			% [seen.size(), CardUniverse.money(total)]
	_done.show()
	_grid_ready = true
	# The mouse may already be resting on a card.
	_mouse = _root.get_local_mouse_position()
	set_process(true)
	await _advanced
	set_process(false)
	_done.hide()


func _reveal(seen: Array[CardData]) -> void:
	var viewer := binder.viewer
	var screen := _root.size
	# Each card leaves towards the corner, off to the binder.
	var pocket := Rect2(screen.x * 1.05, screen.y * 0.8, 80.0, 120.0)
	viewer.click_advances = true
	for i in seen.size():
		var face: ColorRect = _stack.pop_front()
		var found: CardData = face.get_meta("card")
		var from := Rect2(face.position + face.size / 2.0 - _card_size() / 2.0, _card_size())
		face.hide()
		_title.text = ""
		viewer.open(found, from, "Card %d of %d: %s" % [i + 1, seen.size(), found.get_label()],
				"Added to your collection    |    Click or [E] for the next card", PI)
		_waiting = true
		await _advanced
		await viewer.close(pocket).finished
	viewer.click_advances = false

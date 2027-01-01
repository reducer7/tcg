class_name CardBinder
extends CanvasLayer
## The collection, laid out as a binder spread. Clicking a sleeve takes that
## card out into the viewer.

signal added(card: CardData)
signal for_sale_changed

const OPEN_TIME := 0.35
const CLOSE_TIME := 0.25
## Each half of a page turn.
const TURN_TIME := 0.16
const POCKETS_PER_PAGE := 4
const POCKETS_PER_SPREAD := POCKETS_PER_PAGE * 2
const CARD_SIZE := Vector2(156, 234)
const CARD_SHADER := preload("res://shaders/card.gdshader")
const HANDWRITING := preload("res://assets/fonts/PatrickHand-Regular.ttf")
const SKULL := preload("res://assets/ours/skull.svg")
const MISSING_RED := Color(0.95, 0.22, 0.2)
const SOLD_AMBER := Color("d99a45")

@export var cards: Array[CardData]
@export var viewer: CardViewer

## Cards the landlord has taken.
var missing: Array[CardData] = []
## Cards sold to Card - S - Mart.
var sold: Array[CardData] = []
## Held cards which are to be sold overnight.
var for_sale: Array[CardData] = []
var spread := 0
## One spread for each set of each card seen: its series, name, whether it is
## the bad set, a slot per version which stays null unless held, and which
## slots have had their card taken or sold.
var _pages: Array[Dictionary] = []
## The card out in the viewer, if the binder put it there.
var _shown: CardData
## How many copies are held of each card and finish.
var _copies := {}
var _pockets: Array[Button] = []
var _sleeved: Array[ColorRect] = []
var _time := 0.0
var _tween: Tween
var _turn_tween: Tween

@onready var _root: Control = $Root
@onready var _book: Control = $Root/Center
@onready var _left: Control = $Root/Center/Book/Row/Cover/Spread/Left
@onready var _right: Control = $Root/Center/Book/Row/Cover/Spread/Right
@onready var _previous: Button = $Root/Previous
@onready var _next: Button = $Root/Next
@onready var _count: Label = $Root/Count
@onready var _series_tabs: HBoxContainer = %SeriesTabs
@onready var _card_tabs: GridContainer = %CardTabs


func _ready() -> void:
	for page: GridContainer in [%LeftPage, %RightPage]:
		for i in POCKETS_PER_PAGE:
			_add_pocket(page)
	_previous.pressed.connect(func() -> void: _turn(-1))
	_next.pressed.connect(func() -> void: _turn(1))
	# A card in the viewer may have been found in the room, not taken from here.
	viewer.close_requested.connect(func() -> void:
		if visible:
			put_back())
	viewer.action_chosen.connect(_on_viewer_action)
	var duplicates := Button.new()
	duplicates.name = "SellDuplicates"
	duplicates.text = "Sell duplicates"
	duplicates.position = Vector2(36.0, 172.0)
	duplicates.focus_mode = Control.FOCUS_NONE
	duplicates.pressed.connect(mark_duplicates)
	_root.add_child(duplicates)
	for_sale_changed.connect(func() -> void:
		if visible:
			_fill())
	hide()
	set_process(false)


func add(card: CardData) -> void:
	cards.append(card)
	added.emit(card)


## Takes a card out of the collection.
func remove(card: CardData) -> void:
	cards.erase(card)
	if card in for_sale:
		for_sale.erase(card)
		for_sale_changed.emit()


func set_for_sale(card: CardData, wanted: bool) -> void:
	if wanted == (card in for_sale):
		return
	if wanted:
		for_sale.append(card)
	else:
		for_sale.erase(card)
	for_sale_changed.emit()


## Marks every copy but one of each card and finish.
func mark_duplicates() -> void:
	var groups := {}
	for card in cards:
		groups.get_or_add([card.card_name, card.finish], []).append(card)
	for copies: Array in groups.values():
		var spare := copies.size() - 1 - copies.filter(
				func(card: CardData) -> bool: return card in for_sale).size()
		for card: CardData in copies:
			if spare <= 0:
				break
			if card not in for_sale:
				for_sale.append(card)
				spare -= 1
	for_sale_changed.emit()


func clear_for_sale() -> void:
	for_sale.clear()
	for_sale_changed.emit()


## What the cards marked for sale are worth, in cents.
func sale_value() -> int:
	var total := 0
	for card in for_sale:
		total += maxi(card.value, 0)
	return total


## Every copy held of the same card and finish.
func _copies_of(card: CardData) -> Array[CardData]:
	return cards.filter(func(other: CardData) -> bool:
		return other.card_name == card.card_name and other.finish == card.finish)


func _offer_sale() -> void:
	var copies := _copies_of(_shown)
	var marked := copies.filter(func(card: CardData) -> bool: return card in for_sale).size()
	var actions := {}
	if marked < copies.size():
		actions[&"sell"] = "Mark for sale  -  %s" % CardUniverse.money(maxi(_shown.value, 0))
	if marked > 0:
		actions[&"keep"] = "Unmark" if copies.size() == 1 \
				else "Unmark (%d of %d marked)" % [marked, copies.size()]
	viewer.offer_actions(actions)


func _on_viewer_action(action: StringName) -> void:
	if not _shown or not visible:
		return
	var wanted := action == &"sell"
	for card in _copies_of(_shown):
		if wanted != (card in for_sale):
			set_for_sale(card, wanted)
			break
	_offer_sale()


## Every copy held at its floor value, in cents.
func collection_value() -> int:
	var total := 0
	for card in cards:
		total += maxi(card.value, 0)
	return total


## The binder grows out of origin, a screen position.
func open(origin: Vector2) -> void:
	spread = 0
	_stop_turning()
	_build_pages()
	_fill()
	_show_labels(true)
	_time = 0.0
	show()
	set_process(true)
	_root.modulate.a = 0.0
	_book.pivot_offset = origin
	_book.scale = Vector2.ONE * 0.2
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	_tween.tween_property(_root, "modulate:a", 1.0, OPEN_TIME)
	_tween.tween_property(_book, "scale", Vector2.ONE, OPEN_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_pockets[0].grab_focus()


## Returns how long the binder takes to go.
func close() -> float:
	if viewer.is_open():
		put_back()
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_root, "modulate:a", 0.0, CLOSE_TIME)
	_tween.tween_callback(func() -> void:
		hide()
		set_process(false))
	return CLOSE_TIME


func take_out(index: int) -> void:
	var card := _card_in(index)
	if viewer.visible or is_turning() or not card:
		return
	var sleeve := _pockets[index]
	sleeve.release_focus()
	_set_body(index, 0.0)
	_show_labels(false)
	viewer.open(card, sleeve.get_global_rect())
	_shown = card
	_offer_sale()


func put_back() -> void:
	_shown = null
	viewer.close().tween_callback(func() -> void:
		_show_labels(true)
		for i in _sleeved.size():
			_set_body(i, 1.0))


func get_pocket(index: int) -> Button:
	return _pockets[index]


func is_turning() -> bool:
	return _turn_tween != null and _turn_tween.is_running()


func _input(event: InputEvent) -> void:
	if not visible or viewer.visible:
		return
	var step := 0
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_D, KEY_RIGHT]:
			step = 1
		elif event.physical_keycode in [KEY_A, KEY_LEFT]:
			step = -1
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			step = 1
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			step = -1
	if step != 0:
		_turn(step)
		get_viewport().set_input_as_handled()


func _set_body(index: int, body: float) -> void:
	var material: ShaderMaterial = _sleeved[index].material
	material.set_shader_parameter("body", body)


## The viewer brings its own title and hint.
func _show_labels(shown: bool) -> void:
	for label: Control in [$Root/Title, _count, $Root/Hint, $Root/SellDuplicates]:
		label.visible = shown


func _add_pocket(page: GridContainer) -> void:
	var index := _pockets.size()
	var slot := VBoxContainer.new()
	var pocket := Button.new()
	pocket.custom_minimum_size = CARD_SIZE
	pocket.theme_type_variation = &"Sleeve"
	pocket.pressed.connect(take_out.bind(index))
	slot.add_child(pocket)

	var card := ColorRect.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The shader draws the card at 1/1.6 of its rect.
	card.anchor_left = -0.3
	card.anchor_top = -0.3
	card.anchor_right = 1.3
	card.anchor_bottom = 1.3
	var material := ShaderMaterial.new()
	material.shader = CARD_SHADER
	material.set_shader_parameter("glow", 0.0)
	card.material = material
	pocket.add_child(card)

	var gone := Label.new()
	gone.name = "Missing"
	gone.text = "Missing"
	gone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gone.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gone.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gone.add_theme_font_override("font", HANDWRITING)
	gone.add_theme_font_size_override("font_size", 44)
	gone.add_theme_color_override("font_color", MISSING_RED)
	gone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gone.pivot_offset = CARD_SIZE / 2.0
	gone.rotation = deg_to_rad(-14.0)
	pocket.add_child(gone)

	var tag := Label.new()
	tag.name = "ForSale"
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var backing := StyleBoxFlat.new()
	backing.bg_color = SOLD_AMBER
	backing.set_corner_radius_all(6)
	backing.content_margin_left = 10.0
	backing.content_margin_right = 10.0
	tag.add_theme_stylebox_override("normal", backing)
	tag.add_theme_color_override("font_color", Color("160e1c"))
	tag.add_theme_font_size_override("font_size", 16)
	# Above the card, however far it spills.
	tag.z_index = 3
	tag.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 6)
	tag.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tag.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pocket.add_child(tag)

	var caption := Label.new()
	caption.theme_type_variation = &"Muted"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slot.add_child(caption)
	page.add_child(slot)
	_pockets.append(pocket)
	_sleeved.append(card)


## The leaf folds into the spine from one side and opens out on the other.
func _turn(step: int) -> void:
	var next := clampi(spread + step, 0, _spread_count() - 1)
	if viewer.visible or is_turning() or next == spread:
		return
	var lifting := _right if step > 0 else _left
	var landing := _left if step > 0 else _right
	_left.pivot_offset = Vector2(_left.size.x, _left.size.y / 2.0)
	_right.pivot_offset = Vector2(0.0, _right.size.y / 2.0)
	_turn_tween = create_tween()
	_turn_tween.tween_property(lifting, "scale:x", 0.0, TURN_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_turn_tween.tween_callback(func() -> void:
		spread = next
		_fill()
		lifting.scale.x = 1.0
		landing.scale.x = 0.0
		_pockets[0].grab_focus())
	_turn_tween.tween_property(landing, "scale:x", 1.0, TURN_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _stop_turning() -> void:
	if _turn_tween:
		_turn_tween.kill()
	_left.scale.x = 1.0
	_right.scale.x = 1.0


func _spread_count() -> int:
	return maxi(1, _pages.size())


## Series and cards are listed in order, good sets before bad.
func _build_pages() -> void:
	var found := {}
	_copies.clear()
	for card in cards:
		var copy := [card.card_name, card.finish]
		_copies[copy] = _copies.get(copy, 0) + 1
		_page_for(found, card).slots[card.finish % POCKETS_PER_SPREAD] = card
	for card in missing:
		_page_for(found, card).taken[card.finish % POCKETS_PER_SPREAD] = true
	for card in sold:
		_page_for(found, card).sold[card.finish % POCKETS_PER_SPREAD] = true
	_pages.assign(found.values())
	var rank := func(page: Dictionary) -> Array:
		return [page.series, page.name, int(page.bad)]
	_pages.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return rank.call(a) < rank.call(b))


func _page_for(found: Dictionary, card: CardData) -> Dictionary:
	var key := [card.series, card.card_name, card.is_bad()]
	if not found.has(key):
		var slots := []
		slots.resize(POCKETS_PER_SPREAD)
		found[key] = {series = card.series, name = card.card_name, bad = card.is_bad(),
				slots = slots, taken = {}, sold = {}}
	return found[key]


func _card_in(pocket: int) -> CardData:
	return _pages[spread].slots[pocket] if spread < _pages.size() else null


func _fill() -> void:
	for i in _pockets.size():
		var card := _card_in(i)
		_sleeved[i].visible = card != null
		_pockets[i].disabled = card == null
		# A spare copy still fills the pocket. A later confiscation clears the sale,
		# so one which is both was sold last.
		var gone: Label = _pockets[i].get_node("Missing")
		var was_sold: bool = spread < _pages.size() and _pages[spread].sold.has(i)
		gone.visible = card == null and spread < _pages.size() \
				and (was_sold or _pages[spread].taken.has(i))
		gone.text = "Sold" if was_sold else "Missing"
		gone.add_theme_color_override("font_color", SOLD_AMBER if was_sold else MISSING_RED)
		var tag: Label = _pockets[i].get_node("ForSale")
		var marked := 0
		if card:
			marked = _copies_of(card).filter(
					func(copy: CardData) -> bool: return copy in for_sale).size()
		tag.visible = marked > 0
		tag.text = "For sale" if marked < 2 else "For sale x%d" % marked
		var caption: Label = _pockets[i].get_parent().get_child(1)
		# A blank line keeps unseen pockets the same height.
		caption.text = card.get_finish_name() if card else " "
		if card and _copies[[card.card_name, card.finish]] > 1:
			caption.text += " x%d" % _copies[[card.card_name, card.finish]]
		if card and card.value >= 0:
			caption.text += " · " + CardUniverse.money(card.value)
		if card:
			card.apply(_sleeved[i].material)
			# A leak has to lie over the page and captions around it, and tentacles
			# over the cards around them, leaking ones included.
			var lie := 0
			if card.finish in [CardData.Finish.CURSED, CardData.Finish.DOUBLE_CURSED]:
				lie = 2
			elif card.finish == CardData.Finish.MASCARA_RAIN:
				lie = 1
			_sleeved[i].z_index = lie
		_set_body(i, 1.0)
	_fill_tabs()
	_count.text = "%d cards\nWorth about %s\nSpread %d of %d" % [
			cards.size(), CardUniverse.money(collection_value()), spread + 1, _spread_count()]
	_previous.visible = spread > 0
	_next.visible = spread < _spread_count() - 1


## Series run along the bottom; the open series' cards run down the side.
func _fill_tabs() -> void:
	for tabs: Container in [_series_tabs, _card_tabs]:
		for tab in tabs.get_children():
			tabs.remove_child(tab)
			tab.queue_free()
	var listed: Array[String] = []
	for i in _pages.size():
		var page := _pages[i]
		var current := _pages[spread]
		if page.series not in listed:
			listed.append(page.series)
			_add_tab(_series_tabs, page.series, &"SeriesTab", page.series == current.series, i)
		if page.series == current.series:
			_add_tab(_card_tabs, page.name, &"CardTab", i == spread, i, SKULL if page.bad else null)


func _add_tab(tabs: Container, text: String, style: StringName, is_open: bool, page: int,
		icon: Texture2D = null) -> void:
	var tab := Button.new()
	tab.text = text
	tab.icon = icon
	tab.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tab.theme_type_variation = style + "Open" if is_open else style
	tab.focus_mode = Control.FOCUS_NONE
	tab.pressed.connect(func() -> void: _turn(page - spread))
	tabs.add_child(tab)


# Sleeved cards sway a little to show off their finish, and lean towards the
# mouse when it is over them.
func _process(delta: float) -> void:
	_time += delta
	var mouse := _root.get_global_mouse_position()
	for i in _pockets.size():
		var rect := _pockets[i].get_global_rect()
		var target := Vector2(sin(_time * 0.8 + i * 0.7), cos(_time * 0.6 + i)) * 0.07
		if rect.has_point(mouse) and not viewer.visible:
			target = (mouse - rect.get_center()) / rect.size * Vector2(0.7, -0.5)
		var material: ShaderMaterial = _sleeved[i].material
		var yaw: float = material.get_shader_parameter("yaw") if material.get_shader_parameter("yaw") != null else 0.0
		var pitch: float = material.get_shader_parameter("pitch") if material.get_shader_parameter("pitch") != null else 0.0
		var tilt := Vector2(yaw, pitch).lerp(target, 1.0 - exp(-8.0 * delta))
		material.set_shader_parameter("yaw", tilt.x)
		material.set_shader_parameter("pitch", tilt.y)
		CardData.lure(material, mouse, rect, delta, not viewer.visible)

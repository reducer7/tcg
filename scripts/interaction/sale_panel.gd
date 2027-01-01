class_name SalePanel
extends VBoxContainer
## The cards the player holds, with a tick beside each one Card - S - Mart is to
## collect overnight.

enum Sort { PRICE, NAME, SERIES }

const SORT_NAMES := ["Floor price", "Name", "Series"]

var game: GameState

var _sort := Sort.PRICE
var _list := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _summary := Label.new()
## Each card's tick box.
var _ticks := {}
var _empty_box := _outline_box()


func _ready() -> void:
	name = "SalePanel"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)

	var bar := HBoxContainer.new()
	bar.name = "Bar"
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	var label := Label.new()
	label.text = "Sort by"
	label.theme_type_variation = &"Muted"
	bar.add_child(label)
	var group := ButtonGroup.new()
	for i in SORT_NAMES.size():
		var button := _button(bar, SORT_NAMES[i])
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = i == _sort
		button.pressed.connect(func() -> void:
			_sort = i as Sort
			refresh())
	bar.add_child(VSeparator.new())
	_button(bar, "Sell duplicates").pressed.connect(func() -> void: game.binder.mark_duplicates())
	_button(bar, "Clear").pressed.connect(func() -> void: game.binder.clear_for_sale())
	add_child(bar)

	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.name = "List"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	add_child(_scroll)

	_summary.name = "Summary"
	_summary.theme_type_variation = &"Notice"
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_summary)
	game.binder.for_sale_changed.connect(_show_marks)
	refresh()


## Lists the collection afresh.
func refresh() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_ticks.clear()
	var cards := game.binder.cards.duplicate()
	cards.sort_custom(func(a: CardData, b: CardData) -> bool: return _rank(a) < _rank(b))
	for card: CardData in cards:
		var tick := CheckBox.new()
		tick.text = "%s  %s    -    Series %s    -    %s" % [
				card.card_name, card.get_finish_name(), card.series, CardUniverse.money(maxi(card.value, 0))]
		tick.toggled.connect(func(on: bool) -> void: game.binder.set_for_sale(card, on))
		tick.add_theme_icon_override("unchecked", _empty_box)
		_list.add_child(tick)
		_ticks[card] = tick
	if cards.is_empty():
		var label := Label.new()
		label.text = "You have no cards to sell."
		label.theme_type_variation = &"Muted"
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_list.add_child(label)
	_show_marks()


func _show_marks() -> void:
	for card: CardData in _ticks:
		(_ticks[card] as CheckBox).set_pressed_no_signal(card in game.binder.for_sale)
	var count := game.binder.for_sale.size()
	var value := game.binder.sale_value()
	var total := value + game.credit
	@warning_ignore("integer_division")
	_summary.text = "%d card%s marked, worth %s.  Credit held: %s.\n" % [
			count, "" if count == 1 else "s", CardUniverse.money(value),
			CardUniverse.money(game.credit)] \
			+ ("Nothing will be collected tonight." if count == 0
			else "Collected tonight: $%d paid, %s kept as credit." % [
					total / 100, CardUniverse.money(total % 100)])


func _rank(card: CardData) -> Array:
	match _sort:
		Sort.PRICE:
			return [-card.value, card.card_name, card.finish]
		Sort.NAME:
			return [card.card_name, card.finish]
	return [card.series, -card.value, card.card_name, card.finish]


## The theme's empty tick box is all but invisible on these rows.
static func _outline_box() -> ImageTexture:
	var image := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(1, 1, 14, 14), Color("f5e6d3"))
	image.fill_rect(Rect2i(3, 3, 10, 10), Color("160e1c"))
	return ImageTexture.create_from_image(image)


static func _button(bar: Container, text: String) -> Button:
	var button := Button.new()
	button.name = text
	button.text = text
	bar.add_child(button)
	return button

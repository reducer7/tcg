class_name OrdersPanel
extends VBoxContainer
## The player's dealings: booster packs on the way, which can be cancelled the day
## they are ordered, past orders, and sales and trades.

const TABS := ["On the way", "Order history", "Sales", "Trades"]

var game: GameState

var _tab := 0
var _list := VBoxContainer.new()
var _scroll := ScrollContainer.new()


func _ready() -> void:
	name = "OrdersPanel"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 12)

	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	var group := ButtonGroup.new()
	for i in TABS.size():
		var button := Button.new()
		button.name = TABS[i]
		button.text = TABS[i]
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = i == _tab
		button.custom_minimum_size.x = 180.0
		button.pressed.connect(_show_tab.bind(i))
		tabs.add_child(button)
	add_child(tabs)

	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.name = "List"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	_scroll.add_child(_list)
	add_child(_scroll)
	refresh()


func refresh() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	match _tab:
		0:
			_add_orders(true, "Nothing on the way.")
		1:
			_add_orders(false, "No previous orders.")
		2:
			_add_sales()
		3:
			_add_trades()


func _show_tab(tab: int) -> void:
	_tab = tab
	_scroll.scroll_vertical = 0
	refresh()


## The orders still on the way, or those which no longer are, newest first.
func _add_orders(on_the_way: bool, empty: String) -> void:
	for i in range(game.orders.size() - 1, -1, -1):
		var order: Dictionary = game.orders[i]
		if game.is_on_the_way(order) != on_the_way:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var what := Label.new()
		what.text = "%s pack, Series %s  -  $%d\nOrdered %s" % [
				PackRules.NAMES[order.type], order.series, order.price, _date(order.day)]
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(what)
		var status := Label.new()
		status.theme_type_variation = &"Muted"
		if order.cancelled:
			status.text = "Cancelled, $%d refunded" % order.price
		elif on_the_way:
			status.text = "Arrives tomorrow"
		else:
			status.text = "Delivered %s" % _date(order.day + 1)
		row.add_child(status)
		if on_the_way:
			var cancel := Button.new()
			cancel.name = "Cancel"
			cancel.text = "Cancel order"
			cancel.pressed.connect(game.cancel_order.bind(order))
			row.add_child(cancel)
		_list.add_child(row)
	if _list.get_child_count() == 0:
		_add_note(empty)


## What Card - S - Mart has bought, newest first.
func _add_sales() -> void:
	for i in range(game.sales.size() - 1, -1, -1):
		var sale: Dictionary = game.sales[i]
		var counts := {}
		for id: int in sale.cards:
			var title := "%s %s" % [game.universe.name_of(id),
					CardData.FINISH_NAMES[game.universe.finish_of(id)]]
			counts[title] = counts.get(title, 0) + 1
		var titles := counts.keys().map(func(title: String) -> String:
			return title if counts[title] == 1 else "%s x%d" % [title, counts[title]])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var what := Label.new()
		what.text = "Sold to Card - S - Mart, %s\n%s" % [_date(sale.day), ", ".join(titles)]
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(what)
		var status := Label.new()
		status.theme_type_variation = &"Muted"
		status.text = "%s, $%d paid" % [CardUniverse.money(sale.cents), sale.paid]
		row.add_child(status)
		_list.add_child(row)
	if _list.get_child_count() == 0:
		_add_note("You haven't sold anything.")


## The player's deals on the open market, newest first.
func _add_trades() -> void:
	for i in range(game.market.sales.size() - 1, -1, -1):
		var sale: Array = game.market.sales[i]
		var bought: bool = sale[3] == CardUniverse.PLAYER_OWNER
		if not bought and sale[2] != CardUniverse.PLAYER_OWNER:
			continue
		var id: int = sale[1]
		var label := Label.new()
		label.text = "%s %s %s %s for $%d\n%s" % ["Bought" if bought else "Sold",
				game.universe.name_of(id), CardData.FINISH_NAMES[game.universe.finish_of(id)],
				"from " + CollectorMarket.collector_name(sale[2]) if bought
				else "to " + CollectorMarket.collector_name(sale[3]), sale[4], _date(sale[0])]
		_list.add_child(label)
	if _list.get_child_count() == 0:
		_add_note("You haven't traded with anyone.")


func _add_note(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"Muted"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_list.add_child(label)


static func _date(day: int) -> String:
	return "%s, Day %d" % [DeskCalendar.WEEKDAYS[(day - 1) % DeskCalendar.WEEKDAYS.size()], day]

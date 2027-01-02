class_name MarketPanel
extends VBoxContainer
## The open market: the other collectors' asks and bids, the player's own, and
## their answers. Nothing changes hands until overnight. Any card's price chart
## can be opened from its row.

signal chart_toggled(open: bool)

const TABS := ["For sale", "Wanted", "Sell a card", "Make a bid", "My offers"]

var game: GameState

var _tab := 0
var _list := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _summary := Label.new()
## The prices typed up but not yet offered, by card ID.
var _prices := {}
## The card picked out on the bid tab, and the price to bid for it.
var _series := 0
var _type := 0
var _finish := 0
var _bid := 0
## The kind of card whose chart is open, or -1.
var _charted := -1
var _chart_view := VBoxContainer.new()
var _chart_title := Label.new()
var _chart := PriceChart.new()


func _ready() -> void:
	name = "MarketPanel"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 12)

	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	var group := ButtonGroup.new()
	for i in TABS.size():
		var button := _button(tabs, TABS[i], _show_tab.bind(i))
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = i == _tab
		button.custom_minimum_size.x = 160.0
	add_child(tabs)

	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.name = "List"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	_scroll.add_child(_list)
	add_child(_scroll)

	_chart_view.name = "ChartView"
	_chart_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chart_view.add_theme_constant_override("separation", 10)
	var heading := HBoxContainer.new()
	heading.name = "Heading"
	heading.add_theme_constant_override("separation", 16)
	_button(heading, "Close chart", close_chart)
	_chart_title.name = "Title"
	heading.add_child(_chart_title)
	_chart_view.add_child(heading)
	_chart.name = "Chart"
	_chart_view.add_child(_chart)
	_chart_view.hide()
	add_child(_chart_view)

	_summary.name = "Summary"
	_summary.theme_type_variation = &"Notice"
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_summary)
	refresh()


func refresh() -> void:
	var scrolled := _scroll.scroll_vertical
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	match _tab:
		0:
			_add_asks()
		1:
			_add_bids()
		2:
			_add_cards()
		3:
			_add_bid_form()
		4:
			_add_offers()
	var committed := _committed()
	_summary.text = "Deals are settled overnight." + ("" if committed == 0
			else "  $%d set aside for tonight's purchases." % committed)
	_scroll.set_deferred("scroll_vertical", scrolled)
	if _charted >= 0:
		_chart.show_card(game.universe, game.market, _charted, game.calendar.day)


func open_chart(combo: int) -> void:
	_charted = combo
	_chart_title.text = CollectorMarket.combo_title(combo)
	_scroll.hide()
	_chart_view.show()
	_chart.show_card(game.universe, game.market, combo, game.calendar.day)
	(_chart_view.get_node("Heading/Close chart") as Button).grab_focus()
	chart_toggled.emit(true)


## Returns false if no chart was open.
func close_chart() -> bool:
	if _charted < 0:
		return false
	_charted = -1
	_chart_view.hide()
	_scroll.show()
	chart_toggled.emit(false)
	return true


func _show_tab(tab: int) -> void:
	close_chart()
	_tab = tab
	_scroll.scroll_vertical = 0
	refresh()


## The other collectors' cards for sale, cheapest first.
func _add_asks() -> void:
	var asks := game.market.asks.filter(func(ask: Dictionary) -> bool:
		return ask.who != CardUniverse.PLAYER_OWNER)
	asks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return [a.price, a.card] < [b.price, b.card])
	for ask: Dictionary in asks:
		var combo := game.universe.combination_of(ask.card)
		var row := _row("%s\n%s is asking $%d  -  guide $%d" % [CollectorMarket.combo_title(combo),
				CollectorMarket.collector_name(ask.who), ask.price, _guide(combo)], combo)
		_buy_button(row, ask, ask.price)
	if asks.is_empty():
		_add_note("Nothing is for sale. Check back tomorrow.")


## What the other collectors are after.
func _add_bids() -> void:
	var bids := game.market.bids.filter(func(bid: Dictionary) -> bool:
		return bid.who != CardUniverse.PLAYER_OWNER)
	# Those the player can fill come first, then the richest offers.
	bids.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return [_spare_copy(a) < 0, -a.price, a.ref] < [_spare_copy(b) < 0, -b.price, b.ref])
	for bid: Dictionary in bids:
		var row := _row("%s\n%s offers $%d  -  guide $%d" % [CollectorMarket.combo_title(bid.combo),
				CollectorMarket.collector_name(bid.who), bid.price, _guide(bid.combo)], bid.combo)
		var card := _spare_copy(bid)
		if bid.accepted:
			_button(row, "Undo", _accept.bind(bid.ref, false, -1))
		elif card >= 0:
			_button(row, "Sell for $%d" % bid.price, _accept.bind(bid.ref, true, card))
		else:
			_status(row, "You have none")
	if bids.is_empty():
		_add_note("Nobody is looking for anything. Check back tomorrow.")


## The player's cards, to be put up for sale.
func _add_cards() -> void:
	var cards := game.binder.cards.duplicate()
	cards.sort_custom(func(a: CardData, b: CardData) -> bool:
		var first := _guide(game.universe.combination_of(a.id))
		var second := _guide(game.universe.combination_of(b.id))
		return [-first, a.card_name, a.finish, a.id] < [-second, b.card_name, b.finish, b.id])
	for card: CardData in cards:
		var combo := game.universe.combination_of(card.id)
		var guide := _guide(combo)
		var row := _row("%s %s\nGuide $%d" % [card.card_name, card.get_finish_name(), guide], combo)
		var listed := _own_ask(card.id)
		if not listed.is_empty():
			_status(row, "Listed at $%d" % listed.price)
			_button(row, "Withdraw", _withdraw.bind(listed.ref))
		else:
			var price: int = _prices.get(card.id, guide)
			_stepper(row, "Price", "$%d" % price, func(step: int) -> void:
				_prices[card.id] = maxi(1, price + step)
				refresh(), [-10, -1, 1, 10])
			_button(row, "List", func() -> void:
				game.market.post_ask(game.universe, card.id, price, game.calendar.day)
				_prices.erase(card.id)
				refresh())
	if cards.is_empty():
		_add_note("You have no cards to sell.")


func _add_bid_form() -> void:
	var combo := CardUniverse.combination(_series, _type, _finish)
	var least := CollectorMarket.least(game.universe, combo)
	_picker("Series", CardUniverse.SERIES[_series], func(step: int) -> void:
		_series = posmod(_series + step, CardUniverse.SERIES.length()))
	_picker("Card", "%02d" % (_type + 1), func(step: int) -> void:
		_type = posmod(_type + step, CardUniverse.TYPES))
	_picker("Finish", CardData.FINISH_NAMES[_finish], func(step: int) -> void:
		_finish = posmod(_finish + step, CardData.Finish.size()))

	var seen: int = game.market.seen.get(combo, -1)
	var note := Label.new()
	note.name = "Guide"
	note.theme_type_variation = &"Muted"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.text = "Lowest allowed $%d  -  guide $%d  -  %s" % [least, _guide(combo),
			"never seen on the market" if seen < 0 else "last seen on Day %d" % seen]
	_list.add_child(note)

	var price := maxi(least, _bid if _bid > 0 else _guide(combo))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	_stepper(row, "Price", "$%d" % price, func(step: int) -> void:
		_bid = maxi(least, price + step)
		refresh(), [-10, -1, 1, 10])
	_button(row, "Bid", func() -> void:
		game.market.post_bid(game.universe, combo, price, game.calendar.day)
		_bid = 0
		(get_node("Tabs").get_child(4) as Button).button_pressed = true
		_show_tab(4))
	_button(row, "Chart", open_chart.bind(combo))
	_list.add_child(row)


## Counter offers to answer, and the player's own asks and bids.
func _add_offers() -> void:
	for counter: Dictionary in game.market.counters:
		var combo := game.universe.combination_of(counter.card)
		var who := CollectorMarket.collector_name(counter.who)
		var offer := "%s will pay $%d for your card" if counter.selling else "%s will sell it for $%d"
		var row := _row("%s  -  counter offer, today only\n%s" % [
				CollectorMarket.combo_title(combo), offer % [who, counter.price]], combo)
		if counter.selling:
			if counter.accepted:
				_button(row, "Undo", _accept.bind(counter.ref, false, -1))
			else:
				_button(row, "Accept $%d" % counter.price, _accept.bind(counter.ref, true, -1))
		else:
			_buy_button(row, counter, counter.price)
	for ask: Dictionary in game.market.asks:
		if ask.who == CardUniverse.PLAYER_OWNER:
			var combo := game.universe.combination_of(ask.card)
			var row := _row("%s\nYou are asking $%d" % [
					CollectorMarket.combo_title(combo), ask.price], combo)
			_button(row, "Withdraw", _withdraw.bind(ask.ref))
	for bid: Dictionary in game.market.bids:
		if bid.who == CardUniverse.PLAYER_OWNER:
			var row := _row("%s\nYou are bidding $%d" % [
					CollectorMarket.combo_title(bid.combo), bid.price], bid.combo)
			_button(row, "Withdraw", _withdraw.bind(bid.ref))
	if _list.get_child_count() == 0:
		_add_note("You have no offers open.")


## Accepts an offer to sell to the player, if they can still pay for it.
func _buy_button(row: HBoxContainer, offer: Dictionary, price: int) -> void:
	if offer.accepted:
		_status(row, "Buying tonight")
		_button(row, "Undo", _accept.bind(offer.ref, false, -1))
	else:
		var button := _button(row, "Buy for $%d" % price, _accept.bind(offer.ref, true, -1))
		button.disabled = game.wallet.cash - _committed() < price


func _accept(ref: int, wanted: bool, card: int) -> void:
	game.market.accept(ref, wanted, card)
	refresh()


func _withdraw(ref: int) -> void:
	game.market.withdraw(ref)
	refresh()


## Dollars already promised for tonight.
func _committed() -> int:
	var total := 0
	for ask: Dictionary in game.market.asks:
		if ask.who != CardUniverse.PLAYER_OWNER and ask.accepted:
			total += ask.price
	for counter: Dictionary in game.market.counters:
		if not counter.selling and counter.accepted:
			total += counter.price
	return total


## A card the player could hand over for a bid, not promised elsewhere. -1 if none.
func _spare_copy(bid: Dictionary) -> int:
	if bid.accepted:
		return bid.card
	var promised := game.market.bids.filter(func(other: Dictionary) -> bool:
		return other.accepted and other.who != CardUniverse.PLAYER_OWNER).map(
			func(other: Dictionary) -> int: return other.card)
	for card in game.binder.cards:
		if game.universe.combination_of(card.id) == bid.combo and card.id not in promised:
			return card.id
	return -1


func _own_ask(card: int) -> Dictionary:
	for ask: Dictionary in game.market.asks:
		if ask.card == card and ask.who == CardUniverse.PLAYER_OWNER:
			return ask
	return {}


func _guide(combo: int) -> int:
	return game.market.guide(game.universe, combo, game.calendar.day)


## A listing of a card, with the button for its chart.
func _row(text: String, combo: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	_button(row, "Chart", open_chart.bind(combo))
	_list.add_child(row)
	return row


## A labelled value with buttons to change it by each step.
func _stepper(row: HBoxContainer, title: String, value: String, change: Callable,
		steps: Array) -> void:
	var box := HBoxContainer.new()
	box.name = title
	box.add_theme_constant_override("separation", 6)
	var label := Label.new()
	label.name = "Value"
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size.x = 190.0 if title == "Finish" else 80.0
	for i in steps.size():
		if i == steps.size() / 2:
			box.add_child(label)
		var step: int = steps[i]
		var text := "%+d" % step
		if title != "Price":
			text = "<" if step < 0 else ">"
		_button(box, text, change.bind(step))
	row.add_child(box)


## A stepper of its own on the bid form.
func _picker(title: String, value: String, change: Callable) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	var label := Label.new()
	label.text = title
	label.theme_type_variation = &"Muted"
	label.custom_minimum_size.x = 70.0
	row.add_child(label)
	_stepper(row, title, value, func(step: int) -> void:
		change.call(step)
		_bid = 0
		refresh(), [-1, 1])
	_list.add_child(row)


func _status(row: HBoxContainer, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"Muted"
	row.add_child(label)


func _add_note(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"Muted"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_list.add_child(label)


static func _button(bar: Container, text: String, pressed: Callable) -> Button:
	var button := Button.new()
	button.name = text
	button.text = text
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(pressed)
	bar.add_child(button)
	return button

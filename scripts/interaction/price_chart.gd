class_name PriceChart
extends Control
## One kind of card's prices by day. The line follows actual sales only, bids and
## offers are plotted around it, and the floor is always drawn over it as a ghost.

const BACK := Color("251529")
const BORDER := Color("72506e")
const TEXT := Color("f5e6d3")
const GHOST := Color(0.96, 0.9, 0.83, 0.75)
const LINE := Color("d99a45")
const BID := Color("b79ce0")
const OFFER := Color("e27d8b")
const FONT_SIZE := 14
## Room for the price labels, the legend and the day labels.
const LEFT := 64.0
const TOP := 36.0
const RIGHT := 16.0
const BOTTOM := 26.0
## A bid or offer more than this many times the usual price is pinned to the top,
## so that one absurd asking price does not flatten the rest.
const OUTLIER := 3

## All in cents. line has a price for each day from the first.
var line := PackedInt32Array()
var floor_price := 0
## [day, cents] for each sale.
var sales: Array = []
## [day, cents, is a bid] for each bid and offer.
var quotes: Array = []
## The price at the top of the chart.
var ceiling := 100


func _init() -> void:
	custom_minimum_size = Vector2(320.0, 240.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	resized.connect(queue_redraw)


func show_card(universe: CardUniverse, market: CollectorMarket, combo: int, today: int) -> void:
	floor_price = CollectorMarket.floor_cents(universe, combo)
	line = market.price_line(universe, combo, today)
	sales = market.sales_of(universe, combo).map(
			func(sale: Array) -> Array: return [sale[0], sale[1] * 100])
	quotes = market.quotes.get(combo, []).map(
			func(quote: Array) -> Array: return [quote[0], quote[1] * 100, quote[2]])
	var highest := floor_price
	for price in line:
		highest = maxi(highest, price)
	for sale: Array in sales:
		highest = maxi(highest, sale[1])
	var asked: Array = quotes.map(func(quote: Array) -> int: return quote[1])
	asked.sort()
	if not asked.is_empty():
		var usual := maxi(highest, asked[asked.size() / 2])
		highest = maxi(highest, mini(asked.back(), usual * OUTLIER))
	ceiling = maxi(100, ceili(highest * 1.1))
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	draw_rect(Rect2(Vector2.ZERO, size), BORDER, false, 1.0)
	if line.is_empty():
		return
	var plot := Rect2(LEFT, TOP, size.x - LEFT - RIGHT, size.y - TOP - BOTTOM)
	for i in 3:
		var price := ceiling * i / 2
		var y := _y(plot, price)
		draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), Color(BORDER, 0.45))
		_text(Vector2(8.0, y + 5.0), CardUniverse.money(price))
	_text(Vector2(plot.position.x, size.y - 8.0), "Day 1")
	if line.size() > 1:
		var last := "Day %d" % line.size()
		_text(Vector2(plot.end.x - _width(last), size.y - 8.0), last)

	# Each day has its own slot across the chart.
	var slot := plot.size.x / line.size()
	var path := PackedVector2Array()
	for i in line.size():
		var y := _y(plot, line[i])
		path.append(Vector2(plot.position.x + slot * i, y))
		path.append(Vector2(plot.position.x + slot * (i + 1), y))
	draw_polyline(path, LINE, 3.0)
	var ghost := _y(plot, floor_price)
	draw_dashed_line(Vector2(plot.position.x, ghost), Vector2(plot.end.x, ghost), GHOST, 1.5, 7.0)

	for quote: Array in quotes:
		var at := Vector2(plot.position.x + slot * (quote[0] - 0.5), _y(plot, quote[1]))
		_marker(at, BID if quote[2] else OFFER, quote[2])
	for sale: Array in sales:
		var at := Vector2(plot.position.x + slot * (sale[0] - 0.5), _y(plot, sale[1]))
		draw_circle(at, 4.5, LINE)
		draw_arc(at, 4.5, 0.0, TAU, 16, TEXT, 1.0)
	_draw_legend()


func _draw_legend() -> void:
	var x := 12.0
	var y := TOP / 2.0
	draw_line(Vector2(x, y), Vector2(x + 20.0, y), LINE, 3.0)
	x = _entry(x + 26.0, "Price")
	draw_dashed_line(Vector2(x, y), Vector2(x + 22.0, y), GHOST, 1.5, 5.0)
	x = _entry(x + 28.0, "Floor %s" % CardUniverse.money(floor_price))
	draw_circle(Vector2(x + 5.0, y), 4.5, LINE)
	x = _entry(x + 16.0, "Sale")
	_marker(Vector2(x + 5.0, y), BID, true)
	x = _entry(x + 16.0, "Bid")
	_marker(Vector2(x + 5.0, y), OFFER, false)
	_entry(x + 16.0, "Offer")


## Writes a legend label and gives where the next one starts.
func _entry(x: float, text: String) -> float:
	_text(Vector2(x, TOP / 2.0 + 5.0), text)
	return x + _width(text) + 22.0


## A hollow triangle, pointing up for a bid and down for an offer.
func _marker(at: Vector2, colour: Color, is_bid: bool) -> void:
	var tip := -5.0 if is_bid else 5.0
	draw_polyline(PackedVector2Array([at + Vector2(0.0, tip), at + Vector2(5.0, -tip),
			at + Vector2(-5.0, -tip), at + Vector2(0.0, tip)]), colour, 1.5)


func _y(plot: Rect2, cents: int) -> float:
	return plot.end.y - plot.size.y * minf(float(cents) / ceiling, 1.0)


func _text(at: Vector2, text: String) -> void:
	draw_string(get_theme_default_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, TEXT)


func _width(text: String) -> float:
	return get_theme_default_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			FONT_SIZE).x

class_name CollectorMarket
extends RefCounted
## The open market of TRADING.md. Each night the other collectors may buy a
## booster from the same unopened supply as the player, keep what they want, and
## deal with one another and with the player. Nothing trades below its floor
## value or $1. No card is ever made or destroyed here.

## Collectors are card owners from this number up, in NPCS order.
const FIRST_COLLECTOR := CardUniverse.PLAYER_OWNER + 1
## The NPCs of CARD_VALUES.md: name, dollars added a day, the percentage chance
## of saving, and of choosing each price band.
const NPCS := [
	["Marty", 10, 10, [65, 25, 8, 2, 0]],
	["Grimey", 12, 45, [30, 30, 25, 10, 5]],
	["Specsie", 10, 15, [35, 25, 20, 15, 5]],
	["Lokso", 60, 20, [20, 30, 30, 15, 5]],
	["Atticus", 100, 25, [45, 35, 15, 5, 0]],
	["Verconia", 60, 65, [10, 20, 35, 25, 10]],
	["Michaelangelo", 20, 5, [75, 20, 5, 0, 0]],
	["Stix", 120, 60, [10, 15, 25, 30, 20]],
	["Penny Post", 70, 40, [25, 30, 25, 15, 5]],
	["Mr. Thirteen", 120, 75, [0, 10, 20, 25, 45]],
]
## How each one deals, in the same order. pay: the most they give, as a multiple
## of the guide value. sell: the least they take, likewise. bids: new wants a
## night. buys: the most they take from the listings a night. keep: the
## percentage of cards they hold on to. cushion: dollars they will not spend.
const TRAITS := [
	{pay = 0.65, sell = 0.9, bids = 5, buys = 6, keep = 15, cushion = 60},
	{pay = 1.8, sell = 3.0, bids = 5, buys = 5, keep = 95, cushion = 0},
	{pay = 1.0, sell = 0.8, bids = 3, buys = 3, keep = 40, cushion = 0},
	{pay = 1.5, sell = 0.8, bids = 6, buys = 6, keep = 30, cushion = 0},
	{pay = 1.0, sell = 1.1, bids = 2, buys = 3, keep = 80, cushion = 40},
	{pay = 1.1, sell = 1.6, bids = 3, buys = 3, keep = 70, cushion = 150},
	{pay = 0.8, sell = 0.5, bids = 1, buys = 1, keep = 5, cushion = 0},
	{pay = 0.9, sell = 1.2, bids = 3, buys = 3, keep = 70, cushion = 150},
	{pay = 1.1, sell = 1.2, bids = 4, buys = 4, keep = 90, cushion = 100},
	{pay = 1.0, sell = 2.0, bids = 1, buys = 1, keep = 100, cushion = 0},
]
## Michaelangelo's bills: a dollar a day more for every this many days gone by.
const BILLS_EVERY := 5
enum Npc {
	MARTY, GRIMEY, SPECSIE, LOKSO, ATTICUS, VERCONIA, MICHAELANGELO, STIX, PENNY, THIRTEEN,
}
const PRICE_BANDS := ["ABC", "DEF", "GHI", "JK", "LM"]
const STARTING_CASH := 50
## NPCs are paid on this many days, then live on what they have.
const PAY_DAYS := 100
## The scarcity premium on a card the market has not seen: a start, and a little
## more for each day since it was last seen.
const NEVER_SEEN := 0.5
const PER_DAY := 0.04
const PREMIUM_DAYS := 50
## Nights an offer stands.
const LIFE := 7
## The most cards an NPC has for sale at once.
const LIST_LIMIT := 10
## Cents an NPC needs for the cheapest pack. Below it, once pay stops, they are
## bust and sell what they have.
const BUST_BELOW := 500
## Sales at least this rare make the news.
const NOTEWORTHY := CardUniverse.Rarity.SUPER_ULTRA_RARE

var collectors := NPCS.size()
## Each NPC's money, in cents.
var cash := PackedInt32Array()
## Each collector's favourite series and finish, as [series, finish].
var tastes: Array = []
## Cards for sale: {ref, who, card, price, min, day, accepted}. min is the least
## an NPC seller will take.
var asks: Array = []
## Cards wanted: {ref, who, combo, price, max, day, accepted}. max is the most an
## NPC buyer will give.
var bids: Array = []
## NPC answers to the player's offers, good for one day: {ref, who, card,
## selling, price, accepted}. selling is true when the player would be selling.
var counters: Array = []
## [day, card ID, seller, buyer, price] for every sale.
var sales: Array = []
## Combination to every bid and offer made for it, as [day, price, is a bid].
## Kept for the price charts after the offer itself has gone.
var quotes := {}
## [day, what happened] for the news.
var events: Array = []
## Totals for the latest night: day, opened, listed, sold and expired.
var last_night := {}
## Combination to the last day a card of it was for sale or changed hands.
var seen := {}
## Card ID to who the market last saw holding it.
var known := {}
## Collector to the day they went bust.
var bust := {}

var _next_ref := 1
var _random := RandomNumberGenerator.new()
## Tonight's holdings: for each collector, combination to card IDs.
var _owned: Array[Dictionary] = []
## The player's money and cards while a night is run.
var _purse := {}
var _deals: Array = []


static func create(universe_seed: String) -> CollectorMarket:
	var market := CollectorMarket.new()
	market._random.seed = (universe_seed + " market").hash()
	for i in market.collectors:
		market.tastes.append([
			market._random.randi_range(0, CardUniverse.SERIES.length() - 1),
			market._random.randi_range(0, CardData.Finish.size() - 1)])
		market.cash.append(STARTING_CASH * 100)
	return market


static func from_data(data: Dictionary) -> CollectorMarket:
	var market := CollectorMarket.new()
	market.tastes = data.tastes
	market.collectors = data.tastes.size()
	if data.has("asks"):
		market.cash = data.cash
		for key in ["asks", "bids", "counters", "seen", "known", "bust"]:
			market.set(key, data[key])
		market._next_ref = data.next_ref
	else:
		# A save from before the open market, which counted in dollars.
		var dollars: PackedInt32Array = data.get("cash", PackedInt32Array())
		for i in market.collectors:
			market.cash.append((dollars[i] if i < dollars.size() else STARTING_CASH) * 100)
	market.sales = data.sales
	market.quotes = data.get("quotes", {})
	market.events = data.events
	market.last_night = data.last_night
	market._random.state = data.random
	return market


func to_data() -> Dictionary:
	return {tastes = tastes, cash = cash, asks = asks, bids = bids, counters = counters,
			seen = seen, known = known, bust = bust, next_ref = _next_ref, sales = sales,
			events = events, last_night = last_night, random = _random.state, quotes = quotes}


static func collector_name(card_owner: int) -> String:
	if card_owner == CardUniverse.PLAYER_OWNER:
		return "You"
	return NPCS[card_owner - FIRST_COLLECTOR][0]


static func combo_series(combo: int) -> String:
	@warning_ignore("integer_division")
	return CardUniverse.SERIES[combo / (CardUniverse.TYPES * CardUniverse.POPULATION.size())]


static func combo_finish(combo: int) -> int:
	return combo % CardUniverse.POPULATION.size()


## Such as "A-01 Gold".
static func combo_title(combo: int) -> String:
	@warning_ignore("integer_division")
	var type := combo / CardUniverse.POPULATION.size() % CardUniverse.TYPES
	return "%s-%02d %s" % [combo_series(combo), type + 1, CardData.FINISH_NAMES[combo_finish(combo)]]


static func floor_cents(universe: CardUniverse, combo: int) -> int:
	return universe.floor_value(combo_series(combo), universe.rarity[combo] as CardUniverse.Rarity)


## The lowest price in dollars a card can trade for: its floor value, or $1.
static func least(universe: CardUniverse, combo: int) -> int:
	@warning_ignore("integer_division")
	return maxi(1, (floor_cents(universe, combo) + 99) / 100)


## How far above the floor the market thinks a card stands, from how long it is
## since one was seen. It knows nothing of how many there really are.
func premium(combo: int, day: int) -> float:
	var unseen: int = day - seen.get(combo, 1)
	var wait := clampi(unseen, 0, PREMIUM_DAYS) * PER_DAY
	return wait if seen.has(combo) else NEVER_SEEN + wait


## What everyone, player included, reckons a card is worth, in dollars.
func guide(universe: CardUniverse, combo: int, day: int) -> int:
	return maxi(least(universe, combo), roundi(_value(universe, combo, day) / 100.0))


## Every sale of a kind of card, oldest first, as [day, price].
func sales_of(universe: CardUniverse, combo: int) -> Array:
	return sales.filter(func(sale: Array) -> bool:
		return universe.combination_of(sale[1]) == combo).map(
			func(sale: Array) -> Array: return [sale[0], sale[4]])


## A chart's price in cents for each day from the first to today: the last sale
## up to then, or the floor until there is one. Bids and offers never move it.
func price_line(universe: CardUniverse, combo: int, today: int) -> PackedInt32Array:
	var line := PackedInt32Array()
	var price := floor_cents(universe, combo)
	var history := sales_of(universe, combo)
	var next := 0
	for day in range(1, today + 1):
		while next < history.size() and history[next][0] <= day:
			price = history[next][1] * 100
			next += 1
		line.append(price)
	return line


## Puts one of the player's cards up for sale, replacing any offer of it.
func post_ask(universe: CardUniverse, card: int, price: int, day: int) -> void:
	asks = asks.filter(func(ask: Dictionary) -> bool: return ask.card != card)
	_add(asks, {who = CardUniverse.PLAYER_OWNER, card = card, price = maxi(1, price), min = 0,
			day = day})
	_quote(universe.combination_of(card), day, asks.back().price, false)


## Says the player wants a card, replacing any earlier bid for its kind.
func post_bid(universe: CardUniverse, combo: int, price: int, day: int) -> void:
	bids = bids.filter(func(bid: Dictionary) -> bool:
		return bid.who != CardUniverse.PLAYER_OWNER or bid.combo != combo)
	_add(bids, {who = CardUniverse.PLAYER_OWNER, combo = combo,
			price = maxi(least(universe, combo), price), max = 0, day = day})
	_quote(combo, day, bids.back().price, true)


## Takes back one of the player's offers.
func withdraw(ref: int) -> void:
	for list: Array in [asks, bids]:
		for offer: Dictionary in list:
			if offer.ref == ref and offer.who == CardUniverse.PLAYER_OWNER:
				list.erase(offer)
				return


## Accepts, or thinks better of, an NPC's ask, bid or counter. Either happens
## overnight. A bid needs the card the player is to hand over.
func accept(ref: int, wanted := true, card := -1) -> void:
	for list: Array in [asks, bids, counters]:
		for offer: Dictionary in list:
			if offer.ref == ref and offer.who != CardUniverse.PLAYER_OWNER:
				offer.accepted = wanted
				if card >= 0:
					offer.card = card


## A night's dealing. purse is the player's {cash, cards}: dollars and card IDs.
## Returns the player's deals as {card, price, bought}; the universe is already
## up to date, but the money and binder are the caller's to change.
func run_night(universe: CardUniverse, day: int, purse := {}) -> Array:
	last_night = {day = day, opened = 0, listed = 0, sold = 0, expired = 0}
	_purse = {cash = purse.get("cash", 0), cards = Array(purse.get("cards", []))}
	_deals = []
	_owned = _holdings(universe)
	_settle_player(universe, day)
	_expire(universe, day)
	_open_packs(universe, day)
	_change_tastes()
	_answer_player(universe, day)
	_sell_down(universe, day)
	_post_bids(universe, day)
	_match(universe, day)
	return _deals


func _add(list: Array, offer: Dictionary) -> void:
	offer.ref = _next_ref
	offer.accepted = false
	_next_ref += 1
	list.append(offer)


func _quote(combo: int, day: int, price: int, is_bid: bool) -> void:
	quotes.get_or_add(combo, []).append([day, price, is_bid])


func _holdings(universe: CardUniverse) -> Array[Dictionary]:
	var owned: Array[Dictionary] = []
	for i in collectors:
		owned.append({})
	for combo in CardUniverse.combination_count():
		for id in range(universe.first_id(combo), universe.first_id(combo + 1)):
			var at := universe.state[id]
			if at == CardUniverse.State.COLLECTOR or at == CardUniverse.State.LISTED:
				owned[universe.owner[id] - FIRST_COLLECTOR].get_or_add(combo, []).append(id)
	return owned


## Carries out what the player accepted during the day.
func _settle_player(universe: CardUniverse, day: int) -> void:
	for ask: Dictionary in asks.duplicate():
		if ask.accepted:
			ask.accepted = false
			_buy_for_player(universe, ask.card, ask.who, ask.price, day)
	for bid: Dictionary in bids.duplicate():
		if bid.accepted:
			bid.accepted = false
			var card := _player_copy(universe, bid.combo, bid.get("card", -1))
			if card >= 0 and cash[bid.who - FIRST_COLLECTOR] >= bid.price * 100:
				_transfer(universe, card, CardUniverse.PLAYER_OWNER, bid.who, bid.price, day)
				bids.erase(bid)
	for counter: Dictionary in counters:
		if not counter.accepted:
			continue
		if not counter.selling:
			_buy_for_player(universe, counter.card, counter.who, counter.price, day)
		elif counter.card in _purse.cards and cash[counter.who - FIRST_COLLECTOR] >= counter.price * 100:
			_transfer(universe, counter.card, CardUniverse.PLAYER_OWNER, counter.who, counter.price, day)
	counters.clear()


func _buy_for_player(universe: CardUniverse, card: int, seller: int, price: int, day: int) -> void:
	var at := universe.state[card]
	if universe.owner[card] != seller or _purse.cash < price \
			or (at != CardUniverse.State.LISTED and at != CardUniverse.State.COLLECTOR):
		return
	var combo := universe.combination_of(card)
	_transfer(universe, card, seller, CardUniverse.PLAYER_OWNER, price, day)
	# What was wanted has been had.
	bids = bids.filter(func(bid: Dictionary) -> bool:
		return bid.who != CardUniverse.PLAYER_OWNER or bid.combo != combo)


## A copy the player holds, the one asked for if it is still there. -1 if none.
func _player_copy(universe: CardUniverse, combo: int, preferred: int) -> int:
	if preferred in _purse.cards:
		return preferred
	for card: int in _purse.cards:
		if universe.combination_of(card) == combo:
			return card
	return -1


func _transfer(universe: CardUniverse, card: int, seller: int, buyer: int, price: int, day: int) -> void:
	var combo := universe.combination_of(card)
	if seller == CardUniverse.PLAYER_OWNER:
		_purse.cash += price
		_purse.cards.erase(card)
		_deals.append({card = card, price = price, bought = false})
	else:
		cash[seller - FIRST_COLLECTOR] += price * 100
		var held: Array = _owned[seller - FIRST_COLLECTOR].get(combo, [])
		held.erase(card)
		if held.is_empty():
			_owned[seller - FIRST_COLLECTOR].erase(combo)
	universe.owner[card] = buyer
	universe.discovered[card] = 1
	if buyer == CardUniverse.PLAYER_OWNER:
		_purse.cash -= price
		_purse.cards.append(card)
		_deals.append({card = card, price = price, bought = true})
		universe.state[card] = CardUniverse.State.PLAYER
		known.erase(card)
	else:
		cash[buyer - FIRST_COLLECTOR] -= price * 100
		universe.state[card] = CardUniverse.State.COLLECTOR
		_owned[buyer - FIRST_COLLECTOR].get_or_add(combo, []).append(card)
		known[card] = buyer
	universe.record(card, day, "%s bought it from %s for $%d" % [
			collector_name(buyer), collector_name(seller), price])
	asks = asks.filter(func(ask: Dictionary) -> bool: return ask.card != card)
	seen[combo] = day
	sales.append([day, card, seller, buyer, price])
	last_night.sold += 1
	if universe.rarity[combo] >= NOTEWORTHY:
		events.append([day, "%s bought %s from %s for $%d" % [
				collector_name(buyer), combo_title(combo), collector_name(seller), price]])


func _expire(universe: CardUniverse, day: int) -> void:
	for ask: Dictionary in asks.duplicate():
		if day - ask.day < LIFE:
			continue
		asks.erase(ask)
		last_night.expired += 1
		if ask.who != CardUniverse.PLAYER_OWNER:
			# Nobody wanted it, so it goes back to Card - S - Mart.
			_recycle(universe, ask.card, ask.who - FIRST_COLLECTOR)
	bids = bids.filter(func(bid: Dictionary) -> bool: return day - bid.day < LIFE)


## Sells an NPC's card to Card - S - Mart at its floor value. Nobody hears of it.
func _recycle(universe: CardUniverse, card: int, collector: int) -> void:
	if universe.owner[card] != FIRST_COLLECTOR + collector:
		return
	var combo := universe.combination_of(card)
	cash[collector] += floor_cents(universe, combo)
	universe.owner[card] = CardUniverse.NOBODY
	universe.state[card] = CardUniverse.State.SUPPLY
	var held: Array = _owned[collector].get(combo, [])
	held.erase(card)
	if held.is_empty():
		_owned[collector].erase(combo)


func _open_packs(universe: CardUniverse, day: int) -> void:
	for i in collectors:
		var series := _shop(universe, i, day)
		if series.is_empty():
			continue
		cash[i] -= PackRules.price(series, PackRules.Type.NPC) * 100
		for id in universe.draw(universe.supply(series), _random):
			universe.owner[id] = FIRST_COLLECTOR + i
			universe.state[id] = CardUniverse.State.COLLECTOR
			universe.discovered[id] = 1
			universe.record(id, day, "%s: Pulled from a booster" % NPCS[i][0])
			_owned[i].get_or_add(universe.combination_of(id), []).append(id)
		last_night.opened += 1
	if last_night.opened > 0 and universe.state.find(CardUniverse.State.SUPPLY) < 0:
		events.append([day, "The last booster has been opened"])


## Pays an NPC and gives the series of the one pack they buy tonight, or "".
func _shop(universe: CardUniverse, collector: int, day: int) -> String:
	# The first night starts day 2.
	if day - 1 <= PAY_DAYS:
		cash[collector] += NPCS[collector][1] * 100
	if collector == Npc.MICHAELANGELO:
		@warning_ignore("integer_division")
		var bills := (day - 1) / BILLS_EVERY * 100
		cash[collector] = maxi(0, cash[collector] - bills)
	if _is_bust(collector, day) or _saves(collector):
		return ""
	var weights: Array = NPCS[collector][3]
	var budget := _spare_cash(collector)
	var series := _pick_series(universe, weights, INF)
	if not series.is_empty() and PackRules.price(series, PackRules.Type.NPC) <= budget:
		return series
	# Out of reach or sold out: settle for one they can afford, or save after all.
	if _saves(collector):
		return ""
	return _pick_series(universe, weights, budget)


func _saves(collector: int) -> bool:
	return _random.randi_range(1, 100) <= NPCS[collector][2]


## A price band by the NPC's weights, then a series in it, from those with cards
## left which cost no more than the budget. "" if there are none.
func _pick_series(universe: CardUniverse, weights: Array, budget: float) -> String:
	var bands: Array = []
	var total := 0
	for i in PRICE_BANDS.size():
		var open := Array(PRICE_BANDS[i].split()).filter(func(series: String) -> bool:
			return PackRules.price(series, PackRules.Type.NPC) <= budget \
					and (universe == null or universe.has_supply(series)))
		if weights[i] > 0 and not open.is_empty():
			bands.append([weights[i], open])
			total += weights[i]
	if total == 0:
		return ""
	var roll := _random.randi_range(1, total)
	for band: Array in bands:
		roll -= band[0]
		if roll <= 0:
			return band[1][_random.randi_range(0, band[1].size() - 1)]
	return ""


## Lokso's favourite changes most days, often to whatever has just been selling.
func _change_tastes() -> void:
	if _random.randf() < 0.2:
		return
	var series := _random.randi_range(0, CardUniverse.SERIES.length() - 1)
	if not sales.is_empty() and _random.randf() < 0.6:
		var recent: Array = sales[_random.randi_range(maxi(0, sales.size() - 30), sales.size() - 1)]
		var combo: Variant = seen.find_key(recent[0])
		if combo != null:
			series = CardUniverse.SERIES.find(combo_series(combo))
	tastes[Npc.LOKSO][0] = series


func _value(universe: CardUniverse, combo: int, day: int) -> float:
	return floor_cents(universe, combo) * (1.0 + premium(combo, day))


## Mr. Thirteen alone knows how many of a negative card Card - S - Mart still has.
func _worth_to(universe: CardUniverse, collector: int, combo: int, day: int) -> float:
	if collector != Npc.THIRTEEN or not PackRules.is_negative(combo_finish(combo)):
		return _value(universe, combo, day)
	var left := 0
	for id in range(universe.first_id(combo), universe.first_id(combo + 1)):
		if universe.state[id] == CardUniverse.State.SUPPLY:
			left += 1
	return floor_cents(universe, combo) * (1.0 + 8.0 / (1.0 + left * left))


## How keen a collector is on another card of this kind; 0 if not at all.
func _keenness(collector: int, combo: int) -> float:
	var series := CardUniverse.SERIES.find(combo_series(combo))
	var finish := combo_finish(combo)
	var held: bool = _owned[collector].has(combo)
	match collector:
		Npc.GRIMEY:
			return 0.0 if held else 1.0
		Npc.LOKSO:
			return 1.0 if series == tastes[collector][0] else 0.0
		Npc.ATTICUS:
			if held or finish == CardData.Finish.CURSED or finish == CardData.Finish.DOUBLE_CURSED \
					or PackRules.is_negative(finish) or series >= 6:
				return 0.0
			return 1.0 if finish == CardData.Finish.STANDARD else 0.5
		Npc.STIX:
			if finish in [CardData.Finish.CURSED, CardData.Finish.DOUBLE_CURSED, CardData.Finish.DEEP_BLACK]:
				return 3.5
			return 0.0 if held else 0.4
		Npc.PENNY:
			if held or series != tastes[collector][0]:
				return 0.0
			var have := _owned[collector].keys().filter(func(other: int) -> bool:
				return combo_series(other) == combo_series(combo)).size()
			return 1.0 + 3.0 * have / (CardUniverse.TYPES * CardUniverse.POPULATION.size())
		Npc.VERCONIA:
			return 1.0 if finish >= CardData.Finish.RAINBOW else 0.4
		Npc.THIRTEEN:
			return 1.0 if PackRules.is_negative(finish) else 0.0
	return 0.5 if held and collector != Npc.MARTY else 1.0


## The most dollars a collector will give for a card tonight, 0 if they pass.
func _most(universe: CardUniverse, collector: int, combo: int, day: int) -> int:
	var keen := _keenness(collector, combo)
	if keen == 0.0:
		return 0
	var mood := _random.randf_range(0.85, 1.15)
	if collector == Npc.SPECSIE:
		mood = _random.randf_range(0.3, 3.0)
	elif collector == Npc.THIRTEEN:
		mood = _random.randf_range(0.3, 4.0)
	var most := floori(_worth_to(universe, collector, combo, day) * TRAITS[collector].pay * keen
			* mood / 100.0)
	most = mini(most, _spare_cash(collector))
	return most if most >= least(universe, combo) else 0


## The dollars a collector is prepared to part with.
func _spare_cash(collector: int) -> int:
	@warning_ignore("integer_division")
	return maxi(0, cash[collector] / 100 - TRAITS[collector].cushion)


## The fewest dollars a collector will take, or 0 if the card is not for sale.
func _fewest(universe: CardUniverse, collector: int, combo: int, day: int) -> int:
	if collector == Npc.THIRTEEN and PackRules.is_negative(combo_finish(combo)):
		return 0
	var share: float = TRAITS[collector].sell
	if _is_bust(collector, day):
		share = 0.4
	return maxi(least(universe, combo), ceili(_value(universe, combo, day) * share
			* _random.randf_range(0.9, 1.15) / 100.0))


func _is_bust(collector: int, day: int) -> bool:
	return day - 1 > PAY_DAYS and (bust.has(collector) or cash[collector] < BUST_BELOW)


## NPCs answer the player's asks and bids: they deal, counter or say nothing.
func _answer_player(universe: CardUniverse, day: int) -> void:
	for ask: Dictionary in asks.duplicate():
		if ask.who != CardUniverse.PLAYER_OWNER:
			continue
		if ask.card not in _purse.cards:
			asks.erase(ask)
			continue
		var combo := universe.combination_of(ask.card)
		seen[combo] = day
		var best := 0
		var buyer := -1
		for i in collectors:
			if _random.randf() < 0.5:
				var most := _most(universe, i, combo, day)
				# Someone without one will take it at the very least it can go for.
				if ask.price == least(universe, combo) and not _owned[i].has(combo) \
						and _keenness(i, combo) > 0.0 and _spare_cash(i) >= ask.price:
					most = maxi(most, ask.price)
				if most > best:
					best = most
					buyer = i
		if buyer < 0:
			continue
		if best >= ask.price:
			_transfer(universe, ask.card, CardUniverse.PLAYER_OWNER, FIRST_COLLECTOR + buyer,
					ask.price, day)
		elif best >= ask.price * 0.4:
			var lowball := mini(ask.price - 1,
					maxi(least(universe, combo), roundi(best * _random.randf_range(0.7, 1.0))))
			if lowball >= least(universe, combo):
				_add(counters, {who = FIRST_COLLECTOR + buyer, card = ask.card, selling = true,
						price = lowball})
				_quote(combo, day, lowball, true)

	for bid: Dictionary in bids.duplicate():
		if bid.who != CardUniverse.PLAYER_OWNER:
			continue
		var best := 0
		var card := -1
		for i in collectors:
			if _owned[i].has(bid.combo) and _random.randf() < 0.7:
				var fewest := _fewest(universe, i, bid.combo, day)
				if fewest > 0 and (card < 0 or fewest < best):
					best = fewest
					card = _owned[i][bid.combo][0]
		if card < 0:
			continue
		var seller := universe.owner[card]
		if bid.price >= best:
			_buy_for_player(universe, card, seller, bid.price, day)
		elif bid.price >= best * 0.5:
			_add(counters, {who = seller, card = card, selling = false,
					price = maxi(bid.price + 1, ceili(best * _random.randf_range(1.0, 1.4)))})
			_quote(bid.combo, day, counters.back().price, false)


## Each NPC puts spare cards on the market, or sells them to Card - S - Mart.
func _sell_down(universe: CardUniverse, day: int) -> void:
	var listed := PackedInt32Array()
	listed.resize(collectors)
	var on_sale := {}
	# A card offered to the player is held for them until they answer.
	for counter: Dictionary in counters:
		if not counter.selling:
			on_sale[counter.card] = true
	for ask: Dictionary in asks:
		on_sale[ask.card] = true
		if ask.who != CardUniverse.PLAYER_OWNER:
			listed[ask.who - FIRST_COLLECTOR] += 1
			seen[universe.combination_of(ask.card)] = day
	var wanted := {}
	for bid: Dictionary in bids:
		if bid.who != CardUniverse.PLAYER_OWNER:
			wanted.get_or_add(bid.combo, []).append(bid)

	for i in collectors:
		var desperate := _is_bust(i, day)
		if desperate and not bust.has(i):
			bust[i] = day
			events.append([day, "%s is selling everything" % NPCS[i][0]])
		for combo: int in _owned[i].keys():
			var negative := PackRules.is_negative(combo_finish(combo))
			var keeps: bool = (combo * 37 + i * 11) % 100 < TRAITS[i].keep \
					or combo_finish(combo) == tastes[i][1]
			if i == Npc.THIRTEEN:
				if negative:
					continue
				keeps = false
			var spare: Array = _owned[i][combo].slice(1 if keeps and not desperate else 0)
			for card: int in spare:
				if on_sale.has(card):
					continue
				var fewest := _fewest(universe, i, combo, day)
				var waiting: Array = wanted.get(combo, []).filter(func(bid: Dictionary) -> bool:
					return bid.who != FIRST_COLLECTOR + i and bid.max >= fewest \
							and cash[bid.who - FIRST_COLLECTOR] >= bid.max * 100)
				if fewest > 0 and not waiting.is_empty():
					var bid: Dictionary = waiting[0]
					_transfer(universe, card, FIRST_COLLECTOR + i, bid.who,
							roundi((maxi(fewest, bid.price) + bid.max) / 2.0), day)
					wanted[combo].erase(bid)
					bids.erase(bid)
				elif i != Npc.THIRTEEN and listed[i] < LIST_LIMIT * (2 if desperate else 1) \
						and _value(universe, combo, day) * TRAITS[i].sell >= 100.0:
					_list(universe, card, i, fewest, day)
					listed[i] += 1
				else:
					_recycle(universe, card, i)


func _list(universe: CardUniverse, card: int, collector: int, fewest: int, day: int) -> void:
	# They open high, and now and then absurdly so.
	var ask := fewest * _random.randf_range(1.15, 1.8)
	if _random.randf() < 0.08:
		ask = fewest * _random.randf_range(4.0, 12.0)
	if _is_bust(collector, day):
		ask = fewest
	_add(asks, {who = FIRST_COLLECTOR + collector, card = card, price = maxi(fewest, ceili(ask)),
			min = fewest, day = day})
	_quote(universe.combination_of(card), day, asks.back().price, false)
	universe.state[card] = CardUniverse.State.LISTED
	known[card] = FIRST_COLLECTOR + collector
	seen[universe.combination_of(card)] = day
	last_night.listed += 1


## Each NPC says what else they want, opening low.
func _post_bids(universe: CardUniverse, day: int) -> void:
	for i in collectors:
		if _is_bust(i, day) or (i == Npc.THIRTEEN and _random.randf() > 0.15):
			continue
		var mine := {}
		for bid: Dictionary in bids:
			if bid.who == FIRST_COLLECTOR + i:
				mine[bid.combo] = true
		var wanted: int = TRAITS[i].bids
		for attempt in wanted * 4:
			if wanted == 0:
				break
			var combo := _fancy(i)
			if mine.has(combo):
				continue
			var most := _most(universe, i, combo, day)
			# Specsie will sometimes stake the lot on one card.
			if i == Npc.SPECSIE and _random.randf() < 0.02:
				most = _spare_cash(i)
			if most < least(universe, combo):
				continue
			var opening := maxi(least(universe, combo), floori(most * _random.randf_range(0.4, 0.8)))
			_add(bids, {who = FIRST_COLLECTOR + i, combo = combo, price = opening, max = most,
					day = day})
			_quote(combo, day, opening, true)
			mine[combo] = true
			wanted -= 1


## A kind of card a collector might be after.
func _fancy(collector: int) -> int:
	var series := CardUniverse.SERIES.find(_pick_series(null, NPCS[collector][3], INF))
	var finish := _random.randi_range(0, CardUniverse.POPULATION.size() - 1)
	match collector:
		Npc.LOKSO, Npc.PENNY:
			series = tastes[collector][0]
		Npc.ATTICUS:
			series = _random.randi_range(0, 5)
			finish = CardData.Finish.STANDARD
		Npc.STIX:
			finish = [CardData.Finish.CURSED, CardData.Finish.DOUBLE_CURSED,
					CardData.Finish.DEEP_BLACK][_random.randi_range(0, 2)]
		Npc.THIRTEEN:
			finish = _random.randi_range(CardData.FIRST_BAD, CardData.Finish.DEEP_BLACK)
	return CardUniverse.combination(series, _random.randi_range(0, CardUniverse.TYPES - 1), finish)


## NPCs deal with one another wherever what one will give covers what another
## will take, meeting in the middle.
func _match(universe: CardUniverse, day: int) -> void:
	var buyers := range(collectors)
	_shuffle(buyers, buyers.size())
	for buyer: int in buyers:
		if _is_bust(buyer, day):
			continue
		var me := FIRST_COLLECTOR + buyer
		var offered := asks.filter(func(ask: Dictionary) -> bool:
			return ask.who != me and ask.who != CardUniverse.PLAYER_OWNER)
		_shuffle(offered, offered.size())
		var wants := {}
		for bid: Dictionary in bids:
			if bid.who == me:
				wants[bid.combo] = bid
		var bought := 0
		var browsed := 0
		for ask: Dictionary in offered:
			if bought == TRAITS[buyer].buys:
				break
			var combo := universe.combination_of(ask.card)
			var most := 0
			if wants.has(combo):
				most = mini(wants[combo].max, _spare_cash(buyer))
			elif browsed < 30:
				browsed += 1
				most = _most(universe, buyer, combo, day)
			if most < ask.min:
				continue
			var price := roundi((maxf(ask.min, most * 0.6) + mini(ask.price, most)) / 2.0)
			_transfer(universe, ask.card, ask.who, me, clampi(price, ask.min, most), day)
			if wants.has(combo):
				bids.erase(wants[combo])
				wants.erase(combo)
			bought += 1


## Puts a random choice of the items, in random order, at the front. The engine's
## own shuffle cannot be seeded for one market.
func _shuffle(items: Array, count: int) -> void:
	for i in count:
		var other := _random.randi_range(i, items.size() - 1)
		var item: Variant = items[i]
		items[i] = items[other]
		items[other] = item

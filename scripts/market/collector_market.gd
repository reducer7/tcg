class_name CollectorMarket
extends RefCounted
## The other collectors in the universe. Each night they may buy a booster from the
## same unopened supply as the player, keep what they want, list the rest and buy
## from one another. No card is ever made or destroyed here.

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
const PRICE_BANDS := ["ABC", "DEF", "GHI", "JK", "LM"]
const STARTING_CASH := 50
## NPCs are paid on this many days, then live on what they have.
const PAY_DAYS := 100
## Stand-in prices by rarity, until the market works out what cards are worth.
const PLACEHOLDER_PRICES: PackedInt32Array = [1, 3, 8, 20, 60, 250, 500, 0]
## Sales and pulls at least this rare make the news.
const NOTEWORTHY := CardUniverse.Rarity.SUPER_ULTRA_RARE

var collectors := NPCS.size()
## Each NPC's money, in dollars.
var cash := PackedInt32Array()
## The chance of keeping a new card which is not one of a collector's favourites.
var keep_chance := 0.4
## Listings each collector looks over in a night, and the most they buy.
var browses_each := 20
var buys_each := 3
## The chance of buying a listing which is wanted but not a favourite.
var buy_chance := 0.1
## Nights a card stays listed before its seller takes it back.
var listing_nights := 7

## Each collector's favourite series and finish, as [series, finish].
var tastes: Array = []
## Card ID to [day listed, price].
var listings := {}
## [day, card ID, seller, buyer, price] for every sale.
var sales: Array = []
## [day, what happened] for the news.
var events: Array = []
## Totals for the latest night: day, opened, listed, sold and expired.
var last_night := {}

var _random := RandomNumberGenerator.new()


static func create(universe_seed: String) -> CollectorMarket:
	var market := CollectorMarket.new()
	market._random.seed = (universe_seed + " market").hash()
	for i in market.collectors:
		market.tastes.append([
			market._random.randi_range(0, CardUniverse.SERIES.length() - 1),
			market._random.randi_range(0, CardData.Finish.size() - 1)])
		market.cash.append(STARTING_CASH)
	return market


static func from_data(data: Dictionary) -> CollectorMarket:
	var market := CollectorMarket.new()
	market.collectors = data.tastes.size()
	market.tastes = data.tastes
	if data.has("cash"):
		market.cash = data.cash
	else:
		market.cash.resize(market.collectors)
		market.cash.fill(STARTING_CASH)
	market.listings = data.listings
	market.sales = data.sales
	market.events = data.events
	market.last_night = data.last_night
	market._random.state = data.random
	return market


func to_data() -> Dictionary:
	return {tastes = tastes, cash = cash, listings = listings, sales = sales, events = events,
			last_night = last_night, random = _random.state}


static func collector_name(card_owner: int) -> String:
	return NPCS[card_owner - FIRST_COLLECTOR][0]


func run_night(universe: CardUniverse, day: int) -> void:
	last_night = {day = day, opened = 0, listed = 0, sold = 0, expired = 0}
	_expire_listings(universe, day)
	var owned := _collections(universe)
	_open_packs(universe, day, owned)
	_trade(universe, day, owned)


func _expire_listings(universe: CardUniverse, day: int) -> void:
	for id: int in listings.keys():
		if day - listings[id][0] >= listing_nights:
			listings.erase(id)
			universe.state[id] = CardUniverse.State.COLLECTOR
			last_night.expired += 1


## Which combinations each collector holds on to, one dictionary each.
func _collections(universe: CardUniverse) -> Array[Dictionary]:
	var owned: Array[Dictionary] = []
	for i in collectors:
		owned.append({})
	for id in universe.size():
		if universe.state[id] == CardUniverse.State.COLLECTOR:
			owned[universe.owner[id] - FIRST_COLLECTOR][universe.combination_of(id)] = true
	return owned


func _open_packs(universe: CardUniverse, day: int, owned: Array[Dictionary]) -> void:
	for i in collectors:
		var series := _shop(universe, i, day)
		if series.is_empty():
			continue
		cash[i] -= PackRules.price(series, PackRules.Type.NPC)
		for id in universe.draw(universe.supply(series), _random):
			_receive(universe, id, i, day, "Pulled from a booster")
			universe.discovered[id] = 1
			_report(universe, id, day, "%s pulled %s" % [collector_name(FIRST_COLLECTOR + i), _title(universe, id)])
			_keep_or_list(universe, id, i, day, owned[i])
		last_night.opened += 1
	if last_night.opened > 0 and universe.state.find(CardUniverse.State.SUPPLY) < 0:
		events.append([day, "The last booster has been opened"])


## Pays an NPC and gives the series of the one pack they buy tonight, or "".
func _shop(universe: CardUniverse, collector: int, day: int) -> String:
	# The first night starts day 2.
	if day - 1 <= PAY_DAYS:
		cash[collector] += NPCS[collector][1]
	if _saves(collector):
		return ""
	var weights: Array = NPCS[collector][3]
	var series := _pick_series(universe, weights, INF)
	if not series.is_empty() and PackRules.price(series, PackRules.Type.NPC) <= cash[collector]:
		return series
	# Out of reach or sold out: settle for one they can afford, or save after all.
	if _saves(collector):
		return ""
	return _pick_series(universe, weights, cash[collector])


func _saves(collector: int) -> bool:
	return _random.randi_range(1, 100) <= NPCS[collector][2]


## A price band by the NPC's weights, then a series in it, from those with cards
## left which cost no more than the budget. "" if there are none.
func _pick_series(universe: CardUniverse, weights: Array, budget: float) -> String:
	var bands: Array = []
	var total := 0
	for i in PRICE_BANDS.size():
		var open := Array(PRICE_BANDS[i].split()).filter(func(series: String) -> bool:
			return universe.has_supply(series) and PackRules.price(series, PackRules.Type.NPC) <= budget)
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


func _receive(universe: CardUniverse, id: int, collector: int, day: int, how: String) -> void:
	universe.owner[id] = FIRST_COLLECTOR + collector
	universe.state[id] = CardUniverse.State.COLLECTOR
	universe.record(id, day, "%s: %s" % [collector_name(FIRST_COLLECTOR + collector), how])


## A spare is always listed; a new card is kept by chance unless a favourite.
func _keep_or_list(universe: CardUniverse, id: int, collector: int, day: int, owned: Dictionary) -> void:
	var combo := universe.combination_of(id)
	if not owned.has(combo) and (_likes(universe, id, collector) or _random.randf() < keep_chance):
		owned[combo] = true
		return
	universe.state[id] = CardUniverse.State.LISTED
	listings[id] = [day, PLACEHOLDER_PRICES[universe.rarity_of(id)]]
	last_night.listed += 1


func _trade(universe: CardUniverse, day: int, owned: Array[Dictionary]) -> void:
	var buyers := range(collectors)
	_shuffle(buyers, buyers.size())
	for buyer: int in buyers:
		var offered := listings.keys()
		var browsed := mini(browses_each, offered.size())
		_shuffle(offered, browsed)
		var bought := 0
		for id: int in offered.slice(0, browsed):
			var seller := universe.owner[id]
			var combo := universe.combination_of(id)
			if bought == buys_each:
				break
			if seller == FIRST_COLLECTOR + buyer or owned[buyer].has(combo):
				continue
			if not _likes(universe, id, buyer) and _random.randf() >= buy_chance:
				continue
			var price: int = listings[id][1]
			listings.erase(id)
			owned[buyer][combo] = true
			_receive(universe, id, buyer, day, "Bought from %s for $%d" % [collector_name(seller), price])
			sales.append([day, id, seller, FIRST_COLLECTOR + buyer, price])
			_report(universe, id, day, "%s bought %s from %s" % [
					collector_name(FIRST_COLLECTOR + buyer), _title(universe, id), collector_name(seller)])
			bought += 1
			last_night.sold += 1


func _likes(universe: CardUniverse, id: int, collector: int) -> bool:
	return universe.series_of(id) == CardUniverse.SERIES[tastes[collector][0]] \
			or universe.finish_of(id) == tastes[collector][1]


func _report(universe: CardUniverse, id: int, day: int, what: String) -> void:
	if universe.rarity_of(id) >= NOTEWORTHY:
		events.append([day, what])


static func _title(universe: CardUniverse, id: int) -> String:
	return "%s %s (%s)" % [universe.name_of(id), CardData.FINISH_NAMES[universe.finish_of(id)],
			CardUniverse.RARITY_NAMES[universe.rarity_of(id)]]


## Puts a random choice of the items, in random order, at the front. The engine's
## own shuffle cannot be seeded for one market.
func _shuffle(items: Array, count: int) -> void:
	for i in count:
		var other := _random.randi_range(i, items.size() - 1)
		var item: Variant = items[i]
		items[i] = items[other]
		items[other] = item

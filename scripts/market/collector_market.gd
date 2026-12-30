class_name CollectorMarket
extends RefCounted
## The other collectors in the universe. Each night they open boosters from the
## same unopened supply as the player, keep what they want, list the rest and buy
## from one another. No card is ever made or destroyed here.

## Collectors are card owners from this number up: Collector A, B and so on.
const FIRST_COLLECTOR := CardUniverse.PLAYER_OWNER + 1
## Stand-in prices by rarity, until the market works out what cards are worth.
const PLACEHOLDER_PRICES: PackedInt32Array = [1, 3, 8, 20, 60, 250, 500, 0]
## Sales and pulls at least this rare make the news.
const NOTEWORTHY := CardUniverse.Rarity.SUPER_ULTRA_RARE

var collectors := 10
var packs_each := 1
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
	return market


static func from_data(data: Dictionary) -> CollectorMarket:
	var market := CollectorMarket.new()
	market.collectors = data.tastes.size()
	market.tastes = data.tastes
	market.listings = data.listings
	market.sales = data.sales
	market.events = data.events
	market.last_night = data.last_night
	market._random.state = data.random
	return market


func to_data() -> Dictionary:
	return {tastes = tastes, listings = listings, sales = sales, events = events,
			last_night = last_night, random = _random.state}


static func collector_name(card_owner: int) -> String:
	return "Collector " + char("A".unicode_at(0) + card_owner - FIRST_COLLECTOR)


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
	for pack in packs_each:
		for i in collectors:
			var cards := universe.draw(universe.supply(universe.random_series(_random)), _random)
			for id in cards:
				_receive(universe, id, i, day, "Pulled from a booster")
				universe.discovered[id] = 1
				_report(universe, id, day, "%s pulled %s" % [collector_name(FIRST_COLLECTOR + i), _title(universe, id)])
				_keep_or_list(universe, id, i, day, owned[i])
			if not cards.is_empty():
				last_night.opened += 1
	if last_night.opened > 0 and universe.state.find(CardUniverse.State.SUPPLY) < 0:
		events.append([day, "The last booster has been opened"])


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

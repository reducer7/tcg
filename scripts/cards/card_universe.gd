class_name CardUniverse
extends RefCounted
## Every physical card of one playthrough, as laid out in CARD_GUIDE.md. Cards
## are made once, by generate(); afterwards only their ownership changes. A
## card's ID gives its series, type and finish, so only what can change about it
## is stored per card.

enum State { SUPPLY, ROOM, PLAYER, COLLECTOR, LISTED, IN_TRANSIT, CONFISCATED, UNOPENED }
enum Rarity {
	COMMON, RARE, SUPER_RARE, ULTRA_RARE, SUPER_ULTRA_RARE, SUPER_DUPER_ULTRA_RARE,
	SINGLE_ISSUE, UNKNOWN,
}

const RARITY_NAMES: PackedStringArray = [
	"Common", "Rare", "Super rare", "Ultra rare", "Super ultra rare",
	"Super duper ultra rare", "Single issue", "Unknown"]
## The share of all cards given to each rarity, as "1 in N", rarest first.
## Common is whatever is left.
const RARITY_ODDS := [
	[Rarity.SUPER_DUPER_ULTRA_RARE, 2041.0],
	[Rarity.SUPER_ULTRA_RARE, 222.0],
	[Rarity.ULTRA_RARE, 40.0],
	[Rarity.SUPER_RARE, 14.0],
	[Rarity.RARE, 5.0],
]
const SERIES := "ABCDEFGHIJKLM"
const TYPES := 13
## Mean copies and the most it can vary by, in CardData.Finish order.
const POPULATION := [
	[200, 10], [20, 10], [20, 10], [15, 5], [20, 10], [15, 5], [6, 3], [2, 1],
	[10, 5], [10, 5], [5, 2], [5, 2], [10, 5], [10, 5], [1, 0], [1, 0],
]
const CARDS_PER_PACK := 10
const NOBODY := 0
const PLAYER_OWNER := 1
## Booster price of each series in dollars, and the share of it which resale
## returns, from CARD_VALUES.md.
const PACK_PRICES: PackedInt32Array = [5, 8, 13, 21, 34, 55, 89, 144, 233, 377, 610, 987, 1597]
const RETURN_PERCENT: PackedInt32Array = [75, 77, 79, 81, 83, 85, 87, 89, 91, 93, 95, 97, 99]
## A series' value is split evenly between this many rarities.
const RARITY_GROUPS := 7

## Copies of each series, type and finish, and the rarity that gave it.
var population := PackedInt32Array()
var rarity := PackedByteArray()
## One entry for each physical card.
var owner := PackedByteArray()
var state := PackedByteArray()
var discovered := PackedByteArray()
var condition := PackedByteArray()
## Card ID to a list of [day, what happened], for cards anything has happened to.
var history := {}

var _random := RandomNumberGenerator.new()
## The ID of the first card of each combination, then the number of cards.
var _first := PackedInt32Array()
## Series index to the floor value of each rarity in it, once worked out.
var _floors := {}


static func combination_count() -> int:
	return SERIES.length() * TYPES * POPULATION.size()


static func combination(series: int, type: int, finish: int) -> int:
	return (series * TYPES + type) * POPULATION.size() + finish


static func generate(universe_seed: String) -> CardUniverse:
	var universe := CardUniverse.new()
	var random := universe._random
	random.seed = universe_seed.to_int() if universe_seed.is_valid_int() else universe_seed.hash()
	universe.population.resize(combination_count())
	for i in combination_count():
		var bounds: Array = POPULATION[i % POPULATION.size()]
		universe.population[i] = maxi(1, _bounded_normal(random, bounds[0], bounds[1]))
	universe._number_cards()
	universe._assign_rarity()
	var count := universe.size()
	universe.owner.resize(count)
	universe.state.resize(count)
	universe.discovered.resize(count)
	universe.condition.resize(count)
	universe.condition.fill(100)
	return universe


static func from_data(data: Dictionary) -> CardUniverse:
	var universe := CardUniverse.new()
	universe.population = data.population
	universe.rarity = data.rarity
	universe.owner = data.owner
	universe.state = data.state
	universe.discovered = data.discovered
	universe.condition = data.condition
	universe.history = data.history
	universe._random.state = data.random
	universe._number_cards()
	return universe


func to_data() -> Dictionary:
	return {population = population, rarity = rarity, owner = owner, state = state,
			discovered = discovered, condition = condition, history = history, random = _random.state}


func size() -> int:
	return _first[-1]


func first_id(combo: int) -> int:
	return _first[combo]


func combination_of(id: int) -> int:
	return _first.bsearch(id, false) - 1


func finish_of(id: int) -> int:
	return combination_of(id) % POPULATION.size()


func series_of(id: int) -> String:
	@warning_ignore("integer_division")
	return SERIES[combination_of(id) / (TYPES * POPULATION.size())]


## Such as "A-01".
func name_of(id: int) -> String:
	@warning_ignore("integer_division")
	var type := combination_of(id) / POPULATION.size() % TYPES
	return "%s-%02d" % [series_of(id), type + 1]


func rarity_of(id: int) -> Rarity:
	return rarity[combination_of(id)] as Rarity


## What a card of this series and rarity can always be sold for, in cents.
func floor_value(series: String, of: Rarity) -> int:
	var index := SERIES.find(series)
	if not _floors.has(index):
		var copies := PackedInt32Array()
		copies.resize(Rarity.size())
		var from := combination(index, 0, 0)
		var to := combination(index + 1, 0, 0)
		for combo in range(from, to):
			copies[rarity[combo]] += population[combo]
		var total := _first[to] - _first[from]
		var values := PackedInt32Array()
		values.resize(Rarity.size())
		for i in Rarity.size():
			if copies[i] > 0:
				values[i] = base_value(index, total, copies[i])
		_floors[index] = values
	return _floors[index][of]


## The floor value in cents, rounded up, given how many cards the series has and
## how many of them share the card's rarity.
static func base_value(series_index: int, in_series: int, of_rarity: int) -> int:
	# Whole numbers throughout, so that rounding up is exact.
	var cents := PACK_PRICES[series_index] * in_series * RETURN_PERCENT[series_index]
	var shares := CARDS_PER_PACK * RARITY_GROUPS * of_rarity
	@warning_ignore("integer_division")
	return (cents + shares - 1) / shares


static func money(cents: int) -> String:
	@warning_ignore("integer_division")
	return "$%d.%02d" % [cents / 100, cents % 100]


## Takes a booster's cards out of a series' unopened supply and gives them to the
## player.
func open_pack(day: int, series: String, type := PackRules.Type.NPC) -> PackedInt32Array:
	var picked := PackRules.draw(self, PackRules.pool(self, series, type), type, _random)
	for id in picked:
		claim(id, day, "Pulled from a booster")
	return picked


## Chooses the cards of a pack the player has bought and sets them aside until it
## is opened.
func reserve_pack(day: int, series: String, type: PackRules.Type) -> PackedInt32Array:
	var picked := PackRules.draw(self, PackRules.pool(self, series, type), type, _random)
	for id in picked:
		state[id] = State.UNOPENED
		owner[id] = PLAYER_OWNER
		record(id, day, "Sealed in a booster you bought")
	return picked


## Chooses a booster's cards from the supply given, the rarest last, with a Rare
## or better while there is any. Nothing changes hands.
func draw(from: PackedInt32Array, random: RandomNumberGenerator) -> PackedInt32Array:
	var rare := func(id: int) -> bool: return rarity_of(id) != Rarity.COMMON
	var picked: Array = []
	for attempt in 100:
		picked = _pick(from, CARDS_PER_PACK, random)
		if picked.any(rare):
			break
	if not picked.is_empty() and not picked.any(rare):
		# Rares have all but run out, so one is put in by hand.
		var rares := Array(from).filter(rare)
		if not rares.is_empty():
			picked[0] = rares[random.randi_range(0, rares.size() - 1)]
	picked.sort_custom(func(a: int, b: int) -> bool:
		if rarity_of(a) != rarity_of(b):
			return rarity_of(a) < rarity_of(b)
		return population[combination_of(a)] > population[combination_of(b)])
	return PackedInt32Array(picked)


## Puts a cancelled pack's cards, or ones sold back, into the unopened supply.
func release(ids: PackedInt32Array, day: int, why := "Order cancelled") -> void:
	for id in ids:
		state[id] = State.SUPPLY
		owner[id] = NOBODY
		record(id, day, why)


## Sets a Common or Rare card aside to be found lying about. -1 if none is left.
func place_in_room(day: int) -> int:
	var plain := Array(supply()).filter(func(id: int) -> bool: return rarity_of(id) <= Rarity.RARE)
	if plain.is_empty():
		return -1
	var id: int = plain[_random.randi_range(0, plain.size() - 1)]
	state[id] = State.ROOM
	record(id, day, "Left in the bedroom")
	return id


## Gives the player a card, if they do not already have it.
func claim(id: int, day: int, how := "Picked up") -> void:
	if state[id] == State.PLAYER:
		return
	state[id] = State.PLAYER
	owner[id] = PLAYER_OWNER
	discovered[id] = 1
	record(id, day, how)


## Adds to a card's history.
func record(id: int, day: int, what: String) -> void:
	if not history.has(id):
		history[id] = []
	history[id].append([day, what])


## The cards nobody has opened yet, in ID order, of one series or of them all.
func supply(series := "") -> PackedInt32Array:
	var from := 0
	var to := state.size()
	if not series.is_empty():
		var index := SERIES.find(series)
		from = _first[combination(index, 0, 0)]
		to = _first[combination(index + 1, 0, 0)]
	var found := PackedInt32Array()
	found.resize(to - from)
	var at := 0
	for id in range(from, to):
		if state[id] == State.SUPPLY:
			found[at] = id
			at += 1
	found.resize(at)
	return found


## A series which still has cards to be opened, or any once none has.
func random_series(random: RandomNumberGenerator = _random) -> String:
	var open := Array(SERIES.split()).filter(has_supply)
	if open.is_empty():
		open = Array(SERIES.split())
	return open[random.randi_range(0, open.size() - 1)]


func has_supply(series: String) -> bool:
	var index := SERIES.find(series)
	var found := state.find(State.SUPPLY, _first[combination(index, 0, 0)])
	return found >= 0 and found < _first[combination(index + 1, 0, 0)]


func _pick(from: PackedInt32Array, count: int, random: RandomNumberGenerator) -> Array:
	var picked := {}
	while picked.size() < mini(count, from.size()):
		picked[from[random.randi_range(0, from.size() - 1)]] = true
	return picked.keys()


func _number_cards() -> void:
	_first.resize(population.size() + 1)
	var next := 0
	for i in population.size():
		_first[i] = next
		next += population[i]
	_first[population.size()] = next


## A lone copy is a Single issue. The rest are ranked by how few there are, ties
## broken by chance, and each rarity takes its share of cards from the scarcest up.
func _assign_rarity() -> void:
	rarity.resize(population.size())
	var ranked: Array = []
	for i in population.size():
		if population[i] == 1:
			rarity[i] = Rarity.SINGLE_ISSUE
		else:
			ranked.append([population[i], _random.randi(), i])
	ranked.sort()
	var tier := 0
	var wanted := 0.0
	var given := 0
	for entry: Array in ranked:
		var copies: int = entry[0]
		# Move on once this combination would fall mostly outside the share.
		while tier < RARITY_ODDS.size() and given + copies / 2.0 > wanted + size() / RARITY_ODDS[tier][1]:
			wanted += size() / RARITY_ODDS[tier][1]
			tier += 1
		rarity[entry[2]] = RARITY_ODDS[tier][0] if tier < RARITY_ODDS.size() else Rarity.COMMON
		given += copies


## A normal distribution about the mean, never further from it than variation.
static func _bounded_normal(random: RandomNumberGenerator, mean: int, variation: int) -> int:
	if variation == 0:
		return mean
	var value := random.randfn(mean, variation / 2.0)
	while absf(value - mean) > variation:
		value = random.randfn(mean, variation / 2.0)
	return roundi(value)

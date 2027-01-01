class_name PackRules
extends RefCounted
## The kinds of booster pack in CARD_VALUES.md: what each costs, when it is on
## sale and how its cards are chosen.

## NPC is the basic draw, which the player cannot buy.
enum Type { NPC, STANDARD, LIGHT, PREMIUM_HOLO, SPECIAL_PASTEL, RARE_GOLD, NOIR }

const NAMES: PackedStringArray = [
	"NPC", "Standard", "Light", "Premium holo", "Special pastel", "Rare gold", "Noir"]

## Each type's price as a percentage of its series' pack price.
const PRICE_PERCENT: PackedInt32Array = [100, 80, 125, 150, 180, 300, 200]
## How many sets are drawn, the best of which becomes the pack.
const DRAWS: PackedInt32Array = [1, 1, 2, 2, 3, 4, 3]
## The type sold in each wrapper, by the name of its scene.
const DESIGNS := {
	"booster_standard": Type.STANDARD,
	"booster_light": Type.LIGHT,
	"booster_premium_holo": Type.PREMIUM_HOLO,
	"booster_special_pastel": Type.SPECIAL_PASTEL,
	"booster_rare_gold": Type.RARE_GOLD,
	"booster_noir": Type.NOIR,
}
## Outweighs any pack's floor value, in cents.
const OUTRANKS := 1000000000


static func type_of(design: PackedScene) -> Type:
	return DESIGNS.get(design.resource_path.get_file().get_basename(), Type.NPC)


## In whole dollars, rounded up.
static func price(series: String, type: Type) -> int:
	var base := CardUniverse.PACK_PRICES[CardUniverse.SERIES.find(series)]
	@warning_ignore("integer_division")
	return (base * PRICE_PERCENT[type] + 99) / 100


## Why Card - S - Mart will not sell this type today, or "" if it will.
static func locked_reason(type: Type, day: int) -> String:
	if type == Type.RARE_GOLD or type == Type.NOIR:
		# What triggers these has yet to be decided.
		return "Locked"
	if type == Type.SPECIAL_PASTEL and (day - 1) % 7 != 4:
		return "Fridays only"
	return ""


static func is_negative(finish: int) -> bool:
	return finish >= CardData.Finish.BLACK_AND_WHITE


## The cards of a series' supply which this type of pack may hold.
static func pool(universe: CardUniverse, series: String, type: Type) -> PackedInt32Array:
	var supply := universe.supply(series)
	if type != Type.STANDARD and type != Type.LIGHT:
		return supply
	return PackedInt32Array(Array(supply).filter(func(id: int) -> bool:
		return not is_negative(universe.finish_of(id))))


## The packs which can still be made, the last of them topped up with blanks.
static func packs_left(universe: CardUniverse, series: String, type: Type) -> int:
	var from := pool(universe, series, type)
	@warning_ignore("integer_division")
	var packs := (from.size() + CardUniverse.CARDS_PER_PACK - 1) / CardUniverse.CARDS_PER_PACK
	if type == Type.NOIR:
		# Each one needs a negative card.
		return mini(packs, _count(from, func(id: int) -> bool: return is_negative(universe.finish_of(id))))
	return packs


## A pack's cards from the pool, the rarest last. Fewer than ten means the rest
## are blanks. Nothing changes hands.
static func draw(universe: CardUniverse, from: PackedInt32Array, type: Type,
		random: RandomNumberGenerator) -> PackedInt32Array:
	var best := PackedInt32Array()
	var best_score := -1
	for i in DRAWS[type]:
		var picked := universe.draw(from, random)
		if type == Type.NOIR:
			picked = _with_negative(universe, from, picked, random)
		var score := _score(universe, picked, type)
		if score > best_score:
			best = picked
			best_score = score
	return best


static func _score(universe: CardUniverse, cards: PackedInt32Array, type: Type) -> int:
	if type == Type.NPC or type == Type.STANDARD:
		return 0
	var value := 0
	for id in cards:
		value += universe.floor_value(universe.series_of(id), universe.rarity_of(id))
	var first := 0
	match type:
		Type.PREMIUM_HOLO, Type.SPECIAL_PASTEL:
			first = _count(cards, func(id: int) -> bool:
				var finish := universe.finish_of(id)
				return finish != CardData.Finish.STANDARD and not is_negative(finish))
		Type.RARE_GOLD:
			first = mini(1, _count(cards, func(id: int) -> bool:
				return universe.finish_of(id) == CardData.Finish.GOLD))
		Type.NOIR:
			first = _count(cards, func(id: int) -> bool: return is_negative(universe.finish_of(id)))
	return first * OUTRANKS + value


## Draws again until there is a negative card, putting one in by hand if they
## have all but run out.
static func _with_negative(universe: CardUniverse, from: PackedInt32Array, picked: PackedInt32Array,
		random: RandomNumberGenerator) -> PackedInt32Array:
	var negative := func(id: int) -> bool: return is_negative(universe.finish_of(id))
	for attempt in 100:
		if _count(picked, negative) > 0:
			return picked
		picked = universe.draw(from, random)
	var left := Array(from).filter(negative)
	if not left.is_empty() and not picked.is_empty():
		picked[0] = left[random.randi_range(0, left.size() - 1)]
	return picked


static func _count(cards: PackedInt32Array, test: Callable) -> int:
	return Array(cards).filter(test).size()

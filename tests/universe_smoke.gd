extends SceneTree
## The finite card universe: population bounds, rarity, packs and persistence.


func _initialize() -> void:
	var started := Time.get_ticks_msec()
	var universe := CardUniverse.generate("smoke")
	print("Generated %d cards in %d ms" % [universe.size(), Time.get_ticks_msec() - started])

	var again := CardUniverse.generate("smoke")
	if universe.population != again.population or universe.rarity != again.rarity:
		return _fail("The same seed made a different universe")
	if universe.population == CardUniverse.generate("other").population:
		return _fail("Another seed made the same universe")

	var by_rarity := PackedInt32Array()
	by_rarity.resize(CardUniverse.Rarity.size())
	for i in CardUniverse.combination_count():
		var bounds: Array = CardUniverse.POPULATION[i % CardData.Finish.size()]
		var copies := universe.population[i]
		if copies < maxi(1, bounds[0] - bounds[1]) or copies > bounds[0] + bounds[1]:
			return _fail("%d copies is out of bounds" % copies)
		if (copies == 1) != (universe.rarity[i] == CardUniverse.Rarity.SINGLE_ISSUE):
			return _fail("Single issue must mean a single copy")
		by_rarity[universe.rarity[i]] += copies
		var first := universe.first_id(i)
		for id in [first, first + copies - 1]:
			if universe.combination_of(id) != i:
				return _fail("A card ID led to the wrong card")
	for i in by_rarity.size():
		print("  %s: %d cards" % [CardUniverse.RARITY_NAMES[i], by_rarity[i]])
	for entry: Array in CardUniverse.RARITY_ODDS:
		if absf(by_rarity[entry[0]] - universe.size() / entry[1]) > 40.0:
			return _fail("%s did not get its share" % CardUniverse.RARITY_NAMES[entry[0]])

	var room := universe.place_in_room(1)
	if universe.rarity_of(room) > CardUniverse.Rarity.RARE or universe.state[room] != CardUniverse.State.ROOM:
		return _fail("The room card was not a Common or Rare set aside")

	var seen := {room: true}
	started = Time.get_ticks_msec()
	for pack in 20:
		var cards := universe.open_pack(1, "C")
		if Array(cards).any(func(id: int) -> bool: return universe.series_of(id) != "C"):
			return _fail("A pack mixed its series")
		var ranks := Array(cards).map(universe.rarity_of)
		var sorted := ranks.duplicate()
		sorted.sort()
		if cards.size() != CardUniverse.CARDS_PER_PACK or ranks != sorted or ranks[-1] == CardUniverse.Rarity.COMMON:
			return _fail("A pack was not ten cards, rarest last, with a Rare or better: %s" % [ranks])
		for id in cards:
			if seen.has(id) or universe.state[id] != CardUniverse.State.PLAYER:
				return _fail("A card was dealt twice or not handed over")
			seen[id] = true
	print("Opened 20 packs, %d ms each" % ((Time.get_ticks_msec() - started) / 20))

	var loaded := CardUniverse.from_data(bytes_to_var(var_to_bytes(universe.to_data())))
	if loaded.state != universe.state or loaded.size() != universe.size() \
			or loaded.open_pack(2, "A") != universe.open_pack(2, "A"):
		return _fail("A loaded universe did not carry on where it left off")

	# The end of the supply: short packs, then nothing, and nothing dealt twice.
	universe.state.fill(CardUniverse.State.PLAYER)
	for id in 4:
		universe.state[id] = CardUniverse.State.SUPPLY
	if universe.random_series() != "A" or universe.has_supply("B") or universe.open_pack(3, "A").size() != 4 \
			or not universe.open_pack(3, "A").is_empty() or universe.place_in_room(3) != -1:
		return _fail("Running out of cards was not handled")

	print("Universe smoke test passed")
	quit()


func _fail(message: String) -> void:
	push_error(message)
	quit(1)

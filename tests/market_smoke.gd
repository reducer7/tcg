extends SceneTree
## The nightly collector market: finite supply, ownership, trading, replay and
## running out.


func _initialize() -> void:
	var universe := CardUniverse.generate("smoke")
	var market := CollectorMarket.create("smoke")
	var room := universe.place_in_room(1)
	var mine := universe.open_pack(1, "A")
	var total := universe.size()
	var supply := universe.state.count(CardUniverse.State.SUPPLY)

	var started := Time.get_ticks_msec()
	var opened := 0
	for day in range(2, 32):
		market.run_night(universe, day)
		opened += market.last_night.opened
		if market.last_night.opened > 10 or Array(market.cash).any(func(left: int) -> bool: return left < 0):
			return _fail("An NPC bought more than one pack, or one they could not afford")
	if opened < 100 or opened == 300:
		return _fail("NPCs did not sometimes buy and sometimes save: %d packs" % opened)
	print("30 nights, %d ms each" % ((Time.get_ticks_msec() - started) / 30))
	print("  %d listed, %d sales, %d news" % [market.listings.size(), market.sales.size(), market.events.size()])

	if universe.size() != total or universe.state.count(CardUniverse.State.SUPPLY) != supply - opened * 10:
		return _fail("The nights did not use up exactly the cards they opened")
	if universe.state[room] != CardUniverse.State.ROOM or Array(mine).any(func(id: int) -> bool:
			return universe.owner[id] != CardUniverse.PLAYER_OWNER):
		return _fail("The market touched the player's or the bedroom's cards")
	if market.sales.is_empty() or universe.state.count(CardUniverse.State.LISTED) != market.listings.size():
		return _fail("Listings and sales did not happen or do not match the cards")
	for id: int in market.listings:
		if universe.state[id] != CardUniverse.State.LISTED or universe.owner[id] < CollectorMarket.FIRST_COLLECTOR \
				or 31 - market.listings[id][0] >= market.listing_nights:
			return _fail("A listing was wrong or outstayed its time")
	for sale: Array in market.sales:
		if sale[2] == sale[3]:
			return _fail("A collector bought from themselves")

	# Replay: the same seed, and a save part way, both give the same nights.
	var again := CardUniverse.generate("smoke")
	var replay := CollectorMarket.create("smoke")
	again.place_in_room(1)
	again.open_pack(1, "A")
	for day in range(2, 17):
		replay.run_night(again, day)
	again = CardUniverse.from_data(bytes_to_var(var_to_bytes(again.to_data())))
	replay = CollectorMarket.from_data(bytes_to_var(var_to_bytes(replay.to_data())))
	for day in range(17, 32):
		replay.run_night(again, day)
	if again.state != universe.state or again.owner != universe.owner or replay.sales != market.sales:
		return _fail("The same seed did not replay the same market")

	universe.state.fill(CardUniverse.State.PLAYER)
	for id in 25:
		universe.state[id] = CardUniverse.State.SUPPLY
	market.listings.clear()
	for day in range(32, 52):
		market.run_night(universe, day)
	if universe.state.count(CardUniverse.State.SUPPLY) != 0 or market.last_night.opened != 0 \
			or market.events.filter(func(event: Array) -> bool:
				return event[1] == "The last booster has been opened").size() != 1:
		return _fail("Running out of supply was not handled")

	print("Market smoke test passed")
	quit()


func _fail(message: String) -> void:
	push_error(message)
	quit(1)

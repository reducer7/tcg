extends SceneTree
## The open market: finite supply, ownership, trading, the player's offers,
## replay and running out.


func _initialize() -> void:
	var universe := CardUniverse.generate("smoke")
	var market := CollectorMarket.create("smoke")
	var room := universe.place_in_room(1)
	var mine := universe.open_pack(1, "A")
	var total := universe.size()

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
	print("  %d asks, %d bids, %d sales" % [market.asks.size(), market.bids.size(), market.sales.size()])

	if universe.size() != total:
		return _fail("The market made or destroyed cards")
	if universe.state[room] != CardUniverse.State.ROOM or Array(mine).any(func(id: int) -> bool:
			return universe.owner[id] != CardUniverse.PLAYER_OWNER):
		return _fail("The market touched the player's or the bedroom's cards")
	if market.sales.is_empty() or universe.state.count(CardUniverse.State.LISTED) != market.asks.size():
		return _fail("Asks and sales did not happen or do not match the cards")
	for ask: Dictionary in market.asks:
		if universe.state[ask.card] != CardUniverse.State.LISTED or universe.owner[ask.card] != ask.who \
				or ask.price < ask.min or ask.min < 1 or 31 - ask.day >= CollectorMarket.LIFE:
			return _fail("An ask was wrong or outstayed its time")
	for sale: Array in market.sales:
		if sale[2] == sale[3] or sale[4] < CollectorMarket.least(universe, universe.combination_of(sale[1])):
			return _fail("A collector bought from themselves, or below the minimum")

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

	# The player buys what is asked, and nothing happens without the money.
	var ask: Dictionary = market.asks[0]
	var bought: int = ask.card
	market.accept(ask.ref)
	var deals := market.run_night(universe, 32, {cash = ask.price - 1, cards = mine})
	if deals.any(func(deal: Dictionary) -> bool: return deal.card == bought):
		return _fail("The player bought a card they could not pay for")
	ask = market.asks[0]
	bought = ask.card
	market.accept(ask.ref)
	deals = market.run_night(universe, 33, {cash = ask.price, cards = mine})
	if not deals.has({card = bought, price = ask.price, bought = true}) \
			or universe.owner[bought] != CardUniverse.PLAYER_OWNER \
			or universe.state[bought] != CardUniverse.State.PLAYER:
		return _fail("The player's accepted purchase was not made")

	# Their own card, asked at $1, is taken up; asked absurdly high it is not.
	market.post_ask(universe, bought, 100000, 33)
	market.post_ask(universe, mine[0], 1, 33)
	var cheap := universe.combination_of(mine[0])
	var sold := false
	for day in range(34, 40):
		for deal: Dictionary in market.run_night(universe, day, {cash = 0, cards = [bought, mine[0]]}):
			if deal.card == bought:
				return _fail("Someone paid an absurd price")
			sold = sold or deal.card == mine[0]
		if sold:
			break
	if not sold and CollectorMarket.least(universe, cheap) == 1:
		return _fail("Nobody bought a card asked at $1")

	# A bid far over the odds is filled by someone who holds the card.
	var wanted: int = market.asks.filter(func(offer: Dictionary) -> bool:
		return offer.who != CardUniverse.PLAYER_OWNER)[0].card
	var combo := universe.combination_of(wanted)
	market.post_bid(universe, combo, 0, 40)
	if market.bids.back().price < 1:
		return _fail("A bid under $1 was allowed")
	market.post_bid(universe, combo, 10000, 40)
	var got := false
	for day in range(40, 46):
		for deal: Dictionary in market.run_night(universe, day, {cash = 20000, cards = []}):
			got = got or (deal.bought and universe.combination_of(deal.card) == combo)
		if got:
			break
	if not got:
		return _fail("A generous bid went unanswered")

	# Charts: bids and offers are kept, but only a sale moves the price.
	var chart := CollectorMarket.create("chart")
	var floor_price := CollectorMarket.floor_cents(universe, combo)
	chart.post_bid(universe, combo, 500, 2)
	chart.post_ask(universe, wanted, 900, 3)
	if chart.quotes[combo] != [[2, maxi(500, CollectorMarket.least(universe, combo)), true], [3, 900, false]] \
			or chart.price_line(universe, combo, 3) != PackedInt32Array([floor_price, floor_price, floor_price]):
		return _fail("Bids and offers were not recorded, or moved the price")
	chart.sales = [[2, wanted, 0, 1, 7], [2, wanted, 1, 2, 8], [4, wanted, 2, 3, 6]]
	if chart.price_line(universe, combo, 5) != PackedInt32Array([floor_price, 800, 800, 600, 600]):
		return _fail("The price did not follow the last sale")
	if CollectorMarket.from_data(bytes_to_var(var_to_bytes(chart.to_data()))).quotes != chart.quotes:
		return _fail("Bids and offers were not saved")

	if market.premium(combo, 100) >= market.premium(-1, 100):
		return _fail("A card never seen did not carry a premium")

	universe.state.fill(CardUniverse.State.PLAYER)
	for id in 25:
		universe.state[id] = CardUniverse.State.SUPPLY
		universe.owner[id] = CardUniverse.NOBODY
	market = CollectorMarket.create("smoke")
	for day in range(2, 22):
		market.run_night(universe, day)
	if market.events.filter(func(event: Array) -> bool:
			return event[1] == "The last booster has been opened").size() < 1:
		return _fail("Running out of supply was not handled")

	print("Market smoke test passed")
	quit()


func _fail(message: String) -> void:
	push_error(message)
	quit(1)

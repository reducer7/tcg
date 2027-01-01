extends SceneTree
## Runs the NPCs against one another to check the balance in TRADING.md:
## godot --headless --path . --script res://tests/market_sim.gd -- [days] [seeds]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var days := int(args[0]) if args.size() > 0 else 200
	var seeds := int(args[1]) if args.size() > 1 else 3
	var count := CollectorMarket.NPCS.size()
	var busts := PackedInt32Array()
	busts.resize(count)
	var totals: Array = []
	for i in count:
		totals.append([0, 0, 0, 0])

	for run in seeds:
		var universe := CardUniverse.generate("sim%d" % run)
		var market := CollectorMarket.create("sim%d" % run)
		var started := Time.get_ticks_msec()
		for day in range(2, days + 2):
			market.run_night(universe, day)
			if day == CollectorMarket.PAY_DAYS + 1 or day == days + 1:
				var cash := Array(market.cash).map(func(cents: int) -> int: return cents / 100)
				print("seed %d day %d cash %s" % [run, day, cash])
		var held := PackedInt32Array()
		held.resize(count)
		for id in universe.size():
			if universe.owner[id] >= CollectorMarket.FIRST_COLLECTOR:
				var i := universe.owner[id] - CollectorMarket.FIRST_COLLECTOR
				held[i] += universe.floor_value(universe.series_of(id), universe.rarity_of(id))
		for i in count:
			busts[i] += 1 if market.bust.has(i) else 0
			totals[i][0] += market.cash[i] / 100
			totals[i][1] += held[i] / 100
		var prices: Array = []
		for sale: Array in market.sales:
			totals[sale[2] - CollectorMarket.FIRST_COLLECTOR][2] += 1
			totals[sale[3] - CollectorMarket.FIRST_COLLECTOR][3] += 1
			prices.append(sale[4])
		prices.sort()
		print("seed %d: %d sales (median $%d), %d asks, %d bids, bust %s, %d ms a night" % [
				run, prices.size(), prices[prices.size() / 2] if prices.size() > 0 else 0,
				market.asks.size(), market.bids.size(), market.bust,
				(Time.get_ticks_msec() - started) / days])

	print("\n%-14s %8s %8s %7s %7s %s" % ["NPC", "cash $", "cards $", "sold", "bought", "bust"])
	for i in count:
		print("%-14s %8d %8d %7d %7d %d/%d" % [CollectorMarket.NPCS[i][0], totals[i][0] / seeds,
				totals[i][1] / seeds, totals[i][2] / seeds, totals[i][3] / seeds, busts[i], seeds])
	quit()

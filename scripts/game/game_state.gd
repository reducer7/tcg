class_name GameState
extends Node
## Holds the playthrough's card universe, gathers everything which changes in the
## bedroom into a save, and puts it back. The game is saved when it is started
## and each time the player wakes. It must come last in the scene, so that
## everything it sets is ready.

const FLOAT_SHADER := preload("res://shaders/float_text.gdshader")
const TURN_TIME := 0.8
const GAME_OVER_FADE_DURATION := 4.2
const EVICTION_STEP_BACK := 0.8
const EVICTION_STEP_DURATION := 1.0

@export var player: CharacterBody3D
@export var calendar: DeskCalendar
@export var wallet: CashLabel
@export var shelf: BoosterShelf
@export var binder: CardBinder
@export var delivery: Delivery
@export var door: DoorInteractable
@export var bed: SleepInteractable
@export var announcement: DayAnnouncement
@export var rent_reminder: Label3D

## The seed this playthrough's universe was generated from.
var universe_seed := ""
var universe: CardUniverse
var market: CollectorMarket
var rent := RentLedger.new()
## The player's booster orders, oldest first: {day, type, series, price, cards,
## cancelled}.
var orders: Array = []
## Card - S - Mart's ledger of what it has bought from the player, oldest first:
## {day, cards, cents, paid}.
var sales: Array = []
## Cents owed to the player, too few to have been paid out.
var credit := 0
## Set on eviction, after which no more days pass.
var game_over := false
## Said once the new day has been announced, with the player turned to the door.
var _door_line := ""

## Every card and booster pack lying about at the start.
var _pickups: Array[NodePath] = []
## Which card of the universe each card pickup is, by its path.
var _room_cards := {}
## Card name to the viewport drawing its face.
var _faces := {}


func _ready() -> void:
	for node in get_parent().find_children("*", "Area3D", true, false):
		if node is CardPickup or node is BoosterPickup:
			_pickups.append(get_parent().get_path_to(node))
	bed.woke.connect(_after_sleep)
	rent.changed.connect(_sync_rent_visuals)
	rent.knock.connect(func() -> void: _door_line = "A knock at the door.")
	announcement.finished.connect(_look_to_door)
	# Money which moved overnight is shown once the HUD is back.
	announcement.finished.connect(wallet.show_changes)
	binder.added.connect(func(card: CardData) -> void:
		universe.claim(card.id, calendar.day))
	binder.for_sale_changed.connect(func() -> void:
		delivery.set_sale(not binder.for_sale.is_empty()))
	if SaveGame.pending.is_empty():
		_start()
	else:
		apply(SaveGame.pending)
		SaveGame.pending = {}
	_sync_rent_visuals()


## A card of the universe, ready to be shown.
func make_card(id: int) -> CardData:
	var card := CardData.new()
	card.id = id
	card.series = universe.series_of(id)
	card.card_name = universe.name_of(id)
	card.finish = universe.finish_of(id) as CardData.Finish
	card.rarity = universe.rarity_of(id)
	card.value = universe.floor_value(card.series, universe.rarity_of(id))
	if not _faces.has(card.card_name):
		var view := CardFace.make(card.card_name)
		add_child(view)
		_faces[card.card_name] = view
	card.art = _faces[card.card_name].get_texture()
	return card


## A booster bought today, its cards already chosen.
func order_pack(design: PackedScene, series: String) -> Booster:
	var pack := Booster.make(design, series)
	pack.cards = universe.reserve_pack(calendar.day, series, PackRules.type_of(design))
	return pack


## Orders a booster for delivery tomorrow and takes the money for it.
func buy_pack(design: PackedScene, series: String, price: int) -> void:
	var pack := order_pack(design, series)
	pack.price = price
	pack.ordered = calendar.day
	delivery.packs_on_order.append(pack)
	orders.append({day = calendar.day, type = PackRules.type_of(design), series = series,
			price = price, cards = pack.cards, cancelled = false})
	wallet.cash -= price


## An order is on the way, and can be cancelled, only on the day it was made.
func is_on_the_way(order: Dictionary) -> bool:
	return not order.cancelled and order.day == calendar.day


func cancel_order(order: Dictionary) -> void:
	if not is_on_the_way(order):
		return
	for pack in delivery.packs_on_order:
		if pack.cards == order.cards:
			delivery.packs_on_order.erase(pack)
			universe.release(pack.cards, calendar.day)
			order.cancelled = true
			wallet.cash += order.price
			return


## Card - S - Mart collects the cards marked for sale and pays their floor value
## in whole dollars, holding on to the change for next time.
func sell_marked() -> void:
	if binder.for_sale.is_empty():
		return
	var cents := binder.sale_value()
	var ids := PackedInt32Array()
	for card: CardData in binder.for_sale.duplicate():
		ids.append(card.id)
		binder.remove(card)
		if not binder.sold.any(func(other: CardData) -> bool: return other.id == card.id):
			binder.sold.append(card)
	universe.release(ids, calendar.day, "Sold to Card - S - Mart")
	var total := credit + cents
	@warning_ignore("integer_division")
	var paid := total / 100
	credit = total % 100
	sales.append({day = calendar.day, cards = ids, cents = cents, paid = paid})
	wallet.cash += paid
	wallet.note_change(paid)


## A booster's cards, which are the player's from now on.
func draw_pack(pack: Booster) -> Array[CardData]:
	var ids := pack.cards
	if ids.is_empty():
		ids = universe.open_pack(calendar.day, pack.series, PackRules.type_of(pack.design))
	var cards: Array[CardData] = []
	for id in ids:
		universe.claim(id, calendar.day, "Pulled from a booster")
		cards.append(make_card(id))
	return cards


func _start() -> void:
	universe_seed = SaveGame.new_seed
	if universe_seed.is_empty():
		var random := RandomNumberGenerator.new()
		random.randomize()
		universe_seed = str(random.randi())
	universe = CardUniverse.generate(universe_seed)
	market = CollectorMarket.create(universe_seed)
	for path in _pickups:
		if get_parent().get_node(path) is CardPickup:
			_room_cards[path] = universe.place_in_room(calendar.day)
	_lay_out_cards()
	save()


func _lay_out_cards() -> void:
	for path: NodePath in _room_cards:
		var pickup: CardPickup = get_parent().get_node_or_null(path)
		if pickup and not pickup.is_queued_for_deletion():
			pickup.set_card(make_card(_room_cards[path]))


func save() -> void:
	if SaveGame.slot == 0:
		return
	var error := SaveGame.write(SaveGame.slot, capture())
	if error != OK:
		OS.alert("The game could not be saved: %s" % error_string(error), "Holo Dread")


func capture() -> Dictionary:
	var camera: Camera3D = player.get_node("Camera3D")
	return {
		seed = universe_seed,
		saved_at = Time.get_datetime_string_from_system(false, true),
		day = calendar.day,
		cash = wallet.cash,
		rent = rent.to_data(),
		position = player.position,
		yaw = player.rotation.y,
		pitch = camera.rotation.x,
		door_open = door.is_open,
		shelf = _saved(shelf.get_packs()),
		universe = universe.to_data(),
		market = market.to_data(),
		cards = binder.cards.map(func(card: CardData) -> int: return card.id),
		room_cards = _room_cards,
		taken = _pickups.filter(func(path: NodePath) -> bool:
			var pickup := get_parent().get_node_or_null(path)
			return not pickup or pickup.is_queued_for_deletion()),
		on_order = _saved(delivery.packs_on_order),
		orders = orders,
		sales = sales,
		credit = credit,
		sold = binder.sold.map(func(card: CardData) -> int: return card.id),
		parcels = delivery.get_parcels().map(_saved),
		slips = delivery.get_slips(),
		boxes_outside = delivery.boxes_outside,
	}


func apply(data: Dictionary) -> void:
	universe_seed = data.seed
	calendar.day = data.day
	wallet.cash = data.cash
	var rent_data: Dictionary = data.get("rent", {})
	if not data.has("rent"):
		rent_data.next_due_day = calendar.day + (7 - calendar.day % 7)
	rent.load_data(rent_data)
	player.position = data.position
	player.rotation.y = data.yaw
	(player.get_node("Camera3D") as Camera3D).rotation.x = data.pitch
	door.set_open(data.door_open)
	shelf.set_packs(_boosters(data.shelf))
	universe = CardUniverse.from_data(data.universe)
	market = CollectorMarket.from_data(data.market)
	binder.cards.assign(data.cards.map(make_card))
	var taken := universe.state.find(CardUniverse.State.CONFISCATED)
	while taken >= 0:
		binder.missing.append(make_card(taken))
		taken = universe.state.find(CardUniverse.State.CONFISCATED, taken + 1)
	_room_cards = data.room_cards
	for path: NodePath in data.taken:
		var pickup := get_parent().get_node_or_null(path)
		if pickup:
			# Deferred, as the bedroom is still being set up.
			pickup.queue_free()
	_lay_out_cards()
	orders = data.get("orders", [])
	sales = data.get("sales", [])
	credit = data.get("credit", 0)
	binder.sold.assign(data.get("sold", []).map(make_card))
	delivery.packs_on_order.assign(_boosters(data.on_order))
	delivery.restore(data.parcels.map(_boosters), data.get("slips", []), data.boxes_outside)


func pay_rent() -> int:
	var paid := rent.pay(calendar.day, wallet.cash)
	if paid > 0:
		wallet.cash -= paid
	return paid


## The other collectors' night, and the player's deals with them.
func trade_overnight() -> void:
	var purse := {cash = wallet.cash,
			cards = binder.cards.map(func(card: CardData) -> int: return card.id)}
	var earned := 0
	var spent := 0
	for deal: Dictionary in market.run_night(universe, calendar.day, purse):
		if deal.bought:
			spent += deal.price
			binder.add(make_card(deal.card))
		else:
			earned += deal.price
			var card: CardData = binder.cards.filter(
					func(held: CardData) -> bool: return held.id == deal.card)[0]
			binder.remove(card)
			if not binder.sold.any(func(other: CardData) -> bool: return other.id == card.id):
				binder.sold.append(card)
	wallet.cash += earned - spent
	wallet.note_change(earned)
	wallet.note_change(-spent)


func _after_sleep() -> void:
	# Before the landlord, who is welcome to the money.
	sell_marked()
	trade_overnight()
	var eviction_due := rent.advance_day(calendar.day - 1, calendar.day)
	if eviction_due:
		_resolve_eviction()
		return
	save()


func _look_to_door() -> void:
	if _door_line.is_empty():
		return
	var line := _door_line
	_door_line = ""
	var manager := announcement.interaction
	manager.show_dialogue(PackedStringArray([line]))

	var camera: Camera3D = player.get_node("Camera3D")
	# The door's origin is its hinge; aim at the middle of the closed doorway.
	var doorway: Vector3 = (door.hinge.get_parent() as Node3D).to_global(
			door.hinge.position + Vector3(-0.41, 1.2, 0.0))
	var offset := doorway - camera.global_position
	var yaw := atan2(-offset.x, -offset.z)
	var pitch := atan2(offset.y, Vector2(offset.x, offset.z).length())
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(player, "rotation:y",
			player.rotation.y + angle_difference(player.rotation.y, yaw), TURN_TIME)
	tween.tween_property(camera, "rotation:x", pitch, TURN_TIME)


func _sync_rent_visuals() -> void:
	if rent_reminder:
		rent_reminder.text = rent.reminder_text(calendar.day)
		rent_reminder.visible = not rent_reminder.text.is_empty()
	door.set_rent_notice(rent.notice_text(), rent.note())
	calendar.set_rent_markers(
		rent.rent_paid_on_calendar(calendar.day), rent.stage != RentLedger.Stage.CURRENT)


func _resolve_eviction() -> void:
	var owed := rent.collection_amount()
	var candidates: Array[CardData] = binder.cards.duplicate()
	var random := RandomNumberGenerator.new()
	random.randomize()
	var selected: Array[CardData] = []
	var selected_value := 0
	var cash_taken := mini(wallet.cash, owed)
	# On a repeat visit, cards alone stand in for cash the player is short of,
	# if there are enough of them.
	if rent.landlord_visited and cash_taken < owed:
		selected = _cards_covering(owed * 100)
		for card in selected:
			selected_value += _seizure_value(card)
		if not selected.is_empty():
			cash_taken = 0
	var needed := (owed - cash_taken) * 100
	while selected_value < needed and not candidates.is_empty():
		var card: CardData = candidates.pop_at(random.randi_range(0, candidates.size() - 1))
		selected_value += _seizure_value(card)
		selected.append(card)
	if cash_taken * 100 + selected_value >= owed * 100:
		wallet.cash -= cash_taken
		wallet.note_change(-cash_taken)
		for card in selected:
			binder.remove(card)
			binder.missing.append(card)
			# Its pocket now shows it was taken, not that an earlier copy was sold.
			binder.sold.assign(binder.sold.filter(func(other: CardData) -> bool:
				return other.card_name != card.card_name or other.finish != card.finish))
			universe.state[card.id] = CardUniverse.State.CONFISCATED
			universe.owner[card.id] = CardUniverse.NOBODY
			universe.record(card.id, calendar.day, "Confiscated by the landlord")
		door.set_open(true)
		_door_line = "You feel a draft - and that something is missing..."
		rent.reset_after_landlord(calendar.day, _describe_taken(cash_taken, selected),
				_receipt(owed, cash_taken, selected))
		_sync_rent_visuals()
		save()
		return

	game_over = true
	door.set_rent_notice("Eviction", rent.note())
	door.set_open(true)
	player.controls_enabled = false
	player.position = Vector3(2.1, 0.875, 3.8)
	player.rotation = Vector3.ZERO
	(player.get_node("Camera3D") as Camera3D).rotation = Vector3.ZERO
	var step_back := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	step_back.tween_property(player, "position:z",
			player.position.z + EVICTION_STEP_BACK, EVICTION_STEP_DURATION)
	door.slam_shut().tween_callback(_show_game_over)


## The landlord's haul, one line for the cash and each kind of card.
static func _describe_taken(cash: int, cards: Array[CardData]) -> String:
	var counts := {}
	for card in cards:
		counts[card.get_label()] = counts.get(card.get_label(), 0) + 1
	var labels := counts.keys()
	labels.sort()
	var lines := PackedStringArray()
	if cash > 0:
		lines.append("$%d cash" % cash)
	for label: String in labels:
		lines.append(label if counts[label] == 1 else "%s x%d" % [label, counts[label]])
	return "\n".join(lines)


## The same haul priced for the note on the door, dearest first.
static func _receipt(owed: int, cash: int, cards: Array[CardData]) -> Dictionary:
	var grouped := {}
	var taken := cash * 100
	for card in cards:
		var title := card.card_name if card.finish == CardData.Finish.STANDARD \
				else "%s %s" % [card.card_name, card.get_finish_name()]
		var worth := _seizure_value(card)
		var row: Array = grouped.get_or_add([title, worth], [title, 0, "", 0])
		row[1] += 1
		row[3] += worth
		taken += worth
	var rows := grouped.values()
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[3] > b[3])
	if cash > 0:
		rows.push_front(["Cash", 1, "", cash * 100])
	return {rows = rows, owed = owed * 100, taken = taken}


## What the landlord counts a card as, in cents: its floor value less 20%.
static func _seizure_value(card: CardData) -> int:
	@warning_ignore("integer_division")
	return maxi(card.value, 0) * 4 / 5


## Cards covering the amount with little to spare: the dearest are taken until
## one card can make up the rest, then the cheapest which does. Empty if the
## whole collection falls short.
func _cards_covering(cents: int) -> Array[CardData]:
	var left: Array[CardData] = binder.cards.duplicate()
	left.sort_custom(func(a: CardData, b: CardData) -> bool: return a.value < b.value)
	var taken: Array[CardData] = []
	var short := cents
	while not left.is_empty():
		for card in left:
			if _seizure_value(card) >= short:
				taken.append(card)
				return taken
		var dearest: CardData = left.pop_back()
		short -= _seizure_value(dearest)
		taken.append(dearest)
	taken.clear()
	return taken


func _show_game_over() -> void:
	player.controls_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var overlay := CanvasLayer.new()
	overlay.layer = 20
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay)

	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.0)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var panel := MenuPanel.new()
	panel.name = "GameOverPanel"
	center.add_child(panel)
	panel.hide()
	var tween := create_tween()
	tween.tween_property(shade, "color:a", 1.0, GAME_OVER_FADE_DURATION)
	tween.tween_callback(func() -> void:
		panel.show()
		panel.show_screen("Game over")
		var title := panel.get_child(0).get_child(0) as Label
		var foil := ShaderMaterial.new()
		foil.shader = FLOAT_SHADER
		foil.set_shader_parameter("yaw_amount", 0.04)
		foil.set_shader_parameter("pitch_amount", 0.08)
		foil.set_shader_parameter("bob", 1.0)
		foil.set_shader_parameter("center", title.size / 2.0)
		title.material = foil
		title.resized.connect(func() -> void: foil.set_shader_parameter("center", title.size / 2.0))
		panel.add_text("You were evicted on Day %d." % calendar.day)
		panel.add_text("Rent paid: $%d\nCards left: %d" % [rent.total_paid, binder.cards.size()])
		panel.add_button("Back to start screen", func() -> void:
			SaveGame.slot = 0
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn")))


## Each pack as [design path, series, cards].
static func _saved(packs: Array) -> Array:
	return packs.map(func(pack: Booster) -> Array:
		return [pack.design.resource_path, pack.series, pack.cards, pack.price, pack.ordered])


static func _boosters(saved: Array) -> Array[Booster]:
	var packs: Array[Booster] = []
	for entry: Array in saved:
		# A pack which has since been removed from the game is left out.
		if ResourceLoader.exists(entry[0]):
			var pack := Booster.make(load(entry[0]), entry[1])
			if entry.size() > 2:
				pack.cards = entry[2]
			if entry.size() > 4:
				pack.price = entry[3]
				pack.ordered = entry[4]
			packs.append(pack)
	return packs

class_name GameState
extends Node
## Holds the playthrough's card universe, gathers everything which changes in the
## bedroom into a save, and puts it back. The game is saved when it is started
## and each time the player wakes. It must come last in the scene, so that
## everything it sets is ready.

@export var player: CharacterBody3D
@export var calendar: DeskCalendar
@export var wallet: CashLabel
@export var shelf: BoosterShelf
@export var binder: CardBinder
@export var delivery: Delivery
@export var door: DoorInteractable
@export var bed: SleepInteractable

## The seed this playthrough's universe was generated from.
var universe_seed := ""
var universe: CardUniverse
var market: CollectorMarket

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
	bed.woke.connect(func() -> void:
		market.run_night(universe, calendar.day)
		save())
	binder.added.connect(func(card: CardData) -> void:
		universe.claim(card.id, calendar.day))
	if SaveGame.pending.is_empty():
		_start()
	else:
		apply(SaveGame.pending)
		SaveGame.pending = {}


## A card of the universe, ready to be shown.
func make_card(id: int) -> CardData:
	var card := CardData.new()
	card.id = id
	card.series = universe.series_of(id)
	card.card_name = universe.name_of(id)
	card.finish = universe.finish_of(id) as CardData.Finish
	card.rarity = universe.rarity_of(id)
	if not _faces.has(card.card_name):
		var view := CardFace.make(card.card_name)
		add_child(view)
		_faces[card.card_name] = view
	card.art = _faces[card.card_name].get_texture()
	return card


## The next booster's cards, which are the player's from now on.
func draw_pack(series: String) -> Array[CardData]:
	var cards: Array[CardData] = []
	for id in universe.open_pack(calendar.day, series):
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
	for design in delivery.test_order:
		delivery.packs_on_order.append(Booster.make(design, universe.random_series()))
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
		parcels = delivery.get_parcels().map(_saved),
		selling_full = delivery.has_sale(),
		boxes_outside = delivery.boxes_outside,
	}


func apply(data: Dictionary) -> void:
	universe_seed = data.seed
	calendar.day = data.day
	wallet.cash = data.cash
	player.position = data.position
	player.rotation.y = data.yaw
	(player.get_node("Camera3D") as Camera3D).rotation.x = data.pitch
	door.set_open(data.door_open)
	shelf.set_packs(_boosters(data.shelf))
	universe = CardUniverse.from_data(data.universe)
	market = CollectorMarket.from_data(data.market)
	binder.cards.assign(data.cards.map(make_card))
	_room_cards = data.room_cards
	for path: NodePath in data.taken:
		var pickup := get_parent().get_node_or_null(path)
		if pickup:
			# Deferred, as the bedroom is still being set up.
			pickup.queue_free()
	_lay_out_cards()
	delivery.packs_on_order.assign(_boosters(data.on_order))
	delivery.restore(data.parcels.map(_boosters), data.selling_full, data.boxes_outside)


## Each pack as [design path, series].
static func _saved(packs: Array) -> Array:
	return packs.map(func(pack: Booster) -> Array: return [pack.design.resource_path, pack.series])


static func _boosters(saved: Array) -> Array[Booster]:
	var packs: Array[Booster] = []
	for entry: Array in saved:
		# A pack which has since been removed from the game is left out.
		if ResourceLoader.exists(entry[0]):
			packs.append(Booster.make(load(entry[0]), entry[1]))
	return packs

extends SceneTree
## The menus, settings and save slots. Uses its own folder, leaving the player's
## saves and settings alone.

const FOLDER := "user://test_saves"
const SETTINGS := "user://test_settings.cfg"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_clean()
	SaveGame.folder = FOLDER
	Settings.path = SETTINGS
	Settings.mouse_sensitivity = 1.0
	Settings.invert_x = false
	Settings.invert_y = false

	var menu := await _change_to(MainMenu.GAME.get_base_dir() + "/main_menu.tscn")
	if not _button(menu, "Load Game").disabled:
		_fail("Load Game was offered with nothing saved")
		return

	_button(menu, "Settings").pressed.emit()
	(menu.find_child("Sensitivity", true, false) as HSlider).value = 2.0
	(menu.find_child("InvertY", true, false) as CheckButton).button_pressed = true
	Settings.mouse_sensitivity = 1.0
	Settings.invert_y = false
	Settings.load_file()
	if Settings.mouse_sensitivity != 2.0 or not Settings.invert_y or Settings.invert_x:
		_fail("Settings were not kept")
		return
	await _tap(KEY_ESCAPE)

	_button(menu, "New Game").pressed.emit()
	_button(menu, "Slot 2").pressed.emit()
	(menu.find_child("Seed", true, false) as LineEdit).text = "  moth  "
	_button(menu, "Start").pressed.emit()
	var bedroom := await _change_to("")
	var first := SaveGame.read(2)
	if first.is_empty() or first.day != 1 or SaveGame.exists(1):
		_fail("A new game was not saved to the slot picked")
		return
	if first.seed != "moth" or first.universe.population != CardUniverse.generate("moth").population:
		_fail("The entered seed was not used")
		return
	if not first.cards.is_empty():
		_fail("A new game did not start with an empty binder")
		return
	var game: GameState = bedroom.get_node("GameState")
	for path: String in ["CardPickups/BoxesCard", "CardPickups/SideTableCard", "CardPickups/DeskCard"]:
		var found: CardData = bedroom.get_node(path).card
		if found.rarity > CardUniverse.Rarity.RARE or game.universe.state[found.id] != CardUniverse.State.ROOM:
			_fail("A card lying about was not a Common or Rare of the universe")
			return

	bedroom.get_node("DayAnnouncement").finish()
	var player: CharacterBody3D = bedroom.get_node("Player")
	var camera: Camera3D = player.get_node("Camera3D")
	var yaw := player.rotation.y
	var pitch := camera.rotation.x
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(100, 100)
	# The headless display cannot capture the mouse, which looking around needs.
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.parse_input_event(motion)
		await process_frame
		await process_frame
		if not is_equal_approx(player.rotation.y, yaw - 0.4) or not is_equal_approx(camera.rotation.x, pitch + 0.4):
			_fail("Mouse look ignored the settings")
			return
	if not Settings.look(motion.relative).is_equal_approx(Vector2(0.4, -0.4)):
		_fail("Sensitivity or inversion was not applied")
		return

	var shelf: BoosterShelf = bedroom.get_node("BoosterShelf")
	var binder: CardBinder = bedroom.get_node("CardBinder")
	var delivery: Delivery = bedroom.get_node("Delivery")
	var door: DoorInteractable = bedroom.get_node("Door/DoorInteraction")
	bedroom.get_node("HUD/Cash").cash = 12
	shelf.store(Booster.make(load("res://assets/ours/packs/booster_noir.tscn"), "D"))
	var pickup: CardPickup = bedroom.get_node("CardPickups/DeskCard")
	var desk_card := pickup.card
	binder.add(desk_card)
	pickup.free()
	var drawn := game.draw_pack(Booster.make(load("res://assets/ours/packs/booster_standard.tscn"), "B"))
	for card in drawn:
		binder.add(card)
	var ids := binder.cards.map(func(card: CardData) -> int: return card.id)
	var side_card: CardData = bedroom.get_node("CardPickups/SideTableCard").card
	var side_id := side_card.id
	bedroom.get_node("BoosterPickup").free()
	door.set_open(true)
	player.position = Vector3(0.0, player.position.y, 1.5)
	for i in Delivery.MAX_PACKS:
		game.buy_pack(load("res://assets/ours/packs/booster_standard.tscn"), "A", 4)
	bedroom.get_node("HUD/Cash").cash = 12
	delivery.overnight()
	if SaveGame.read(2).day != 1 or SaveGame.read(2).cash != first.cash:
		_fail("The game saved before the player slept")
		return
	bedroom.get_node("SleepSpot").left()
	var saved := SaveGame.read(2)
	if saved.day != 2 or saved.cash != 12 or saved.seed != first.seed:
		_fail("Waking did not save")
		return
	var night: Dictionary = saved.market.last_night
	if night.day != 2 or night.opened < 1 or night.opened > CollectorMarket.NPCS.size():
		_fail("The other collectors did not open their packs overnight")
		return
	var shelf_count := shelf.count()
	var card_count := binder.cards.size()

	# Spending after waking is lost on quitting.
	bedroom.get_node("HUD/Cash").cash = 1
	await _tap(KEY_ESCAPE)
	var pause: PauseMenu = bedroom.get_node("PauseMenu")
	if not pause.visible or not paused:
		_fail("Escape did not pause")
		return
	await _tap(KEY_ESCAPE)
	if pause.visible or paused:
		_fail("Escape did not resume")
		return
	bedroom.get_node("DayAnnouncement").finish()
	await _tap(KEY_ESCAPE)
	_button(pause, "Quit to Menu").pressed.emit()
	_button(pause, "Quit to Menu").pressed.emit()
	menu = await _change_to("")
	if not menu is MainMenu or paused:
		_fail("Quit to Menu did not return to the main menu")
		return

	_button(menu, "Load Game").pressed.emit()
	if not _button(menu, "Slot 1").disabled:
		_fail("An empty slot could be loaded")
		return
	_button(menu, "Slot 2").pressed.emit()
	bedroom = await _change_to("")
	shelf = bedroom.get_node("BoosterShelf")
	binder = bedroom.get_node("CardBinder")
	delivery = bedroom.get_node("Delivery")
	var calendar: DeskCalendar = bedroom.get_node("DeskCalendar")
	if calendar.day != 2 or bedroom.get_node("HUD/Cash").cash != 12:
		_fail("The day and cash were not loaded")
		return
	if bedroom.get_node("DayAnnouncement/Text").text != "Tuesday, Day 2":
		_fail("The loaded day was not announced")
		return
	if shelf.count() != shelf_count or shelf.get_packs()[0].series != "D" or binder.cards.size() != card_count:
		_fail("The collection was not loaded")
		return
	game = bedroom.get_node("GameState")
	if binder.cards.map(func(card: CardData) -> int: return card.id) != ids \
			or game.universe.state[desk_card.id] != CardUniverse.State.PLAYER \
			or game.universe.population != CardUniverse.generate("moth").population \
			or bedroom.get_node("CardPickups/SideTableCard").card.id != side_id:
		_fail("The universe was not loaded as it was left")
		return
	if game.market.last_night != night or game.market.asks != saved.market.asks:
		_fail("The market was not loaded as it was left")
		return
	if bedroom.has_node("CardPickups/DeskCard") or bedroom.has_node("BoosterPickup") \
			or not bedroom.has_node("CardPickups/SideTableCard"):
		_fail("Collected pickups came back")
		return
	if not bedroom.get_node("Door/DoorInteraction").is_open \
			or bedroom.get_node("Player").position.distance_to(Vector3(0.0, 0.875, 1.5)) > 0.1:
		_fail("The door and player were not put back")
		return
	if not delivery.boxes_outside or delivery.has_sale() or delivery.get_parcels().size() != 1 \
			or delivery.get_parcels()[0].size() != Delivery.MAX_PACKS or not delivery.packs_on_order.is_empty():
		_fail("The delivery was not loaded")
		return
	var slips := delivery.get_slips()
	if slips[0].get("day") != 1 or slips[0].lines.size() != Delivery.MAX_PACKS:
		_fail("The sales slip was not loaded")
		return

	await _tap(KEY_ESCAPE)
	pause = bedroom.get_node("PauseMenu")
	_button(pause, "Fast sleep").pressed.emit()
	if pause.visible or paused or SaveGame.read(2).day != 3:
		_fail("Fast sleep did not move on to a saved new day")
		return
	bedroom.get_node("DayAnnouncement").finish()
	await _tap(KEY_ESCAPE)
	_button(pause, "Quit to Menu").pressed.emit()
	_button(pause, "Quit to Menu").pressed.emit()
	menu = await _change_to("")
	_button(menu, "New Game").pressed.emit()
	_button(menu, "Slot 2").pressed.emit()
	if SaveGame.read(2).day != 3:
		_fail("A save was overwritten without asking")
		return
	_button(menu, "Overwrite").pressed.emit()
	_button(menu, "Start").pressed.emit()
	await _change_to("")
	if SaveGame.read(2).day != 1 or SaveGame.read(2).seed == first.seed:
		_fail("Overwriting did not start a new universe")
		return

	var file := FileAccess.open(SaveGame.path(3), FileAccess.WRITE)
	file.store_string("not a save")
	file.close()
	if not SaveGame.read(3).is_empty() or SaveGame.start_saved(3):
		_fail("A damaged save was accepted")
		return

	_clean()
	print("Menu smoke test passed")
	quit()


## Waits for a change of scene, first asking for one if given a path.
func _change_to(path: String) -> Node:
	if path:
		change_scene_to_file(path)
	await scene_changed
	await physics_frame
	await physics_frame
	return current_scene


func _button(from: Node, start: String) -> Button:
	for button: Button in from.find_children("*", "Button", true, false):
		if button.text.begins_with(start):
			return button
	_fail("No button starting '%s'" % start)
	return null


func _tap(keycode: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
		await process_frame


func _clean() -> void:
	for slot in range(1, SaveGame.SLOTS + 1):
		DirAccess.remove_absolute("%s/slot_%d.save" % [FOLDER, slot])
	DirAccess.remove_absolute(FOLDER)
	DirAccess.remove_absolute(SETTINGS)


func _fail(message: String) -> void:
	push_error(message)
	_clean()
	quit(1)

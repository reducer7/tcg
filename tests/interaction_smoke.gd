extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	SaveGame.new_seed = "smoke"
	# The player's own look settings must not change what is checked.
	Settings.mouse_sensitivity = 1.0
	Settings.invert_x = false
	Settings.invert_y = false
	var bedroom: Node3D = load("res://scenes/bedroom.tscn").instantiate()
	root.add_child(bedroom)
	current_scene = bedroom
	var player: CharacterBody3D = bedroom.get_node("Player")
	var manager: InteractionManager = bedroom.get_node("Interaction")
	var announcement: DayAnnouncement = bedroom.get_node("DayAnnouncement")
	var hud: CanvasLayer = bedroom.get_node("HUD")
	var ui: CanvasLayer = bedroom.get_node("InteractionUI")
	if not announcement.visible or announcement.get_node("Text").text != "Monday, Day 1" or hud.visible or ui.visible:
		_fail("The first day was not announced with the HUD put away")
		return
	await _look(player, Vector3(2.1, 0.875, 1.2), PI)
	await _tap(KEY_E)
	if manager.state != InteractionManager.State.WALKING:
		_fail("Interaction was possible during the day announcement")
		return
	await create_timer(DayAnnouncement.FADE * 2.0 + DayAnnouncement.HOLD).timeout
	if announcement.visible or not hud.visible or not ui.visible:
		_fail("The HUD did not return after the day announcement")
		return
	var prompt: Control = bedroom.get_node("InteractionUI/Prompt")
	var dialogue: Control = bedroom.get_node("InteractionUI/Dialogue")
	var door: Node3D = bedroom.get_node("Door")
	var door_transform := door.global_transform

	await _look(player, Vector3(2.1, 0.875, 1.2), PI)
	if not prompt.visible or prompt.get_node("Text").text != "[E] Open door":
		_fail("No prompt when looking at the door")
		return
	await _look(player, Vector3(2.1, 0.875, 1.2), 0.0)
	if prompt.visible:
		_fail("Prompt stayed after looking away")
		return
	await _look(player, Vector3(2.1, 0.875, -0.2), PI)
	if prompt.visible:
		_fail("Prompt shown beyond 2.5 m")
		return

	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	wall.add_child(shape)
	wall.position = Vector3(2.1, 1.6, 2.1)
	bedroom.add_child(wall)
	await _look(player, Vector3(2.1, 0.875, 1.2), PI)
	if prompt.visible:
		_fail("Prompt shown through a solid object")
		return
	wall.free()

	await _look(player, Vector3(2.1, 0.875, 2.0), PI)
	await _tap(KEY_E)
	await create_timer(InteractionManager.STEP_TIME + DoorInteractable.DURATION + 0.2).timeout
	if manager.state != InteractionManager.State.WALKING or player.position.z > 1.7 \
			or not is_equal_approx(door.rotation.y, DoorInteractable.OPEN_ANGLE):
		_fail("The player did not step back for the door: %s" % player.position)
		return
	(bedroom.get_node("Door/DoorInteraction") as DoorInteractable).set_open(false)

	manager.show_dialogue(PackedStringArray(["I need to step back first."]))
	await process_frame
	if manager.state != InteractionManager.State.DIALOGUE or not dialogue.visible or prompt.visible:
		_fail("The dialogue did not open")
		return
	var held := player.position
	var facing := player.rotation
	_key(KEY_S, true)
	var mouse := InputEventMouseMotion.new()
	mouse.relative = Vector2(200, 0)
	Input.parse_input_event(mouse)
	for i in 30:
		await physics_frame
	_key(KEY_S, false)
	if player.position.distance_to(held) > 0.01 or not player.rotation.is_equal_approx(facing):
		_fail("Player moved or turned during dialogue")
		return

	await _tap(KEY_E)
	await _wait_for_fade()
	if manager.state != InteractionManager.State.WALKING or dialogue.visible or not prompt.visible:
		_fail("E did not dismiss the dialogue")
		return
	manager.show_dialogue(PackedStringArray(["Once more"]))
	await _tap(KEY_ESCAPE)
	await _wait_for_fade()
	if manager.state != InteractionManager.State.WALKING or dialogue.visible:
		_fail("Escape did not dismiss the dialogue")
		return

	manager.show_dialogue(PackedStringArray(["Again"]))
	await _wait_for_fade()
	manager.end_interaction()
	manager.show_dialogue(PackedStringArray(["Again"]))
	await _wait_for_fade()
	if not dialogue.visible or not is_equal_approx(dialogue.modulate.a, 1.0):
		_fail("Reopening during the fade-out hid the dialogue")
		return
	manager.end_interaction()

	manager.show_dialogue(PackedStringArray(["One", "Two"]))
	await _tap(KEY_E)
	if not dialogue.visible or dialogue.get_node("Lines/Text").text != "Two":
		_fail("Multi-line dialogue did not advance")
		return
	await _tap(KEY_E)

	_key(KEY_S, true)
	for i in 20:
		await physics_frame
	_key(KEY_S, false)
	if player.position.distance_to(held) < 0.3:
		_fail("Movement did not resume after dialogue")
		return
	if not door.global_transform.is_equal_approx(door_transform):
		_fail("The door moved")
		return

	if not await _check_views(bedroom, player, manager, prompt):
		return
	if not await _check_wardrobe(bedroom, player, manager, prompt):
		return
	if not await _check_boxes(player, manager, prompt, dialogue):
		return

	if not await _check_computer(bedroom, player, manager):
		return
	if not await _check_bed(bedroom, player, manager, prompt):
		return
	if not await _check_cards(bedroom, player, manager, prompt):
		return
	if not await _check_pickups(bedroom, player, manager, prompt):
		return
	if not await _check_boosters(bedroom, player, manager, prompt):
		return
	if not await _check_door(bedroom, player, manager, prompt):
		return
	if not await _check_delivery(bedroom, player, manager, prompt):
		return

	print("Interaction checks passed.")
	quit(0)


## The bed checks slept, so the boxes are out on the doorstep by now.
func _check_delivery(bedroom: Node3D, player: CharacterBody3D, manager: InteractionManager, prompt: Control) -> bool:
	var delivery: Delivery = bedroom.get_node("Delivery")
	var buys: Node3D = delivery.buys_box
	var selling: Node3D = delivery.selling_box
	if not delivery.boxes_outside or buys.global_position.z < 3.0 or selling.global_position.z < 3.0:
		_fail("Sleeping did not put the boxes outside")
		return false
	if buys.get_node("Contents").get_child_count() != 1 or selling.get_node("Contents").get_child_count() != 0:
		_fail("The delivery did not bring the parcel and take the sale")
		return false

	await _aim(player, Vector3(2.1, 0.875, 1.2), Vector3(2.1, 1.2, 2.71))
	await _tap(KEY_E)
	await create_timer(DoorInteractable.DURATION + 0.2).timeout
	await _aim(player, Vector3(2.1, 0.875, 2.85), delivery.selling_doorstep.position + Vector3(0.0, 0.2, 0.0))
	if prompt.get_node("Text").text != "[E] Bring inside":
		_fail("The boxes on the doorstep could not be brought inside")
		return false
	await _tap(KEY_E)
	await physics_frame
	if manager.state != InteractionManager.State.WALKING or delivery.boxes_outside \
			or not buys.position.is_zero_approx() or not selling.position.is_zero_approx() \
			or buys.get_node("Contents").get_child_count() != 1:
		_fail("Both boxes did not come inside with their contents")
		return false

	# The door is still open and the parcel unopened, so going to bed warns of both.
	bedroom.get_node("SleepSpot").interact(manager)
	var options: Control = bedroom.get_node("InteractionUI/Choice/Options")
	if manager.state != InteractionManager.State.CHOOSING or options.get_child_count() != 3 \
			or not "boosters" in options.get_child(0).text or not "door is open" in options.get_child(0).text:
		_fail("Going to bed did not warn about the parcel and the door")
		return false
	await _tap(KEY_ESCAPE)
	if manager.state != InteractionManager.State.WALKING:
		_fail("Could not back out of sleeping")
		return false
	return await _check_parcel(bedroom, player, manager, prompt)


func _check_parcel(bedroom: Node3D, player: CharacterBody3D, manager: InteractionManager, prompt: Control) -> bool:
	var delivery: Delivery = bedroom.get_node("Delivery")
	var contents: Node3D = delivery.buys_box.get_node("Contents")
	var shelf := delivery.shelf
	var stored := shelf.count()

	await _aim(player, Vector3(1.4, 0.875, 1.6), delivery.buys_box.global_position + Vector3(0.0, 0.15, 0.0))
	if prompt.get_node("Text").text != "[E] Pick up parcel":
		_fail("The parcel could not be picked up: %s" % prompt.get_node("Text").text)
		return false
	var parcel: DeliveryParcel = contents.get_child(0)
	await _tap(KEY_E)
	await create_timer(ParcelViewer.MOVE_TIME + 0.2).timeout
	await _tap(KEY_ESCAPE)
	await create_timer(ParcelViewer.MOVE_TIME + 0.2).timeout
	if manager.state != InteractionManager.State.WALKING or not parcel.visible or parcel.packs.size() != 5 \
			or delivery.parcel_viewer.visible or not delivery.hud.visible:
		_fail("Dropping did not put the parcel back")
		return false

	# Keep the first, third and fourth packs, drop the second back in the box and
	# open the last.
	if not await _open_parcel(manager, delivery, [KEY_E, KEY_ESCAPE, KEY_E, KEY_E, KEY_3]):
		return false
	if shelf.count() != stored + 3 or parcel.packs.size() != 1 or not parcel.visible:
		_fail("Opening did not keep three packs, use one and leave one in the parcel")
		return false

	if not await _open_parcel(manager, delivery, [KEY_E]):
		return false
	await process_frame
	if shelf.count() != stored + 4 or contents.get_child_count() != 0 or delivery.has_boosters() \
			or delivery.parcel_viewer.visible or delivery.booster_viewer.visible:
		_fail("The emptied parcel was not destroyed")
		return false
	return true


## Picks up and opens the parcel, answering for each pack as it is lifted out.
func _open_parcel(manager: InteractionManager, delivery: Delivery, answers: Array) -> bool:
	await _tap(KEY_E)
	await create_timer(ParcelViewer.MOVE_TIME + 0.2).timeout
	await _tap(KEY_E)
	# The sales slip is read before the first pack comes out.
	var slip := delivery.parcel_viewer.slip
	for i in 300:
		if slip.visible:
			break
		await physics_frame
	if not slip.visible or delivery.booster_viewer.visible:
		_fail("The sales slip was not shown")
		return false
	await _tap(KEY_E)
	if slip.visible:
		_fail("The sales slip was not put down")
		return false
	for answer: Key in answers:
		for i in 300:
			if delivery.booster_viewer.is_presented():
				break
			await physics_frame
		if not delivery.booster_viewer.is_presented():
			_fail("A pack was not lifted out of the parcel")
			return false
		await _tap(answer)
		if manager.opener.is_running():
			var binder: CardBinder = delivery.get_parent().get_node("CardBinder")
			if not await _finish_opening(manager, binder.viewer):
				return false
	for i in 300:
		if manager.state == InteractionManager.State.WALKING:
			return true
		await physics_frame
	_fail("Did not finish with the parcel")
	return false


func _check_door(bedroom: Node3D, player: CharacterBody3D, manager: InteractionManager, prompt: Control) -> bool:
	var door: Node3D = bedroom.get_node("Door")
	await _aim(player, Vector3(2.1, 0.875, 1.2), Vector3(2.1, 1.2, 2.71))
	await _tap(KEY_E)
	await create_timer(DoorInteractable.DURATION + 0.2).timeout
	if not is_equal_approx(door.rotation.y, DoorInteractable.OPEN_ANGLE):
		_fail("The door did not open")
		return false

	# Parcels on the doorstep block the way out, so set them aside for the hall walk.
	var boxes: Array[Node3D] = [bedroom.get_node("BuysBox"), bedroom.get_node("SellingBox")]
	for box in boxes:
		box.position.x += 10.0
	await _look(player, Vector3(2.1, 0.875, 1.8), PI)
	_key(KEY_W, true)
	for i in 120:
		await physics_frame
	_key(KEY_W, false)
	if absf(player.position.z - 4.25) > 0.08 or player.position.y < 0.8:
		_fail("The player did not walk out to the far wall: %s" % player.position)
		return false
	var hall: HallBounds = bedroom.get_node("HallBounds")
	var pause: PauseMenu = bedroom.get_node("PauseMenu")
	await _tap(KEY_ESCAPE)
	if not pause.visible or not pause.find_children("*", "Button", true, false).filter(
			func(button: Button) -> bool: return button.text == "Fast sleep").is_empty():
		_fail("Fast sleep was offered in the hall")
		return false
	await _tap(KEY_ESCAPE)
	for direction in [-1.0, 1.0]:
		await _look(player, Vector3(2.1, 0.875, 3.9), direction * PI / 2.0)
		_key(KEY_W, true)
		for i in 60:
			await physics_frame
		_key(KEY_W, false)
		var said: String = bedroom.get_node("InteractionUI/Dialogue/Lines/Text").text
		if manager.state != InteractionManager.State.DIALOGUE or said != "I don't feel well..." \
				or absf(player.position.x - hall.position.x) > HallBounds.REACH \
				or player.position.y < 0.8:
			_fail("The player was not stopped in the hall: %s" % player.position)
			return false
		await _tap(KEY_E)
	for box in boxes:
		box.position.x -= 10.0

	await _aim(player, Vector3(1.6, 0.875, 1.5), Vector3(2.52, 1.2, 2.3))
	if prompt.get_node("Text").text != "[E] Close door":
		_fail("The open door could not be closed")
		return false
	await _tap(KEY_E)
	await create_timer(DoorInteractable.DURATION + 0.2).timeout
	if manager.state != InteractionManager.State.WALKING or not is_zero_approx(door.rotation.y):
		_fail("The door did not close")
		return false
	return true


func _check_boosters(bedroom: Node3D, player: CharacterBody3D, manager: InteractionManager, prompt: Control) -> bool:
	var shelf: BoosterShelf = bedroom.get_node("BoosterShelf")
	var pickup: BoosterPickup = bedroom.get_node("BoosterPickup")
	var holo := pickup.pack
	if shelf.count() != 0 or pickup.series != "A":
		_fail("The shelf did not start empty with a series A pack lying about")
		return false
	# Stock the shelf, one pack of each design, for what follows.
	for design in shelf.finishes:
		shelf.store(Booster.make(design, "B"))
	await _aim(player, Vector3(-0.6, 0.875, 1.2), pickup.global_position)
	if prompt.get_node("Text").text != "[E] Pick up booster pack" or not pickup.is_highlighted():
		_fail("The loose booster pack was not offered")
		return false
	var viewer: BoosterViewer = bedroom.get_node("BoosterViewer")
	for drop in ["button", "Escape"]:
		await _tap(KEY_E)
		await create_timer(CardViewer.OPEN_TIME + 0.2).timeout
		if manager.state != InteractionManager.State.BROWSING or not viewer.is_presented() or pickup.visible:
			_fail("The picked up booster was not held up")
			return false
		# A click beside the pack must not choose for the player.
		await _click_at(Vector2(20, 20))
		if not viewer.is_open():
			_fail("A stray click put the booster away")
			return false
		if drop == "button":
			await _click_at(viewer.get_node("Root/Labels/Buttons/Drop").get_global_rect().get_center())
		else:
			await _tap(KEY_ESCAPE)
		await create_timer(CardViewer.CLOSE_TIME + 0.2).timeout
		if manager.state != InteractionManager.State.WALKING or viewer.visible \
				or not pickup.visible or shelf.count(holo) != 1:
			_fail("Dropping the booster with %s did not leave it where it was" % drop)
			return false

	await _aim(player, Vector3(-0.6, 0.875, 1.2), pickup.global_position)
	await _tap(KEY_E)
	await create_timer(CardViewer.OPEN_TIME + 0.2).timeout
	await _click_at(viewer.get_node("Root/Labels/Buttons/Keep").get_global_rect().get_center())
	await create_timer(CardViewer.CLOSE_TIME + 0.2).timeout
	if manager.state != InteractionManager.State.WALKING or shelf.count(holo) != 2:
		_fail("Add to Collection did not put the booster on the shelf")
		return false
	if is_instance_valid(pickup):
		_fail("The picked up booster stayed in the room")
		return false

	await _aim(player, Vector3(-1.4, 0.875, -0.6), Vector3(-2.62, 1.62, -1.61))
	await _tap(KEY_E)
	await _wait_for_camera()
	if manager.state != InteractionManager.State.BROWSING:
		_fail("The booster shelf did not open a close-up")
		return false

	# Clicking a pack takes that one out, and E puts it back.
	var camera: Camera3D = bedroom.get_node("CameraController").camera
	var fronts := shelf.get_front_packs()
	for pack in [fronts[0], fronts[4]]:
		await _click_at(camera.unproject_position(pack.global_position))
		await create_timer(CardViewer.OPEN_TIME + 0.2).timeout
		if not viewer.is_presented() or pack.visible or viewer.get_node("Root/Labels/Buttons/Keep").visible:
			_fail("Clicking a pack on the shelf did not take it out")
			return false
		if viewer.get("_pack") != pack.get_meta("pack"):
			_fail("The wrong pack was taken off the shelf")
			return false
		await _tap(KEY_E)
		await create_timer(CardViewer.CLOSE_TIME + 0.2).timeout
		if viewer.visible or not pack.visible or manager.state != InteractionManager.State.BROWSING:
			_fail("The pack was not put back on the shelf")
			return false

	var opener: PackOpener = manager.opener
	var packed: Array[CardData] = []
	for i in CardUniverse.CARDS_PER_PACK:
		packed.append(CardData.new())
	var shuffled := opener.arrange(packed, PackOpener.Order.SHUFFLE)
	var reversed := opener.arrange(packed, PackOpener.Order.REVERSE)
	if shuffled[0] != packed[2] or shuffled[-2] != packed[0] or shuffled[-1] != packed[1] \
			or reversed[0] != packed[-1] or opener.arrange(packed, PackOpener.Order.AS_PACKED) != packed:
		_fail("The opening orders were wrong")
		return false

	# Opening takes the pack off the shelf and every card into the binder.
	var binder: CardBinder = bedroom.get_node("CardBinder")
	var cards := binder.cards.size()
	var packs := shelf.count()
	await _click_at(camera.unproject_position(shelf.get_front_packs()[0].global_position))
	await create_timer(CardViewer.OPEN_TIME + 0.2).timeout
	await _click_at(viewer.get_node("Root/Labels/Openers/Shuffle").get_global_rect().get_center())
	if not opener.is_running() or viewer.visible:
		_fail("The pack did not start to open")
		return false
	if not await _finish_opening(manager, binder.viewer):
		return false
	if shelf.count() != packs - 1 or binder.cards.size() != cards + CardUniverse.CARDS_PER_PACK \
			or binder.cards.slice(cards).any(func(card: CardData) -> bool: return card.series != "B") \
			or manager.state != InteractionManager.State.BROWSING or opener.visible or binder.viewer.visible:
		_fail("Opening a pack did not add its cards and use it up")
		return false

	# A fast open skips the reveal, and its grid is not dismissed by a stray click.
	cards = binder.cards.size()
	await _click_at(camera.unproject_position(shelf.get_front_packs()[0].global_position))
	await create_timer(CardViewer.OPEN_TIME + 0.2).timeout
	await _tap(KEY_4)
	for i in 600:
		if opener.is_showing_grid():
			break
		if binder.viewer.visible:
			_fail("A fast open showed the cards one at a time")
			return false
		await physics_frame
	await _click_at(Vector2(20, 20))
	if not opener.is_showing_grid() or binder.cards.size() != cards + CardUniverse.CARDS_PER_PACK:
		_fail("A fast open did not end on the grid of new cards")
		return false
	var first: ColorRect = opener.get_node("Root/Cards").get_children().filter(
			func(node: Node) -> bool: return node is ColorRect)[0]
	var motion := InputEventMouseMotion.new()
	motion.position = first.get_global_transform() * (first.size / 2.0)
	root.push_input(motion, true)
	await create_timer(0.3).timeout
	if first.material.get_shader_parameter("glow") < 0.5:
		_fail("A card in the grid did not react to the mouse")
		return false
	await _click_at(opener.get_node("Root/Done").get_global_rect().get_center())
	await physics_frame
	if opener.is_running() or opener.visible or manager.state != InteractionManager.State.BROWSING:
		_fail("Done did not close the grid")
		return false

	await _tap(KEY_E)
	await _wait_for_camera()
	if manager.state != InteractionManager.State.WALKING:
		_fail("Did not back out of the booster shelf")
		return false
	return true


## Goes through every card of the pack being opened. Escape cannot refuse them.
func _finish_opening(manager: InteractionManager, viewer: CardViewer) -> bool:
	await _tap(KEY_ESCAPE)
	for i in 6000:
		if not manager.opener.is_running():
			return true
		if viewer.is_presented() or manager.opener.is_showing_grid():
			await _tap(KEY_E)
		else:
			await physics_frame
	_fail("The pack never finished opening")
	return false


func _check_cards(bedroom: Node3D, player: CharacterBody3D, manager: InteractionManager, prompt: Control) -> bool:
	var binder: CardBinder = bedroom.get_node("CardBinder")
	var viewer: CardViewer = bedroom.get_node("CardViewer")
	var hud: CanvasLayer = bedroom.get_node("HUD")
	var camera: Camera3D = player.get_node("Camera3D")
	if not binder.cards.is_empty():
		_fail("The game did not start with an empty binder")
		return false
	var every_finish: Array = []
	for finish in CardData.Finish.size():
		every_finish.append([0, 0, finish])
	_fill_binder(bedroom, every_finish)
	await _aim(player, Vector3(-0.6, 0.875, 1.2), Vector3(-0.2, 0.89, 0.35))
	if not prompt.visible or prompt.get_node("Text").text != "[E] Open binder":
		_fail("No prompt when looking at the books")
		return false

	for exit_key in [KEY_E, KEY_ESCAPE]:
		await _tap(exit_key if exit_key == KEY_E else KEY_E)
		await _wait_for_camera()
		if manager.state != InteractionManager.State.BROWSING or not binder.visible or camera.current or hud.visible:
			_fail("Did not sit down with the binder")
			return false

		# Each way of putting a card back must leave the binder open.
		for put_back in ["click away", KEY_E, KEY_ESCAPE]:
			await _click(binder.get_pocket(3))
			await _wait_for_camera()
			if not viewer.is_presented():
				_fail("Card was not taken out of the binder")
				return false
			var card := viewer.get_card_rect()
			await _click_at(card.get_center())
			if not viewer.flipped:
				_fail("Clicking the card did not flip it")
				return false
			if put_back is String:
				await _click_at(Vector2(card.position.x / 2.0, card.get_center().y))
			else:
				await _tap(put_back)
			await _wait_for_camera()
			if viewer.visible or not binder.visible or manager.state != InteractionManager.State.BROWSING:
				_fail("Card was not put back with " + str(put_back))
				return false

		await _tap(exit_key)
		await _wait_for_camera()
		if manager.state != InteractionManager.State.WALKING or binder.visible or not hud.visible or not camera.current:
			_fail("Did not stand up from the binder")
			return false

	# Pages turn with the arrows, keys and wheel, and stop at either end.
	await _tap(KEY_E)
	await _wait_for_camera()
	var turns := [
		[binder.get_node("Root/Next"), 1], [binder.get_node("Root/Previous"), 0],
		[KEY_D, 1], [KEY_D, 1], [KEY_A, 0], [KEY_A, 0],
		[MOUSE_BUTTON_WHEEL_DOWN, 1], [MOUSE_BUTTON_WHEEL_UP, 0],
	]
	for turn in turns:
		if turn[0] is Button:
			await _click(turn[0])
		elif turn[0] == KEY_A or turn[0] == KEY_D:
			await _tap(turn[0])
		else:
			var wheel := InputEventMouseButton.new()
			wheel.button_index = turn[0]
			wheel.pressed = true
			root.push_input(wheel, true)
		await _wait_for_camera()
		var finish := binder.cards[turn[1] * CardBinder.POCKETS_PER_SPREAD].get_finish_name()
		var caption: Label = binder.get_pocket(0).get_parent().get_child(1)
		if binder.spread != turn[1] or binder.is_turning() or caption.text.get_slice(" · ", 0) != finish:
			_fail("Wrong spread after " + str(turn[0]))
			return false
	await _tap(KEY_ESCAPE)
	await _wait_for_camera()
	return true


func _check_pickups(bedroom: Node3D, player: CharacterBody3D, manager: InteractionManager, prompt: Control) -> bool:
	var binder: CardBinder = bedroom.get_node("CardBinder")
	var viewer: CardViewer = bedroom.get_node("CardViewer")
	# Card node, where to stand, what to look at, the prompt, and how to keep it.
	# The boxes card is out of sight until the small box is searched.
	var pickups := [
		["BoxesCard", Vector3(1.5, 0.875, -1.5), Vector3(1.92, 0.2, -2.5), "[E] Check boxes", KEY_E],
		["SideTableCard", Vector3(-1.2, 0.875, -1.35), null, "[E] Pick up card", "button"],
		["DeskCard", Vector3(0.0, 0.875, 1.45), null, "[E] Pick up card", KEY_E],
	]
	for entry in pickups:
		var pickup: CardPickup = bedroom.get_node("CardPickups/" + entry[0])
		var card := pickup.card
		var count := binder.cards.size()
		var lies_in_view: bool = entry[2] == null
		if pickup.visible != lies_in_view or pickup.is_highlighted():
			_fail(entry[0] + " was shown or lit before being aimed at")
			return false
		await _aim(player, entry[1], pickup.global_position if lies_in_view else entry[2])
		if not prompt.visible or prompt.get_node("Text").text != entry[3]:
			_fail("Wrong prompt for " + entry[0])
			return false
		if pickup.is_highlighted() != lies_in_view:
			_fail("Wrong highlight for " + entry[0])
			return false
		if lies_in_view:
			await _aim(player, entry[1], entry[1] + Vector3(0.0, 1.0, -1.0))
			if pickup.is_highlighted():
				_fail(entry[0] + " stayed lit after looking away")
				return false
			await _aim(player, entry[1], pickup.global_position)
		# First drop it, which leaves it to be found again.
		for drop in ["button", "Escape"]:
			await _tap(KEY_E)
			await _wait_for_camera()
			var rect := viewer.get_card_rect()
			await _click_at(Vector2(rect.position.x / 2.0, rect.get_center().y))
			if manager.state != InteractionManager.State.BROWSING or not viewer.is_open():
				_fail("A stray click put away " + entry[0])
				return false
			if drop == "button":
				await _click(viewer.get_node("Root/Labels/Buttons/Drop"))
			else:
				await _tap(KEY_ESCAPE)
			await _wait_for_camera()
			if manager.state != InteractionManager.State.WALKING or viewer.visible \
					or pickup.visible != lies_in_view or binder.cards.size() != count:
				_fail("Dropping %s with %s did not leave it where it was" % [entry[0], drop])
				return false
			await _aim(player, entry[1], pickup.global_position if lies_in_view else entry[2])
		await _tap(KEY_E)
		await _wait_for_camera()
		if manager.state != InteractionManager.State.BROWSING or not viewer.is_presented():
			_fail("Did not pick up " + entry[0])
			return false
		if entry[4] is String:
			await _click(viewer.get_node("Root/Labels/Buttons/Keep"))
		else:
			await _tap(entry[4])
		await _wait_for_camera()
		if manager.state != InteractionManager.State.WALKING or viewer.visible or is_instance_valid(pickup):
			_fail("Did not put away " + entry[0])
			return false
		if binder.cards.size() != count + 1 or binder.cards[count] != card:
			_fail(entry[0] + " was not added to the binder")
			return false

	# A searched box is just a box again.
	await _aim(player, Vector3(1.5, 0.875, -1.5), Vector3(1.92, 0.2, -2.5))
	await _tap(KEY_E)
	var words: Label = bedroom.get_node("InteractionUI/Dialogue/Lines/Text")
	if manager.state != InteractionManager.State.DIALOGUE or words.text != "Empty. Not even packing paper.":
		_fail("The searched box did not read as empty")
		return false
	await _tap(KEY_E)

	return await _check_tabs(bedroom, player, manager)


## Replaces the binder's cards with these [series, type, finish] of the universe.
func _fill_binder(bedroom: Node3D, wanted: Array) -> void:
	var game: GameState = bedroom.get_node("GameState")
	(bedroom.get_node("CardBinder") as CardBinder).cards.assign(wanted.map(func(card: Array) -> CardData:
		return game.make_card(game.universe.first_id(CardUniverse.combination(card[0], card[1], card[2])))))


## Series and cards are filed in order, whatever order they were found in.
func _check_tabs(bedroom: Node3D, player: CharacterBody3D, manager: InteractionManager) -> bool:
	var binder: CardBinder = bedroom.get_node("CardBinder")
	var series := binder.get_node("%SeriesTabs")
	var cards := binder.get_node("%CardTabs")
	# A bad set's tab carries a skull.
	var names := func(tabs: Node) -> Array:
		return tabs.get_children().map(func(tab: Button) -> String:
			return tab.text + (" skull" if tab.icon else ""))
	_fill_binder(bedroom, [[2, 12, CardData.Finish.HOLO], [1, 1, CardData.Finish.FOIL],
			[1, 0, CardData.Finish.STANDARD], [0, 0, CardData.Finish.STANDARD],
			[0, 0, CardData.Finish.STANDARD], [0, 0, CardData.Finish.DEEP_BLACK]])
	await _aim(player, Vector3(-0.6, 0.875, 1.2), Vector3(-0.2, 0.89, 0.35))
	await _tap(KEY_E)
	await _wait_for_camera()
	if names.call(series) != ["A", "B", "C"] or names.call(cards) != ["A-01", "A-01 skull"]:
		_fail("Wrong tabs: %s %s" % [names.call(series), names.call(cards)])
		return false
	var caption: Label = binder.get_pocket(0).get_parent().get_child(1)
	if not caption.text.begins_with("Standard x2 · $"):
		_fail("The second copy was not counted: " + caption.text)
		return false

	await _click(series.get_child(2))
	await _wait_for_camera()
	# Only the holo has been seen, and it keeps its own pocket.
	var filled := range(CardBinder.POCKETS_PER_SPREAD).filter(
			func(i: int) -> bool: return not binder.get_pocket(i).disabled)
	if names.call(cards) != ["C-13"] or filled != [int(CardData.Finish.HOLO)]:
		_fail("Wrong C spread: %s %s" % [names.call(cards), filled])
		return false

	await _click(series.get_child(1))
	await _wait_for_camera()
	await _click(cards.get_child(1))
	await _wait_for_camera()
	await _click(binder.get_pocket(int(CardData.Finish.FOIL)))
	await _wait_for_camera()
	var title: Label = bedroom.get_node("CardViewer/Root/Labels/Finish")
	if names.call(cards) != ["B-01", "B-02"] or not title.text.begins_with("B-02 · Foil · "):
		_fail("Card tab did not open B-02: %s %s" % [names.call(cards), title.text])
		return false
	await _tap(KEY_E)
	await _wait_for_camera()
	await _tap(KEY_E)
	await _wait_for_camera()
	if manager.state != InteractionManager.State.WALKING:
		_fail("Did not stand up after using the tabs")
		return false
	return true


func _click_at(position: Vector2) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = position
	for pressed in [true, false]:
		click.pressed = pressed
		root.push_input(click.duplicate(), true)
		await process_frame


func _check_wardrobe(bedroom: Node3D, player: CharacterBody3D, manager: InteractionManager, prompt: Control) -> bool:
	var wardrobe: WardrobeInteractable = bedroom.get_node("WardrobeInteraction")
	var hinge: Node3D = bedroom.get_node("Wardrobe/HingeFar")
	var target := Vector3(2.73, 1.1, -0.3)

	await _aim(player, Vector3(2.0, 0.875, -0.3), target)
	await _tap(KEY_E)
	await create_timer(InteractionManager.STEP_TIME + WardrobeInteractable.DURATION + 0.2).timeout
	if not wardrobe.is_open or manager.state != InteractionManager.State.WALKING \
			or player.position.x > 1.97:
		_fail("The player did not step back for the wardrobe: %s" % player.position)
		return false
	wardrobe.is_open = false
	wardrobe.swing(0.0)
	await create_timer(WardrobeInteractable.DURATION + 0.2).timeout

	await _aim(player, Vector3(0.9, 0.875, -0.6), target)
	if not prompt.visible or prompt.get_node("Text").text != "[E] Open wardrobe":
		_fail("No prompt to open the wardrobe")
		return false
	await _tap(KEY_E)
	await _tap(KEY_E)
	await _wait_for_camera()
	if not wardrobe.is_open or manager.state != InteractionManager.State.WALKING or not is_equal_approx(hinge.rotation.y, -WardrobeInteractable.OPEN_ANGLE):
		_fail("Wardrobe did not finish opening")
		return false

	# The empty interior must not be walkable.
	player.position = Vector3(2.0, 0.875, -0.3)
	player.rotation.y = -PI / 2.0
	_key(KEY_W, true)
	for i in 60:
		await physics_frame
	_key(KEY_W, false)
	if player.position.x > 2.5:
		_fail("Player walked into the wardrobe")
		return false

	await _aim(player, Vector3(0.9, 0.875, -0.6), Vector3(2.35, 1.1, 0.59))
	if not prompt.visible or prompt.get_node("Text").text != "[E] Close wardrobe":
		_fail("No close prompt when looking at a door")
		return false
	await _tap(KEY_E)
	await _wait_for_camera()
	if wardrobe.is_open or not is_zero_approx(hinge.rotation.y):
		_fail("Wardrobe did not finish closing")
		return false
	return await _check_hiding(bedroom, player, manager, prompt)


func _check_bed(bedroom: Node3D, player: CharacterBody3D, manager: InteractionManager, prompt: Control) -> bool:
	var view: Camera3D = bedroom.get_node("CameraController").camera
	var camera: Camera3D = player.get_node("Camera3D")
	var under: Marker3D = bedroom.get_node("BedHidingSpot/UnderView")
	var bed: Node3D = bedroom.get_node("Bed")
	var fade := manager.ui.fade

	await _aim(player, Vector3(-0.9, 0.875, -1.5), Vector3(-2.2, 0.5, -1.6))
	if not prompt.visible or prompt.get_node("Text").text != "[E] Use bed":
		_fail("No prompt when looking at the bed")
		return false
	var walking_view := camera.global_transform
	await _tap(KEY_E)
	var options: Control = bedroom.get_node("InteractionUI/Choice/Options")
	if manager.state != InteractionManager.State.CHOOSING or options.get_child_count() != 3:
		_fail("The bed did not offer sleeping, hiding and cancelling")
		return false
	await _click(options.get_child(2))
	if manager.state != InteractionManager.State.WALKING or options.is_visible_in_tree():
		_fail("Cancel did not close the bed choice")
		return false
	await _tap(KEY_E)
	await _tap(KEY_ESCAPE)
	if manager.state != InteractionManager.State.WALKING or options.is_visible_in_tree():
		_fail("Escape did not close the bed choice")
		return false
	await _tap(KEY_E)
	await _click(options.get_child(1))
	for i in 150:
		await physics_frame
	if manager.state != InteractionManager.State.HIDING or not view.global_transform.is_equal_approx(under.global_transform) or bed.visible:
		_fail("Did not get under the bed")
		return false

	await _tap(KEY_E)
	for i in 150:
		await physics_frame
	if manager.state != InteractionManager.State.WALKING or not camera.current or not bed.visible:
		_fail("E did not get out from under the bed")
		return false
	if not camera.global_transform.is_equal_approx(walking_view) or not is_zero_approx(fade.modulate.a):
		_fail("Walking view was not restored after hiding under the bed")
		return false

	# Backing out while still dropping to the floor must not strand the view.
	await _tap(KEY_E)
	await _click(options.get_child(1))
	await _tap(KEY_E)
	for i in 150:
		await physics_frame
	if manager.state != InteractionManager.State.WALKING or not bed.visible or not is_zero_approx(fade.modulate.a):
		_fail("Could not back out of hiding under the bed")
		return false

	# Sleeping is the first choice, so E twice takes it.
	var calendar: DeskCalendar = bedroom.get_node("DeskCalendar")
	var announcement: DayAnnouncement = bedroom.get_node("DayAnnouncement")
	var lids: Control = bedroom.get_node("InteractionUI/Lids")
	await _tap(KEY_E)
	await _tap(KEY_E)
	for i in 150:
		await physics_frame
	await _tap(KEY_ESCAPE)
	await _tap(KEY_E)
	if manager.state != InteractionManager.State.SLEEPING or bedroom.get_node("HUD").visible or not lids.visible:
		_fail("Did not stay asleep")
		return false
	var lamp: Light3D = bedroom.get_node("LampLight")
	var bright := lamp.light_energy
	var dimmest := bright
	for i in 1200:
		if calendar.day > 1:
			break
		dimmest = minf(dimmest, lamp.light_energy)
		await physics_frame
	if not is_equal_approx(dimmest, bright * SleepInteractable.NIGHT) or not is_equal_approx(lamp.light_energy, bright):
		_fail("The lights did not dim for the night and come back up: %s of %s" % [dimmest, bright])
		return false
	if calendar.day != 2 or announcement.get_node("Text").text != "Tuesday, Day 2" or not announcement.visible:
		_fail("Waking did not start the next day")
		return false
	announcement.finish()
	if manager.state != InteractionManager.State.WALKING or lids.visible or not camera.current:
		_fail("Did not get up after sleeping")
		return false
	if not camera.global_transform.is_equal_approx(walking_view) or not bedroom.get_node("HUD").visible:
		_fail("Walking view was not restored after sleeping")
		return false
	return true


func _check_hiding(bedroom: Node3D, player: CharacterBody3D, manager: InteractionManager, prompt: Control) -> bool:
	var wardrobe: WardrobeInteractable = bedroom.get_node("WardrobeInteraction")
	var hinge: Node3D = bedroom.get_node("Wardrobe/HingeNear")
	var view: Camera3D = bedroom.get_node("CameraController").camera
	var camera: Camera3D = player.get_node("Camera3D")
	var marker: Marker3D = bedroom.get_node("HidingSpot/Viewpoint")
	var inside := Vector3(2.73, 1.1, -0.3)

	await _aim(player, Vector3(0.9, 0.875, -0.3), inside)
	await _tap(KEY_E)
	await _wait_for_camera()

	# Close enough that the doors swing through where the player stands.
	await _aim(player, Vector3(2.2, 0.875, -0.3), inside)
	await _tap(KEY_E)
	await _wait_for_camera()
	if manager.state != InteractionManager.State.HIDING:
		_fail("Could not hide from close to the wardrobe")
		return false
	await _tap(KEY_E)
	for i in 100:
		await physics_frame
	var step_out: Marker3D = bedroom.get_node("HidingSpot/StepOut")
	if not player.position.is_equal_approx(step_out.global_position):
		_fail("The doors pushed the player on the way out: %s" % player.position)
		return false

	await _aim(player, Vector3(0.9, 0.875, -0.3), inside)
	if prompt.get_node("Text").text != "[E] Hide":
		_fail("No hide prompt when looking into the open wardrobe")
		return false
	var walking_view := camera.global_transform

	await _tap(KEY_E)
	for i in 100:
		await physics_frame
	if manager.state != InteractionManager.State.HIDING or not view.global_transform.is_equal_approx(marker.global_transform):
		_fail("Did not get into the wardrobe")
		return false
	if not is_equal_approx(hinge.rotation.y, WardrobeInteractable.AJAR_ANGLE) or not is_zero_approx(bedroom.get_node("Wardrobe/HingeFar").rotation.y):
		_fail("One door was not left ajar")
		return false
	var mouse := InputEventMouseMotion.new()
	mouse.relative = Vector2(-5000, -5000)
	Input.parse_input_event(mouse)
	await _wait_for_fade()
	var forward := marker.global_basis.inverse() * -view.global_basis.z
	var yaw := atan2(-forward.x, -forward.z)
	var pitch := asin(forward.y)
	if not is_equal_approx(yaw, HideInteractable.LOOK_YAW) or not is_equal_approx(pitch, HideInteractable.LOOK_PITCH):
		_fail("Looking around was not limited: %s, %s" % [yaw, pitch])
		return false

	await _tap(KEY_E)
	for i in 100:
		await physics_frame
	if manager.state != InteractionManager.State.WALKING or not camera.current:
		_fail("E did not get out of the wardrobe")
		return false
	if not wardrobe.is_open or not is_equal_approx(hinge.rotation.y, WardrobeInteractable.OPEN_ANGLE):
		_fail("Doors were not left open")
		return false
	if not player.position.is_equal_approx(step_out.global_position) \
			or not is_equal_approx(player.global_rotation.y, marker.global_rotation.y) \
			or not is_zero_approx(camera.rotation.x) or camera.global_transform.is_equal_approx(walking_view):
		_fail("Did not step out of the wardrobe facing into the room")
		return false
	return true


func _check_boxes(player: CharacterBody3D, manager: InteractionManager, prompt: Control, dialogue: Control) -> bool:
	# Standing position, point looked at, expected words.
	var cases := [
		[Vector3(1.9, 0.875, -1.4), Vector3(2.46, 0.5, -2.47), "Empty."],
		[Vector3(-1.5, 0.875, 2.0), Vector3(-2.42, 0.3, 2.38), "An empty carton."],
		[Vector3(-1.6, 0.875, 1.3), Vector3(-2.48, 0.4, 1.8), "Empty boxes. I should really flatten these."],
	]
	for case in cases:
		await _aim(player, case[0], case[1])
		if not prompt.visible or prompt.get_node("Text").text != "[E] Check boxes":
			_fail("No box prompt for: " + case[2])
			return false
		await _tap(KEY_E)
		if dialogue.get_node("Lines/Text").text != case[2] or manager.state != InteractionManager.State.DIALOGUE:
			_fail("Wrong box description, expected: " + case[2])
			return false
		if manager.ui.crosshair.visible:
			_fail("Crosshair stayed up during dialogue")
			return false
		await _click_at(root.get_visible_rect().size / 2.0)
		if manager.state != InteractionManager.State.WALKING or not player.controls_enabled:
			_fail("A click did not close the box description")
			return false
		if not manager.ui.crosshair.visible:
			_fail("Crosshair did not return after dialogue")
			return false
	return true


func _aim(player: CharacterBody3D, position: Vector3, target: Vector3) -> void:
	var camera: Camera3D = player.get_node("Camera3D")
	var offset := target - position - camera.position
	camera.rotation.x = atan2(offset.y, Vector2(offset.x, offset.z).length())
	await _look(player, position, atan2(-offset.x, -offset.z))


func _check_views(bedroom: Node3D, player: CharacterBody3D, manager: InteractionManager, prompt: Control) -> bool:
	var camera: Camera3D = player.get_node("Camera3D")
	var view: Camera3D = bedroom.get_node("CameraController").camera
	var computer: ComputerUI = bedroom.get_node("ComputerUI")
	# Name, standing position, point looked at, expected prompt and state.
	var cases := [
		["CatPoster", Vector3(-1.5, 0.875, 0.5), Vector3(-2.73, 1.5, 0.5), "[E] Examine poster", InteractionManager.State.INSPECTING],
		["Poster", Vector3(-0.5, 0.875, 1.4), Vector3(-0.5, 1.55, 2.73), "[E] Examine poster", InteractionManager.State.INSPECTING],
		["Computer", Vector3(-0.3, 0.875, 1.1), Vector3(0.45, 1.05, 0.2), "[E] Use computer", InteractionManager.State.SEATED],
		["Window", Vector3(0.0, 0.875, -1.2), Vector3(0.0, 1.5, -2.75), "[E] Look outside", InteractionManager.State.INSPECTING],
	]
	for case in cases:
		var id: String = case[0]
		await _aim(player, case[1], case[2])
		if not prompt.visible or prompt.get_node("Text").text != case[3]:
			_fail(id + ": wrong or missing prompt")
			return false
		var walking_view := camera.global_transform
		var marker: Marker3D = bedroom.get_node(id + "Interaction/Viewpoint")

		# The second round interrupts the camera on its way in. E also backs out
		# of examining, but not out of the computer.
		var exit_keys := [KEY_ESCAPE] if id == "Computer" else [KEY_E, KEY_ESCAPE]
		for exit_key in exit_keys:
			for interrupted in [false, true]:
				await _tap(KEY_E)
				if id == "Computer":
					await _tap(KEY_E)
				if manager.state != case[4] or not view.current or prompt.visible:
					_fail(id + ": did not enter the view")
					return false
				if not interrupted:
					await _wait_for_camera()
					if not view.global_transform.is_equal_approx(marker.global_transform):
						_fail(id + ": camera did not reach the viewpoint")
						return false
					if computer.visible != (id == "Computer"):
						_fail(id + ": wrong computer interface visibility")
						return false
					_key(KEY_W, true)
					await _wait_for_fade()
					_key(KEY_W, false)

				await _tap(exit_key)
				await _tap(KEY_E)
				await _tap(KEY_ESCAPE)
				await _wait_for_camera()
				if manager.state != InteractionManager.State.WALKING or not camera.current or computer.visible:
					_fail(id + ": did not return to walking")
					return false
				if not camera.global_transform.is_equal_approx(walking_view):
					_fail(id + ": walking view was not restored")
					return false
		var breath: Node3D = bedroom.get_node("Breath")
		if breath.visible != (id == "Window"):
			_fail(id + ": wrong breath mark visibility")
			return false
		if id == "Window":
			for i in 360:
				await physics_frame
			if breath.visible:
				_fail("Breath mark did not fade away")
				return false
	return true


func _click(control: Control) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = control.get_global_transform_with_canvas() * (control.size / 2.0)
	for pressed in [true, false]:
		click.pressed = pressed
		root.push_input(click.duplicate(), true)
		await process_frame


func _check_computer(bedroom: Node3D, player: CharacterBody3D, manager: InteractionManager) -> bool:
	var computer: ComputerUI = bedroom.get_node("ComputerUI")
	var camera: Camera3D = player.get_node("Camera3D")
	var lines := "Desktop/Frame/Workspace/Lines/"
	var home: Control = computer.get_node(lines + "Home")
	var heading: Label = computer.get_node(lines + "App/Lines/Bar/Heading")

	await _aim(player, Vector3(-0.3, 0.875, 1.1), Vector3(0.45, 1.05, 0.2))
	var walking_view := camera.global_transform
	for round in 10:
		await _tap(KEY_E)
		await _wait_for_camera()
		for app: Button in computer.get_node(lines + "Home/Apps").get_children():
			await _click(app)
			if home.visible or heading.text != app.text.replace("\n", " "):
				_fail("Did not open " + app.text)
				return false
			if round % 2 == 0:
				await _tap(KEY_ESCAPE)
			else:
				await _click(computer.get_node(lines + "App/Lines/Bar/Back"))
			await process_frame
			if not home.visible or manager.state != InteractionManager.State.SEATED:
				_fail("Did not return home from " + app.text)
				return false
		# Standing up from inside an app must start at home next time.
		if round % 2 == 0:
			await _click(computer.get_node(lines + "Home/Apps/Market"))
			await _click(computer.get_node(lines + "Taskbar/Items/StandUp"))
		else:
			await _tap(KEY_ESCAPE)
		await _wait_for_camera()
		if manager.state != InteractionManager.State.WALKING or computer.visible or not camera.current:
			_fail("Did not stand up from the computer")
			return false
		if not camera.global_transform.is_equal_approx(walking_view) or not bedroom.get_node("HUD").visible:
			_fail("Walking view was not restored after the computer")
			return false

	# Buying takes the money and orders the pack; Back leaves the shop a step at a time.
	await _tap(KEY_E)
	await _wait_for_camera()

	# Escape shuts the Start menu without standing up, and it opens apps from apps.
	var start: Button = computer.get_node(lines + "Taskbar/Items/Start")
	var menu: Control = computer.get_node("Desktop/Frame/Workspace/Overlay")
	await _click(start)
	if not menu.visible:
		_fail("Did not open the Start menu")
		return false
	await _tap(KEY_ESCAPE)
	if menu.visible or manager.state != InteractionManager.State.SEATED:
		_fail("Escape did not only close the Start menu")
		return false
	await _click(computer.get_node(lines + "Home/Apps/Bills"))
	await _click(start)
	await process_frame
	await _click(menu.get_node("StartMenu/Columns/Items/Orders"))
	if menu.visible or heading.text != "Orders and Trades":
		_fail("The Start menu did not open an app")
		return false
	await _tap(KEY_ESCAPE)

	await _click(computer.get_node(lines + "Home/Apps/Mart"))
	var choices: Control = computer.get_node(lines + "App/Lines/Body/MartChoices")
	await _click(choices.get_node("Sell"))
	await process_frame
	var sales_panel: SalePanel = computer.get_node(lines + "App/Lines/Body").find_children(
			"*", "", false, false).filter(func(node: Node) -> bool: return node is SalePanel)[0]
	if not sales_panel.visible or choices.visible:
		_fail("Did not open selling to Card - S - Mart")
		return false
	await _tap(KEY_ESCAPE)
	if sales_panel.visible or not choices.visible:
		_fail("Did not return from selling to the Card - S - Mart choice")
		return false
	await _click(choices.get_node("Buy"))
	await process_frame
	var store: PackStore = computer.get_node(lines + "App/Lines/Body/PackStore")
	var funds: int = computer.wallet.cash
	var ordered: int = computer.game.delivery.packs_on_order.size()
	var universe := computer.game.universe
	var sealed := universe.state.count(CardUniverse.State.UNOPENED)
	# The first on sale is the Standard pack.
	await _click(store.find_child("Buy", true, false))
	if computer.wallet.cash != funds - PackRules.price("A", PackRules.Type.STANDARD) \
			or computer.game.delivery.packs_on_order.size() != ordered + 1 \
			or universe.state.count(CardUniverse.State.UNOPENED) != sealed + CardUniverse.CARDS_PER_PACK:
		_fail("Did not buy a booster pack")
		return false
	await _tap(KEY_ESCAPE)
	if store.visible or home.visible:
		_fail("Did not return to the Card - S - Mart choice")
		return false
	await _tap(KEY_ESCAPE)

	# The order can be cancelled the same day, for the money and the cards back.
	await _click(computer.get_node(lines + "Home/Apps/Orders"))
	await process_frame
	var panel: OrdersPanel = computer.get_node(lines + "App/Lines/Body/OrdersPanel")
	await _click(panel.find_child("Cancel", true, false))
	if computer.wallet.cash != funds or computer.game.delivery.packs_on_order.size() != ordered \
			or universe.state.count(CardUniverse.State.UNOPENED) != sealed \
			or not computer.game.orders[-1].cancelled or panel.find_child("Cancel", true, false):
		_fail("Did not cancel the order")
		return false
	await _tap(KEY_ESCAPE)
	await _tap(KEY_ESCAPE)
	await _wait_for_camera()
	computer.game.orders.pop_back()
	# Five packs to be delivered overnight, for the parcel checks.
	for i in 5:
		computer.game.buy_pack(load("res://assets/ours/packs/booster_standard.tscn"), "A", 4)
	return true


func _wait_for_camera() -> void:
	for i in 75:
		await physics_frame


func _look(player: CharacterBody3D, position: Vector3, yaw: float) -> void:
	player.position = position
	player.velocity = Vector3.ZERO
	player.rotation.y = yaw
	for i in 4:
		await physics_frame


func _wait_for_fade() -> void:
	for i in 20:
		await physics_frame


func _tap(code: Key) -> void:
	_key(code, true)
	for i in 3:
		await physics_frame
	_key(code, false)
	for i in 3:
		await physics_frame


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	if code == KEY_ESCAPE:
		event.keycode = code  # ui_cancel matches on this.
	event.pressed = pressed
	Input.parse_input_event(event)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)

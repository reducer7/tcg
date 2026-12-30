extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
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
	if manager.state != InteractionManager.State.DIALOGUE or not dialogue.visible or prompt.visible:
		_fail("E did not open the dialogue")
		return
	if dialogue.get_node("Lines/Text").text != "I need to step back first.":
		_fail("The door swung into the player")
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
	await _tap(KEY_E)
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

	print("Interaction checks passed.")
	quit(0)


func _check_door(bedroom: Node3D, player: CharacterBody3D, manager: InteractionManager, prompt: Control) -> bool:
	var door: Node3D = bedroom.get_node("Door")
	await _aim(player, Vector3(2.1, 0.875, 1.2), Vector3(2.1, 1.2, 2.71))
	await _tap(KEY_E)
	await create_timer(DoorInteractable.DURATION + 0.2).timeout
	if not is_equal_approx(door.rotation.y, DoorInteractable.OPEN_ANGLE):
		_fail("The door did not open")
		return false

	await _look(player, Vector3(2.1, 0.875, 1.8), PI)
	_key(KEY_W, true)
	for i in 120:
		await physics_frame
	_key(KEY_W, false)
	if absf(player.position.z - 2.9) > 0.08 or player.position.y < 0.8:
		_fail("The player did not stop on the threshold: %s" % player.position)
		return false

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
	if shelf.count() != 6 or shelf.count(holo) != 1:
		_fail("The shelf did not start with one pack of each finish")
		return false
	await _aim(player, Vector3(-0.6, 0.875, 1.2), pickup.global_position)
	if prompt.get_node("Text").text != "[E] Pick up booster pack" or not pickup.is_highlighted():
		_fail("The loose booster pack was not offered")
		return false
	await _tap(KEY_E)
	var words: Label = bedroom.get_node("InteractionUI/Dialogue/Lines/Text")
	if shelf.count(holo) != 2 or not words.text.begins_with("A premium holo booster."):
		_fail("The picked up booster did not go to the shelf")
		return false
	await _tap(KEY_E)
	await _wait_for_fade()
	if is_instance_valid(pickup):
		_fail("The picked up booster stayed in the room")
		return false

	await _aim(player, Vector3(-1.4, 0.875, -0.6), Vector3(-2.62, 1.62, -1.61))
	await _tap(KEY_E)
	await _wait_for_camera()
	if manager.state != InteractionManager.State.INSPECTING:
		_fail("The booster shelf did not open a close-up")
		return false
	await _tap(KEY_E)
	await _wait_for_camera()
	if manager.state != InteractionManager.State.WALKING:
		_fail("Did not back out of the booster shelf")
		return false
	return true


func _check_cards(bedroom: Node3D, player: CharacterBody3D, manager: InteractionManager, prompt: Control) -> bool:
	var binder: CardBinder = bedroom.get_node("CardBinder")
	var viewer: CardViewer = bedroom.get_node("CardViewer")
	var hud: CanvasLayer = bedroom.get_node("HUD")
	var camera: Camera3D = player.get_node("Camera3D")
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
		if binder.spread != turn[1] or binder.is_turning() or caption.text != finish:
			_fail("Wrong spread after " + str(turn[0]))
			return false
	await _tap(KEY_ESCAPE)
	await _wait_for_camera()
	return true


func _check_pickups(bedroom: Node3D, player: CharacterBody3D, manager: InteractionManager, prompt: Control) -> bool:
	var binder: CardBinder = bedroom.get_node("CardBinder")
	var viewer: CardViewer = bedroom.get_node("CardViewer")
	# Card node, where to stand, what to look at, the prompt, and how to dismiss it.
	# The boxes card is out of sight until the small box is searched.
	var pickups := [
		["BoxesCard", Vector3(1.5, 0.875, -1.5), Vector3(1.92, 0.2, -2.5), "[E] Check boxes", KEY_E],
		["SideTableCard", Vector3(-1.2, 0.875, -1.35), null, "[E] Pick up card", KEY_ESCAPE],
		["DeskCard", Vector3(0.0, 0.875, 1.45), null, "[E] Pick up card", "click away"],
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
		await _tap(KEY_E)
		await _wait_for_camera()
		if manager.state != InteractionManager.State.BROWSING or not viewer.is_presented():
			_fail("Did not pick up " + entry[0])
			return false
		if entry[4] is String:
			var rect := viewer.get_card_rect()
			await _click_at(Vector2(rect.position.x / 2.0, rect.get_center().y))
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


## Run after the pickups, so there are three series to file.
func _check_tabs(bedroom: Node3D, player: CharacterBody3D, manager: InteractionManager) -> bool:
	var binder: CardBinder = bedroom.get_node("CardBinder")
	var series := binder.get_node("%SeriesTabs")
	var cards := binder.get_node("%CardTabs")
	var names := func(tabs: Node) -> Array:
		return tabs.get_children().map(func(tab: Button) -> String: return tab.text)
	await _aim(player, Vector3(-0.6, 0.875, 1.2), Vector3(-0.2, 0.89, 0.35))
	await _tap(KEY_E)
	await _wait_for_camera()
	if names.call(series) != ["Void", "Furniture", "Polkaman"] or names.call(cards) != ["Drake+", "Drake-"]:
		_fail("Wrong tabs: %s %s" % [names.call(series), names.call(cards)])
		return false

	await _click(series.get_child(2))
	await _wait_for_camera()
	# Only the holo Rexy has been seen, and it keeps its own pocket.
	var filled := range(CardBinder.POCKETS_PER_SPREAD).filter(
			func(i: int) -> bool: return not binder.get_pocket(i).disabled)
	if names.call(cards) != ["Blaze Rexy+"] or filled != [int(CardData.Finish.HOLO)]:
		_fail("Wrong Polkaman spread: %s %s" % [names.call(cards), filled])
		return false

	await _click(series.get_child(1))
	await _wait_for_camera()
	await _click(cards.get_child(1))
	await _wait_for_camera()
	await _click(binder.get_pocket(0))
	await _wait_for_camera()
	var title: Label = bedroom.get_node("CardViewer/Root/Labels/Finish")
	if names.call(cards) != ["Empty Boxes+", "Chair+"] or title.text != "Chair":
		_fail("Card tab did not open the chair: %s %s" % [names.call(cards), title.text])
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
	if wardrobe.is_open or manager.state != InteractionManager.State.DIALOGUE:
		_fail("Wardrobe opened into the player")
		return false
	await _tap(KEY_E)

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
	for i in 1200:
		if calendar.day > 1:
			break
		await physics_frame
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
	if not player.position.is_equal_approx(Vector3(2.2, 0.875, -0.3)):
		_fail("The doors moved the player: %s" % player.position)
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
	if not camera.global_transform.is_equal_approx(walking_view):
		_fail("Walking view was not restored after hiding")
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
	var heading: Label = computer.get_node(lines + "App/Bar/Heading")

	await _aim(player, Vector3(-0.3, 0.875, 1.1), Vector3(0.45, 1.05, 0.2))
	var walking_view := camera.global_transform
	for round in 10:
		await _tap(KEY_E)
		await _wait_for_camera()
		for app: Button in computer.get_node(lines + "Home/Apps").get_children():
			await _click(app)
			if home.visible or heading.text != app.text:
				_fail("Did not open " + app.text)
				return false
			if round % 2 == 0:
				await _tap(KEY_ESCAPE)
			else:
				await _click(computer.get_node(lines + "App/Bar/Back"))
			await process_frame
			if not home.visible or manager.state != InteractionManager.State.SEATED:
				_fail("Did not return home from " + app.text)
				return false
		# Standing up from inside an app must start at home next time.
		if round % 2 == 0:
			await _click(computer.get_node(lines + "Home/Apps/Sell"))
			await _click(computer.get_node(lines + "Header/StandUp"))
		else:
			await _tap(KEY_ESCAPE)
		await _wait_for_camera()
		if manager.state != InteractionManager.State.WALKING or computer.visible or not camera.current:
			_fail("Did not stand up from the computer")
			return false
		if not camera.global_transform.is_equal_approx(walking_view) or not bedroom.get_node("HUD").visible:
			_fail("Walking view was not restored after the computer")
			return false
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
	event.pressed = pressed
	Input.parse_input_event(event)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)

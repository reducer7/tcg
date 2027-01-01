extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var rent := RentLedger.new()
	if rent.payment_amount() != 12 or rent.next_due_day != 7:
		_fail("The first rent bill is not $12 due on Sunday")
		return
	if rent.pay(6, 11) != 0 or rent.pay(6, 12) != 12:
		_fail("Rent could not be paid in full before the due date")
		return
	if rent.next_due_day != 14 or rent.messages.size() != 1:
		_fail("An early payment did not advance the bill and issue a receipt")
		return

	rent = RentLedger.new()
	if rent.advance_day(7, 8) or rent.stage != RentLedger.Stage.FIRST \
			or rent.deadline_day != 10 or rent.payment_amount() != 12:
		_fail("The first missed rent did not get its Wednesday grace period")
		return
	if rent.pay(10, 11) != 0 or rent.pay(10, 12) != 12:
		_fail("The first late bill allowed a partial payment or rejected full payment")
		return
	if rent.missed_payments != 1 or rent.advance_day(14, 15) \
			or rent.stage != RentLedger.Stage.SECOND or rent.deadline_day != 15:
		_fail("A second missed Sunday did not retain the repeat-miss count")
		return
	if rent.advance_day(15, 16) or rent.stage != RentLedger.Stage.FEES \
			or rent.payment_amount() != 14:
		_fail("The unpaid second bill did not escalate to a rounded-up 10% fee")
		return
	if rent.pay(16, 13) != 0 or rent.pay(16, 14) != 14:
		_fail("The 10% late bill did not require the full rounded amount")
		return

	rent = RentLedger.new()
	rent.advance_day(7, 8)
	rent.advance_day(10, 11)
	rent.advance_day(14, 15)
	var due_before_double_payment := rent.next_due_day
	if rent.stage != RentLedger.Stage.DOUBLED or rent.payment_amount() != 38:
		_fail("Doubled rent did not add the penalties and the following week's rent")
		return
	var bill := rent.note()
	if bill.kind != "overdue" or bill.rows.size() != 3 or bill.tribute != 80 or bill.total != 3800:
		_fail("The overdue notice does not add up: %s" % bill)
		return
	if rent.pay(17, 37) != 0 or rent.pay(17, 38) != 38 \
			or rent.next_due_day != due_before_double_payment + 14:
		_fail("Paying doubled rent did not cover two weeks and advance the due date")
		return

	rent = RentLedger.new()
	rent.advance_day(7, 8)
	rent.advance_day(10, 11)
	if rent.stage != RentLedger.Stage.FEES:
		_fail("An expired first grace period did not add fees")
		return
	rent.advance_day(14, 15)
	if rent.stage != RentLedger.Stage.DOUBLED or rent.payment_amount() != 38:
		_fail("An unpaid fee bill did not progress to doubled rent")
		return
	rent.advance_day(17, 18)
	if rent.stage != RentLedger.Stage.EVICTION or rent.can_pay(18):
		_fail("Doubled rent did not escalate to an unpayable eviction notice")
		return
	if not rent.advance_day(20, 21):
		_fail("Eviction did not trigger after its three-day notice")
		return

	var saved: Dictionary = rent.to_data()
	var loaded := RentLedger.new()
	loaded.load_data(saved)
	if loaded.stage != rent.stage or loaded.messages != rent.messages:
		_fail("Rent status and messages did not survive save data")
		return
	loaded.reset_after_landlord(20)
	if loaded.next_due_day != 21 or loaded.landlord_note.is_empty() \
			or loaded.missed_payments != 0:
		_fail("The landlord's seizure did not restart the rent cycle")
		return

	# The worked example in CARD_VALUES.md.
	if CardUniverse.base_value(0, 490, 350) != 8 or CardUniverse.base_value(0, 490, 98) != 27:
		_fail("Card floor values do not match CARD_VALUES.md")
		return

	var bedroom: Node3D = load("res://scenes/bedroom.tscn").instantiate()
	root.add_child(bedroom)
	current_scene = bedroom
	await process_frame
	var door_panel: Node3D = bedroom.get_node("Door/Panel")
	var notice: Node3D = bedroom.get_node("Door/RentNotice")
	var note_paper := notice.get_node("Paper") as MeshInstance3D
	if notice.position.z <= door_panel.position.z + door_panel.scale.z / 2.0 \
			or notice.transform.basis.z.dot(Vector3.BACK) < 0.99 \
			or absf(notice.rotation.z) < 0.05 \
			or (note_paper.mesh as BoxMesh).size.x >= 0.5 \
			or not notice.has_node("TapeLeft") or not notice.has_node("TapeRight"):
		_fail("The rent notice is not a small, taped note on the hallway-facing side")
		return
	var zoom: CollisionShape3D = notice.get_node("Zoom/Shape")
	if not is_equal_approx(notice.position.x, door_panel.position.x) or not zoom.disabled:
		_fail("The rent notice is not centred, or can be read before there is one")
		return
	bedroom.get_node("Door/DoorInteraction").set_rent_notice("Overdue rent!")
	if zoom.disabled:
		_fail("The rent notice cannot be clicked to read it")
		return
	bedroom.get_node("Door/DoorInteraction").set_rent_notice("")
	var game: GameState = bedroom.get_node("GameState")
	var computer: ComputerUI = bedroom.get_node("ComputerUI")
	var apps := computer.get_node("Desktop/Frame/Workspace/Lines/Home/Apps")
	var bills: Button = apps.get_node("Bills")
	bills.pressed.emit()
	var pay: Button = computer.find_child("PayRent", true, false)
	if pay.disabled:
		_fail("The Bills app did not enable full payment with sufficient funds")
		return
	pay.pressed.emit()
	if bedroom.get_node("HUD/Cash").cash != 25 or game.rent.next_due_day != 14:
		_fail("The Bills app did not deduct rent and advance the due date")
		return
	var messages: Button = apps.get_node("Messages")
	var unread: Label = messages.get_node("Bubble/Count")
	if not messages.get_node("Bubble").visible or unread.text != "1":
		_fail("The Messages app did not show one unread message")
		return
	messages.pressed.emit()
	var message_list: VBoxContainer = computer.find_child("MessageList", true, false)
	var landlord := message_list.get_child(0) as Button
	if message_list.get_child_count() != 1 or not landlord or landlord.text != "Landlord" \
			or (landlord.get_node("Bubble/Count") as Label).text != "1":
		_fail("Messages were not listed by sender with an unread count")
		return
	landlord.pressed.emit()
	if message_list.get_child_count() != 1 \
			or not (message_list.get_child(0) as Label).text.contains("payment of $12"):
		_fail("The Messages app did not show the landlord's receipt")
		return
	if game.rent.unread_count() != 0 or messages.get_node("Bubble").visible:
		_fail("Reading the landlord's messages did not clear the unread bubble")
		return
	(computer.find_child("Back", true, false) as Button).pressed.emit()
	if not message_list.get_child(0) is Button:
		_fail("Back from a thread did not return to the senders")
		return

	bedroom.get_node("HUD/Cash").cash = 11
	bills.pressed.emit()
	var plead: Button = computer.find_child("Plead", true, false)
	if not pay.disabled or game.pay_rent() != 0 or game.rent.messages.size() != 1:
		_fail("Rent accepted a partial payment")
		return
	if plead.visible:
		_fail("Pleading was offered before eviction")
		return

	var announcement: DayAnnouncement = bedroom.get_node("DayAnnouncement")
	var manager: InteractionManager = bedroom.get_node("Interaction")
	var player: CharacterBody3D = bedroom.get_node("Player")
	var line: Label = bedroom.get_node("InteractionUI/Dialogue/Lines/Text")
	game.rent.knock.emit()
	announcement.play()
	if announcement.get_node("Text").text != "Monday, Day 1" or manager.state != InteractionManager.State.WALKING:
		_fail("The knock did not wait for the day to be introduced")
		return
	announcement.finish()
	await create_timer(GameState.TURN_TIME + 0.2).timeout
	if manager.state != InteractionManager.State.DIALOGUE or line.text != "A knock at the door." \
			or not _facing_door(player):
		_fail("The knock did not turn the player to the door with dialogue")
		return
	manager.end_interaction()

	bedroom.get_node("HUD/Cash").cash = 100
	game.rent.stage = RentLedger.Stage.EVICTION
	bills.pressed.emit()
	if not plead.visible or plead.disabled or plead.text != "Plead":
		_fail("Pleading was not offered for an eviction")
		return
	plead.pressed.emit()
	if not plead.disabled or plead.text != "Plea pending. Chances are slim" \
			or game.rent.stage != RentLedger.Stage.EVICTION:
		_fail("Pleading did not just leave the plea pending")
		return
	player.rotation.y = 0.0
	announcement.play()
	game._resolve_eviction()
	announcement.finish()
	await create_timer(GameState.TURN_TIME + 0.2).timeout
	if game.rent.plea_pending or manager.state != InteractionManager.State.DIALOGUE \
			or line.text != "You feel a draft - and that something is missing..." \
			or not _facing_door(player):
		_fail("Waking after the landlord's visit did not turn the player to the open door")
		return
	manager.end_interaction()
	var wallet: CashLabel = bedroom.get_node("HUD/Cash")
	var floated := wallet.get_children().map(func(label: Label) -> String: return label.text)
	if floated != ["-$%d" % (100 - wallet.cash)]:
		_fail("The cash the landlord took was not floated by the funds: %s" % [floated])
		return

	# He has been once, so Monday morning is now enough to bring him back.
	var cards: Array[CardData] = []
	for value in [8, 6000, 2000]:
		var card := game.make_card(cards.size())
		card.value = value
		cards.append(card)
	game.binder.cards.assign(cards)
	game.calendar.day = game.rent.next_due_day + 1
	for short in [false, true]:
		bedroom.get_node("HUD/Cash").cash = 11 if short else 20
		if not game.rent.advance_day(game.calendar.day - 1, game.calendar.day):
			_fail("The landlord did not come back as soon as rent was late")
			return
		game._resolve_eviction()
		if bedroom.get_node("HUD/Cash").cash != (11 if short else 8) \
				or game.binder.cards.size() != (2 if short else 3) \
				or game.rent.notice_text() != "I told you not to be late" or game.game_over:
			_fail("The landlord did not take just the rent owed")
			return
		game.calendar.day = game.rent.next_due_day + 1
	# The cheapest card which covers $12 less 20% is the $20 one, not the $60 one.
	if game.binder.cards != [cards[0], cards[1]]:
		_fail("The landlord did not take the card nearest over the rent")
		return

	# No one card is enough, so he takes several and leaves the cash.
	cards.clear()
	for i in 4:
		var card := game.make_card(i)
		card.value = 500
		cards.append(card)
	game.binder.cards.assign(cards)
	bedroom.get_node("HUD/Cash").cash = 11
	game.rent.stage = RentLedger.Stage.EVICTION
	game._resolve_eviction()
	if bedroom.get_node("HUD/Cash").cash != 11 or game.binder.cards.size() != 1 or game.game_over:
		_fail("The landlord did not take several cards to make up the rent")
		return
	var taken_message: String = game.rent.messages[-1].text
	if not taken_message.begins_with("I told you not to be late\n\nI took:\n") \
			or taken_message.contains("cash") or not taken_message.contains("$5.00"):
		_fail("The landlord's message did not list what he took: " + taken_message)
		return
	var slip := game.rent.note()
	var listed := 0
	for row: Array in slip.rows:
		listed += row[3]
	var reader: NoteInteractable = bedroom.get_node("Door/RentNotice/Zoom")
	reader.arrived(null)
	if slip.kind != "confiscation" or slip.owed != 1200 or slip.taken != listed \
			or slip.taken < slip.owed or not reader.is_reading():
		_fail("The note on the door did not itemise what he took: %s" % slip)
		return
	reader.leaving()

	# A taken card leaves its pocket marked, unless a spare copy fills it.
	var binder := game.binder
	var kept := game.make_card(game.universe.first_id(CardUniverse.combination(0, 0, CardData.Finish.STANDARD)))
	var gone := game.make_card(game.universe.first_id(CardUniverse.combination(0, 0, CardData.Finish.FOIL)))
	binder.cards.assign([kept])
	binder.missing.assign([kept, gone])
	binder.open(Vector2.ZERO)
	var marked := range(CardBinder.POCKETS_PER_SPREAD).filter(
			func(i: int) -> bool: return binder.get_pocket(i).get_node("Missing").visible)
	if marked != [int(CardData.Finish.FOIL)] or not binder.get_pocket(marked[0]).disabled:
		_fail("The binder did not mark just the taken card's pocket as missing: %s" % [marked])
		return
	binder.cards.clear()
	binder.open(Vector2.ZERO)
	if not binder.get_pocket(0).get_node("Missing").visible:
		_fail("A page whose cards were all taken was lost from the binder")
		return
	binder.hide()

	# Marked cards are sold overnight for whole dollars, the change is kept, and
	# only a pocket left empty says so.
	var delivery: Delivery = bedroom.get_node("Delivery")
	var standard := game.universe.first_id(CardUniverse.combination(0, 0, CardData.Finish.STANDARD))
	var copies := [game.make_card(standard), game.make_card(standard + 1)]
	var foil := game.make_card(gone.id)
	copies[0].value = 150
	copies[1].value = 150
	foil.value = 75
	binder.missing.clear()
	binder.cards.assign([copies[0], copies[1], foil])
	binder.mark_duplicates()
	binder.mark_duplicates()
	if binder.for_sale.size() != 1 or not delivery.has_sale():
		_fail("Selling duplicates did not mark all but one copy")
		return
	binder.set_for_sale(foil, true)
	bedroom.get_node("HUD/Cash").cash = 1
	game.sell_marked()
	if bedroom.get_node("HUD/Cash").cash != 3 or game.credit != 25 or delivery.has_sale() \
			or binder.cards.size() != 1 or game.sales[-1].cents != 225 \
			or game.universe.state[foil.id] != CardUniverse.State.SUPPLY:
		_fail("The marked cards were not sold")
		return
	binder.open(Vector2.ZERO)
	var labelled := range(CardBinder.POCKETS_PER_SPREAD).filter(
			func(i: int) -> bool: return binder.get_pocket(i).get_node("Missing").visible)
	if labelled != [int(CardData.Finish.FOIL)] \
			or binder.get_pocket(labelled[0]).get_node("Missing").text != "Sold":
		_fail("The binder did not mark just the emptied pocket as sold: %s" % [labelled])
		return
	binder.hide()
	binder.set_for_sale(binder.cards[0], true)
	game.sell_marked()
	if bedroom.get_node("HUD/Cash").cash != 4 or game.credit != 75:
		_fail("Kept change was not added to the next sale")
		return
	binder.sold.clear()

	bedroom.get_node("HUD/Cash").cash = 11
	game.binder.cards.clear()
	var messages_before := game.rent.messages.size()
	game.rent.stage = RentLedger.Stage.EVICTION
	game._resolve_eviction()
	await create_timer(GameState.GAME_OVER_FADE_DURATION + 0.5).timeout
	var door: DoorInteractable = bedroom.get_node("Door/DoorInteraction")
	var game_over: MenuPanel = game.find_child("GameOverPanel", true, false)
	if not game_over:
		_fail("The game-over stats panel was not displayed")
		return
	var has_menu_button := false
	for button: Button in game_over.find_children("*", "Button", true, false):
		if button.text == "Back to start screen":
			has_menu_button = true
	var expected_player_position := Vector3(
			2.1, 0.875, 3.8 + GameState.EVICTION_STEP_BACK)
	if game.rent.messages.size() != messages_before or door.is_open \
			or not (bedroom.get_node("Player") as CharacterBody3D).position \
					.is_equal_approx(expected_player_position) \
			or not has_menu_button:
		_fail("Insufficient assets did not reach the hall game-over screen")
		return
	bedroom.queue_free()
	print("Rent due dates, payment rules, penalties and eviction checks passed.")
	quit(0)


func _facing_door(player: CharacterBody3D) -> bool:
	var camera: Camera3D = player.get_node("Camera3D")
	var to_door := Vector3(2.1, 1.2, 2.73) - camera.global_position
	return -camera.global_basis.z.dot(to_door.normalized()) > 0.99


func _fail(message: String) -> void:
	push_error(message)
	quit(1)

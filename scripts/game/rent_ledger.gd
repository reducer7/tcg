class_name RentLedger
extends RefCounted
## The weekly rent bill, its late-payment stages and landlord messages.

signal changed
signal knock

enum Stage { CURRENT, FIRST, SECOND, FEES, DOUBLED, EVICTION }

const WEEKLY_RENT := 12
const LANDLORD := "Landlord"
const FIRST_VISIT_NOTE := "I have helped myself to square the ledger, don't be late again!"
const REPEAT_VISIT_NOTE := "I told you not to be late"
const WEEKDAYS: Array[String] = [
	"Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]

var next_due_day := 7
var missed_payments := 0
var stage := Stage.CURRENT
var stage_started_day := 0
var deadline_day := 0
var eviction_day := 0
var last_paid_day := 0
var last_paid_due_day := 0
var paid_notice_until_day := 0
var total_paid := 0
var landlord_note := ""
## What he took on his last visit, for the note he left: rows of
## [name, quantity, "", cents], what was owed and what it came to, in cents.
var receipt := {}
var messages: Array[Dictionary] = []
## Pleading changes nothing, but the player is left hoping.
var plea_pending := false
## Once he has helped himself, there are no more grace periods.
var landlord_visited := false


func payment_amount() -> int:
	match stage:
		Stage.FEES:
			return _total(_bill_rows())
		Stage.DOUBLED:
			return _total(_bill_rows())
		Stage.EVICTION:
			return 0
		_:
			return WEEKLY_RENT


func can_pay(day: int) -> bool:
	return stage != Stage.EVICTION and (stage == Stage.CURRENT or day <= deadline_day)


func pay(day: int, funds: int) -> int:
	var amount := payment_amount()
	if amount == 0 or funds < amount or not can_pay(day):
		return 0

	var was_late := stage != Stage.CURRENT
	if not was_late:
		missed_payments = 0
		landlord_note = ""
		receipt = {}
	last_paid_due_day = next_due_day
	last_paid_day = day
	paid_notice_until_day = day + (7 - (day - 1) % 7)
	var weeks_covered := 2 if stage == Stage.DOUBLED else 1
	next_due_day += 7 * weeks_covered
	total_paid += amount
	stage = Stage.CURRENT
	stage_started_day = 0
	deadline_day = 0
	eviction_day = 0
	_add_message(day, "Your rent payment of $%d has been received. Thank you. Rent is next due Sunday." % amount)
	changed.emit()
	return amount


func plead() -> void:
	if stage != Stage.EVICTION or plea_pending:
		return
	plea_pending = true
	changed.emit()


## Everyone who has sent a message, most recent first.
func senders() -> Array[String]:
	var names: Array[String] = []
	for i in range(messages.size() - 1, -1, -1):
		var sender := _sender(messages[i])
		if sender not in names:
			names.append(sender)
	return names


func messages_from(sender: String) -> Array[Dictionary]:
	return messages.filter(func(message: Dictionary) -> bool: return _sender(message) == sender)


## Unread messages from one sender, or from everyone if none is named.
func unread_count(sender := "") -> int:
	return messages.filter(func(message: Dictionary) -> bool:
		return not message.get("read", false) and (sender.is_empty() or _sender(message) == sender)).size()


func mark_read(sender: String) -> void:
	if unread_count(sender) == 0:
		return
	for message in messages_from(sender):
		message.read = true
	changed.emit()


## Advances the rent clock after one night. Returns true when the landlord is due
## to collect, or evict.
func advance_day(previous_day: int, current_day: int) -> bool:
	if stage == Stage.EVICTION and current_day >= eviction_day:
		return true
	if landlord_visited and stage == Stage.CURRENT and previous_day == next_due_day:
		return true

	if stage != Stage.CURRENT:
		if current_day > deadline_day:
			match stage:
				Stage.FIRST, Stage.SECOND:
					_set_stage(Stage.FEES, current_day)
				Stage.FEES:
					_set_stage(Stage.DOUBLED, current_day)
				Stage.DOUBLED:
					_set_stage(Stage.EVICTION, current_day)
		return false

	if previous_day == next_due_day:
		missed_payments += 1
		var missed_stage := Stage.FIRST if missed_payments == 1 else Stage.SECOND
		if missed_payments >= 3:
			missed_stage = Stage.FEES
		_set_stage(missed_stage, current_day)
	return false


func notice_text() -> String:
	if stage == Stage.CURRENT:
		return landlord_note
	match stage:
		Stage.FIRST, Stage.SECOND:
			return "Overdue rent!"
		Stage.FEES:
			return "Overdue rent!\nFees applied 10%"
		Stage.DOUBLED:
			return "Overdue rent!\nRent doubled this week!"
		Stage.EVICTION:
			return "Overdue rent!\nEviction in three days"
		_:
			return ""


## What the note on the door sets out, or nothing if there is no note.
func note() -> Dictionary:
	if stage == Stage.EVICTION:
		return {kind = "eviction"}
	if stage != Stage.CURRENT:
		var rows := _bill_rows()
		var cents := 0
		for row: Array in rows:
			cents += row[3]
		var total := _total(rows) * 100
		# His tribute is whatever rounds the bill up to a whole dollar.
		return {kind = "overdue", rows = rows, tribute = total - cents, total = total}
	if landlord_note.is_empty():
		return {}
	var note := {kind = "confiscation", handwritten = landlord_note, rows = [], owed = 0, taken = 0}
	note.merge(receipt, true)
	return note


## The lines of an overdue bill, as [name, quantity, status, cents].
func _bill_rows() -> Array:
	var rows := [["Rent 1 week", 1, "OVERDUE", WEEKLY_RENT * 100]]
	if stage == Stage.FEES or stage == Stage.DOUBLED:
		rows.append(["Rent +10%", 1, "PENALTY", WEEKLY_RENT * 10])
	if stage == Stage.DOUBLED:
		rows.append(["Rent Doubled", 1, "PENALTY", WEEKLY_RENT * 200])
	return rows


## A bill's total, rounded up to a whole dollar.
static func _total(rows: Array) -> int:
	var cents := 0
	for row: Array in rows:
		cents += row[3]
	return ceili(cents / 100.0)


func reminder_text(day: int) -> String:
	if stage == Stage.FEES:
		return "Pay Rent today! +10%"
	if stage == Stage.DOUBLED:
		return "Pay Rent today! Doubled!"
	if stage == Stage.EVICTION:
		return "Pay Rent today! Eviction in three days!"
	if stage != Stage.CURRENT:
		return "Pay Rent today!"
	if day >= next_due_day:
		return "Pay Rent today!"
	if day >= last_paid_due_day and day < paid_notice_until_day:
		return "Pay Rent today! ✓"
	return ""


func reminder_visible(day: int) -> bool:
	return not reminder_text(day).is_empty()


func rent_paid_on_calendar(day: int) -> bool:
	return last_paid_due_day > 0 and day >= last_paid_due_day and day < next_due_day


func status_text(day: int) -> String:
	if stage == Stage.CURRENT:
		if day >= next_due_day:
			return "Rent is due now: $%d." % WEEKLY_RENT
		return "Rent is current.\n$%d due Sunday, Day %d." % [WEEKLY_RENT, next_due_day]
	if stage == Stage.EVICTION:
		return "Eviction is pending.\nYou can no longer pay this bill."
	return "Overdue rent: $%d.\nPay by %s, Day %d." % [
		payment_amount(), WEEKDAYS[(deadline_day - 1) % WEEKDAYS.size()], deadline_day]


## What the landlord takes when he lets himself in: the doubled bill on his first
## visit, and a week's rent after that.
func collection_amount() -> int:
	if landlord_visited:
		return WEEKLY_RENT
	return ceili(WEEKLY_RENT * 3.1)


func reset_after_landlord(day: int, taken := "", taken_receipt := {}) -> void:
	receipt = taken_receipt
	missed_payments = 0
	stage = Stage.CURRENT
	stage_started_day = 0
	deadline_day = 0
	eviction_day = 0
	next_due_day = day + (7 - day % 7)
	last_paid_day = 0
	last_paid_due_day = 0
	paid_notice_until_day = 0
	plea_pending = false
	landlord_note = REPEAT_VISIT_NOTE if landlord_visited else FIRST_VISIT_NOTE
	landlord_visited = true
	_add_message(day, landlord_note if taken.is_empty() else "%s\n\nI took:\n%s" % [landlord_note, taken])
	changed.emit()


func load_data(data: Dictionary) -> void:
	next_due_day = int(data.get("next_due_day", 7))
	missed_payments = int(data.get("missed_payments", 0))
	stage = int(data.get("stage", Stage.CURRENT))
	stage_started_day = int(data.get("stage_started_day", 0))
	deadline_day = int(data.get("deadline_day", 0))
	eviction_day = int(data.get("eviction_day", 0))
	last_paid_day = int(data.get("last_paid_day", 0))
	last_paid_due_day = int(data.get("last_paid_due_day", 0))
	paid_notice_until_day = int(data.get("paid_notice_until_day", 0))
	total_paid = int(data.get("total_paid", 0))
	landlord_note = String(data.get("landlord_note", ""))
	receipt = data.get("receipt", {})
	messages.assign(data.get("messages", []))
	plea_pending = bool(data.get("plea_pending", false))
	# Saves from before this was recorded still have his first note.
	landlord_visited = bool(data.get("landlord_visited", messages.any(
			func(message: Dictionary) -> bool:
				return message.text == "I helped myself - do not be late next time!")))
	changed.emit()


func to_data() -> Dictionary:
	return {
		next_due_day = next_due_day,
		missed_payments = missed_payments,
		stage = stage,
		stage_started_day = stage_started_day,
		deadline_day = deadline_day,
		eviction_day = eviction_day,
		last_paid_day = last_paid_day,
		last_paid_due_day = last_paid_due_day,
		paid_notice_until_day = paid_notice_until_day,
		total_paid = total_paid,
		landlord_note = landlord_note,
		receipt = receipt,
		messages = messages,
		plea_pending = plea_pending,
		landlord_visited = landlord_visited,
	}


func _set_stage(next: Stage, day: int) -> void:
	stage = next
	stage_started_day = day
	match stage:
		Stage.FIRST:
			deadline_day = next_due_day + 3
			_add_message(day, "Your rent is overdue. Please pay immediately.")
		Stage.SECOND:
			deadline_day = next_due_day + 1
			_add_message(day, "Your rent is overdue. Please pay immediately.")
		Stage.FEES:
			deadline_day = day + 3
			_add_message(day, "Your rent is overdue. A 10% fee has been applied. Please pay immediately.")
		Stage.DOUBLED:
			deadline_day = day + 2
			_add_message(day, "Your rent is overdue. Fees have been applied, rent is doubled, and next week's rent is due. Please pay immediately.")
		Stage.EVICTION:
			deadline_day = 0
			eviction_day = day + 3
			_add_message(day, "Your rent is overdue. Eviction in three days!")
	knock.emit()
	changed.emit()


func _add_message(day: int, text: String) -> void:
	messages.append({day = day, text = text, sender = LANDLORD, read = false})


static func _sender(message: Dictionary) -> String:
	return message.get("sender", LANDLORD)

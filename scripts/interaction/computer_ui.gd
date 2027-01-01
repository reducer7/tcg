class_name ComputerUI
extends CanvasLayer
## The desktop, which grows out of the monitor while the player is seated.

signal stand_up_requested

## Where the player's money is kept.
@export var wallet: CashLabel
## Whose market the research app reports on.
@export var game: GameState

const OPEN_TIME := 0.4
const CLOSE_TIME := 0.3
## Leaves the bedroom showing around the desktop.
const MARGIN := Vector2(56.0, 36.0)
const DESCRIPTIONS := {
	"Buy": "Where would you like to shop?",
	"Sell": "Card - S - Mart buys any card at its floor price.",
	"Messages": "Read contacts and notifications.",
	"Bills": "Review and pay rent.",
	"Research": "",
	"Orders": "",
}
## The most news and sales the research app lists.
const REPORT_LINES := 8

@onready var _backdrop: Control = $Desktop/Backdrop
@onready var _frame: Control = $Desktop/Frame
@onready var _blocker: Control = $Desktop/Blocker
@onready var _funds: Label = $Desktop/Frame/Workspace/Lines/Header/Funds
@onready var _stand_up: Button = $Desktop/Frame/Workspace/Lines/Header/StandUp
@onready var _home: Control = $Desktop/Frame/Workspace/Lines/Home
@onready var _apps: Control = $Desktop/Frame/Workspace/Lines/Home/Apps
@onready var _app: Control = $Desktop/Frame/Workspace/Lines/App
@onready var _back: Button = $Desktop/Frame/Workspace/Lines/App/Bar/Back
@onready var _heading: Label = $Desktop/Frame/Workspace/Lines/App/Bar/Heading
@onready var _body: Control = $Desktop/Frame/Workspace/Lines/App/Body
@onready var _description: Label = $Desktop/Frame/Workspace/Lines/App/Body/Description
@onready var _report: ScrollContainer = $Desktop/Frame/Workspace/Lines/App/Report
@onready var _report_text: Label = $Desktop/Frame/Workspace/Lines/App/Report/Text
@onready var _footer: Label = $Desktop/Frame/Workspace/Lines/Footer
var _rent_panel := VBoxContainer.new()
var _rent_summary := Label.new()
var _rent_payment := Button.new()
var _rent_plea := Button.new()
var _rent_feedback := Label.new()
var _messages_panel := ScrollContainer.new()
var _messages_list := VBoxContainer.new()
var _messages_bubble: PanelContainer
## Where to buy from, and Card - S - Mart's shop.
var _sellers := HBoxContainer.new()
var _store: PackStore
var _market: MarketPanel
var _orders: OrdersPanel
var _sales: SalePanel
## Whose messages are open, or empty while the senders are listed.
var _sender := ""

## How far the desktop has grown: 0 sits on the monitor, 1 is fully open.
var _progress := 0.0:
	set(value):
		_progress = value
		_layout()
var _camera: Camera3D
var _screen: Node3D
var _current: Button
var _tween: Tween


func _ready() -> void:
	for app: Button in _apps.get_children():
		app.pressed.connect(_show_app.bind(app))
	_back.pressed.connect(_step_back)
	_stand_up.pressed.connect(stand_up_requested.emit)
	get_viewport().size_changed.connect(_layout)
	wallet.changed.connect(_show_funds)
	if game:
		game.rent.changed.connect(_refresh_account)
		_build_account_apps()
		_build_sellers()
	_show_funds()
	hide()


func _show_funds() -> void:
	_funds.text = "Funds: " + wallet.text
	_refresh_account()


func _build_account_apps() -> void:
	_rent_panel.name = "BillsPanel"
	_rent_summary.name = "RentSummary"
	_rent_payment.name = "PayRent"
	_rent_feedback.name = "RentFeedback"
	_rent_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rent_payment.pressed.connect(_pay_rent)
	_rent_panel.add_child(_rent_summary)
	_rent_panel.add_child(_rent_payment)
	_rent_plea.name = "Plead"
	_rent_plea.pressed.connect(func() -> void: game.rent.plead())
	_rent_panel.add_child(_rent_plea)
	_messages_bubble = _add_bubble(_apps.get_node("Messages"))
	_rent_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rent_panel.add_child(_rent_feedback)
	_rent_panel.hide()
	_body.add_child(_rent_panel)

	_messages_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_messages_list.name = "MessageList"
	_messages_panel.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_messages_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_messages_panel.add_child(_messages_list)
	_messages_panel.hide()
	_body.add_child(_messages_panel)


func _build_sellers() -> void:
	_sellers.name = "Sellers"
	_sellers.alignment = BoxContainer.ALIGNMENT_CENTER
	_sellers.add_theme_constant_override("separation", 16)
	for seller in [["Mart", "Card - S - Mart", _show_store], ["Market", "Open market", _show_market]]:
		var button := Button.new()
		button.name = seller[0]
		button.text = seller[1]
		button.theme_type_variation = &"AppButton"
		button.custom_minimum_size = Vector2(320, 160)
		button.pressed.connect(seller[2])
		_sellers.add_child(button)
	_sellers.hide()
	_body.add_child(_sellers)


## Built on first use, as the shelf whose wrappers it sells must be ready.
func _show_store() -> void:
	if not _store:
		_store = PackStore.new()
		_store.game = game
		_store.wallet = wallet
		_body.add_child(_store)
	_sellers.hide()
	_description.hide()
	_store.show()
	_store.show_series(_store.series)
	_heading.text = "Buy - Card - S - Mart"
	_footer.text = "[Esc] Back to Buy"
	_focus()


func _show_market() -> void:
	if not _market:
		_market = MarketPanel.new()
		_market.game = game
		_body.add_child(_market)
	else:
		_market.refresh()
	_sellers.hide()
	_description.hide()
	_market.show()
	_heading.text = "Buy - Open market"
	_footer.text = "[Esc] Back to Buy"
	_focus()


func _pay_rent() -> void:
	var paid := game.pay_rent()
	if paid > 0:
		_rent_feedback.text = "Payment received. The landlord's receipt is in Messages."
	elif game.rent.stage == RentLedger.Stage.EVICTION:
		_rent_feedback.text = "This bill can no longer be paid."
	else:
		_rent_feedback.text = "Insufficient funds. Rent cannot be paid partially."
	_refresh_account()


func _refresh_account() -> void:
	if not game or not is_instance_valid(_rent_summary):
		return
	_rent_summary.text = game.rent.status_text(game.calendar.day)
	var amount := game.rent.payment_amount()
	_rent_payment.text = "Pay $%d" % amount if amount > 0 else "Eviction notice"
	_rent_payment.disabled = not game.rent.can_pay(game.calendar.day) or wallet.cash < amount
	var evicting := game.rent.stage == RentLedger.Stage.EVICTION
	_rent_plea.visible = evicting
	_rent_plea.text = "Plea pending. Chances are slim" if game.rent.plea_pending else "Plead"
	_rent_plea.disabled = game.rent.plea_pending
	if wallet.cash < amount and amount > 0:
		_rent_feedback.text = "You need $%d. Cards and partial payments are not accepted." % amount
	elif evicting or game.rent.can_pay(game.calendar.day):
		_rent_feedback.text = ""
	_refresh_messages()
	if _store and _store.visible:
		_store.refresh()
	if _market and _market.visible:
		_market.refresh()
	if _orders and _orders.visible:
		_orders.refresh()


func _refresh_messages() -> void:
	_set_bubble(_messages_bubble, game.rent.unread_count())
	for child in _messages_list.get_children():
		_messages_list.remove_child(child)
		child.queue_free()
	if game.rent.messages.is_empty():
		_add_message_label("No messages.")
	elif _sender.is_empty():
		for sender in game.rent.senders():
			var button := Button.new()
			button.name = sender
			button.text = sender
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.custom_minimum_size.y = 48.0
			button.pressed.connect(_open_thread.bind(sender))
			_messages_list.add_child(button)
			_set_bubble(_add_bubble(button), game.rent.unread_count(sender))
	else:
		var recent := game.rent.messages_from(_sender).slice(-20)
		recent.reverse()
		for message: Dictionary in recent:
			_add_message_label("Day %d\n%s" % [message.day, message.text])


func _open_thread(sender: String) -> void:
	_sender = sender
	_heading.text = "Messages - " + sender
	_footer.text = "[Esc] Back to Messages"
	game.rent.mark_read(sender)
	_refresh_messages()
	_messages_panel.scroll_vertical = 0
	_focus()


## A number in a circle on the corner of a button, hidden while it is zero.
static func _add_bubble(button: Button) -> PanelContainer:
	var bubble := PanelContainer.new()
	bubble.name = "Bubble"
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var circle := StyleBoxFlat.new()
	circle.bg_color = Color("d99a45")
	circle.set_corner_radius_all(14)
	circle.set_content_margin_all(2.0)
	bubble.add_theme_stylebox_override("panel", circle)
	var count := Label.new()
	count.name = "Count"
	count.custom_minimum_size = Vector2(24, 24)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count.add_theme_color_override("font_color", Color("160e1c"))
	count.add_theme_font_size_override("font_size", 16)
	bubble.add_child(count)
	button.add_child(bubble)
	bubble.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 8)
	bubble.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bubble.hide()
	return bubble


static func _set_bubble(bubble: PanelContainer, unread: int) -> void:
	(bubble.get_node("Count") as Label).text = str(unread)
	bubble.visible = unread > 0


func _add_message_label(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_messages_list.add_child(label)


func open(camera: Camera3D, screen: Node3D) -> void:
	_camera = camera
	_screen = screen
	_current = _apps.get_child(0)
	_blocker.show()
	_show_home()
	_progress = 0.0
	show()
	_grow(1.0, OPEN_TIME).tween_callback(func() -> void:
		_blocker.hide()
		_focus())


## Returns how long the desktop takes to shrink back into the monitor.
func close() -> float:
	if not visible:
		return 0.0
	_blocker.show()
	get_viewport().gui_release_focus()
	var duration := CLOSE_TIME * _progress
	_grow(0.0, duration).tween_callback(hide)
	return duration


## Steps back out of an app. Returns false if there is nowhere to go but out.
func go_back() -> bool:
	if _blocker.visible or not _app.visible:
		return false
	_step_back()
	return true


## Out of a sender's messages to the list of senders, out of the shop or market to
## the choice of sellers, and otherwise home.
func _step_back() -> void:
	if _sender.is_empty() and not (_store and _store.visible) \
			and not (_market and _market.visible):
		_show_home()
	else:
		_show_app(_current)


func _grow(to: float, duration: float) -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "_progress", to, duration)
	return _tween


func _show_home() -> void:
	_sender = ""
	_app.hide()
	_home.show()
	_footer.text = "[Esc] Stand up"
	_focus()


func _show_app(app: Button) -> void:
	_current = app
	_sender = ""
	_heading.text = app.text
	_description.text = DESCRIPTIONS[app.name]
	var research := app.name == &"Research" and game != null
	var bills := app.name == &"Bills"
	var messages := app.name == &"Messages"
	var buying := app.name == &"Buy" and game != null
	var ordering := app.name == &"Orders" and game != null
	var selling := app.name == &"Sell" and game != null
	_body.visible = not research
	_report.visible = research
	$Desktop/Frame/Workspace/Lines/App/Body/Placeholder.visible = \
			not (bills or messages or research or buying or ordering or selling)
	_description.visible = not (ordering or selling)
	_sellers.visible = buying
	if selling:
		if not _sales:
			_sales = SalePanel.new()
			_sales.game = game
			_body.add_child(_sales)
		else:
			_sales.refresh()
	if _sales:
		_sales.visible = selling
	if _store:
		_store.hide()
	if _market:
		_market.hide()
	if ordering and not _orders:
		_orders = OrdersPanel.new()
		_orders.game = game
		_body.add_child(_orders)
	if _orders:
		_orders.visible = ordering
		if ordering:
			_orders.refresh()
	_rent_panel.visible = bills
	_messages_panel.visible = messages
	if research:
		_report_text.text = _market_report()
		_report.scroll_vertical = 0
	elif bills or messages:
		_refresh_account()
		if messages:
			_messages_panel.scroll_vertical = 0
	_home.hide()
	_app.show()
	_footer.text = "[Esc] Back to Home"
	_focus()


func _market_report() -> String:
	var universe := game.universe
	var market := game.market
	var lines: PackedStringArray = [
		"Unopened supply: %d of %d cards" % [universe.state.count(CardUniverse.State.SUPPLY), universe.size()],
		"Discovered: %d cards" % universe.discovered.count(1),
		"Listed for sale: %d cards" % market.asks.size(),
	]
	if market.last_night.is_empty():
		lines.append("\nThe other collectors have not traded yet. Check back tomorrow.")
		return "\n".join(lines)
	lines.append("Last night: %d packs opened, %d cards listed, %d sold" % [
			market.last_night.opened, market.last_night.listed, market.last_night.sold])

	lines.append("\nNEWS")
	for event: Array in _latest(market.events):
		lines.append("Day %d - %s" % event)
	if market.events.is_empty():
		lines.append("Nothing remarkable yet.")

	# Only what has been seen on the market, and still held.
	var holdings := {}
	for id: int in market.known:
		if universe.owner[id] == market.known[id]:
			holdings.get_or_add(market.known[id], []).append("%s %s" % [
					universe.name_of(id), CardData.FINISH_NAMES[universe.finish_of(id)]])
	lines.append("\nKNOWN HOLDINGS")
	var owners := holdings.keys()
	owners.sort()
	for card_owner: int in owners:
		var titles: Array = holdings[card_owner]
		titles.sort()
		var more := titles.size() - REPORT_LINES
		lines.append("%s (%d): %s%s" % [CollectorMarket.collector_name(card_owner), titles.size(),
				", ".join(titles.slice(0, REPORT_LINES)), " and %d more" % more if more > 0 else ""])
	if owners.is_empty():
		lines.append("Nothing yet.")

	lines.append("\nLATEST SALES")
	for sale: Array in _latest(market.sales):
		var id: int = sale[1]
		lines.append("Day %d - %s %s, %s to %s, $%d" % [sale[0], universe.name_of(id),
				CardData.FINISH_NAMES[universe.finish_of(id)], CollectorMarket.collector_name(sale[2]),
				CollectorMarket.collector_name(sale[3]), sale[4]])
	return "\n".join(lines)


## The newest entries, newest first.
static func _latest(entries: Array) -> Array:
	var latest := entries.slice(-REPORT_LINES)
	latest.reverse()
	return latest


# Gives the keyboard somewhere to start once the desktop is usable.
func _focus() -> void:
	if not _blocker.visible:
		var button: Button = _back if _app.visible else _current
		button.grab_focus()


func _layout() -> void:
	if not _camera:
		return
	var top_left := _camera.unproject_position(_screen.global_transform * Vector3(-0.5, 0.5, 0.5))
	var bottom_right := _camera.unproject_position(_screen.global_transform * Vector3(0.5, -0.5, 0.5))
	var full := get_viewport().get_visible_rect().grow_individual(-MARGIN.x, -MARGIN.y, -MARGIN.x, -MARGIN.y)
	_frame.size = full.size
	_frame.position = top_left.lerp(full.position, _progress)
	_frame.scale = (bottom_right - top_left).lerp(full.size, _progress) / full.size
	_frame.modulate.a = clampf(_progress * 3.0, 0.0, 1.0)
	_backdrop.modulate.a = _progress

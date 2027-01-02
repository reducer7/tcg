class_name ComputerUI
extends CanvasLayer
## CardOS, the desktop which grows out of the monitor while the player is seated.

signal stand_up_requested

## Where the player's money is kept.
@export var wallet: CashLabel
## Whose market the research app reports on.
@export var game: GameState

const OPEN_TIME := 0.4
const CLOSE_TIME := 0.3
const DESCRIPTIONS := {
	"Mart": "Card - S - Mart sells booster packs, and buys any card at its floor price.",
	"Market": "",
	"Messages": "Read contacts and notifications.",
	"Bills": "Review and pay rent.",
	"Research": "",
	"Orders": "",
	"Bin": "The garbage bin is empty.",
}
## The most news and sales the research app lists.
const REPORT_LINES := 8

@onready var _desktop: Control = $Desktop
@onready var _backdrop: Control = $Desktop/Backdrop
@onready var _frame: Control = $Desktop/Frame
@onready var _blocker: Control = $Desktop/Blocker
@onready var _workspace: Control = $Desktop/Frame/Workspace
@onready var _wallpaper: TextureRect = $Desktop/Frame/Workspace/Wallpaper
@onready var _home: Control = $Desktop/Frame/Workspace/Lines/Home
@onready var _apps: Control = $Desktop/Frame/Workspace/Lines/Home/Apps
@onready var _app: Control = $Desktop/Frame/Workspace/Lines/App
@onready var _back: Button = $Desktop/Frame/Workspace/Lines/App/Lines/Bar/Back
@onready var _heading: Label = $Desktop/Frame/Workspace/Lines/App/Lines/Bar/Heading
@onready var _body: Control = $Desktop/Frame/Workspace/Lines/App/Lines/Body
@onready var _description: Label = $Desktop/Frame/Workspace/Lines/App/Lines/Body/Description
@onready var _report: ScrollContainer = $Desktop/Frame/Workspace/Lines/App/Lines/Report
@onready var _report_text: Label = $Desktop/Frame/Workspace/Lines/App/Lines/Report/Text
@onready var _footer: Label = $Desktop/Frame/Workspace/Lines/App/Lines/Footer
@onready var _taskbar: Control = $Desktop/Frame/Workspace/Lines/Taskbar
@onready var _start: Button = $Desktop/Frame/Workspace/Lines/Taskbar/Items/Start
@onready var _mail: Button = $Desktop/Frame/Workspace/Lines/Taskbar/Items/Tray/Row/Mail
@onready var _funds: Label = $Desktop/Frame/Workspace/Lines/Taskbar/Items/Tray/Row/Funds
@onready var _date: Label = $Desktop/Frame/Workspace/Lines/Taskbar/Items/Tray/Row/Date
@onready var _stand_up: Button = $Desktop/Frame/Workspace/Lines/Taskbar/Items/StandUp
## The Start menu and whatever catches the clicks which close it.
var _overlay := Control.new()
var _menu := PanelContainer.new()
var _menu_items := VBoxContainer.new()
var _rent_panel := VBoxContainer.new()
var _rent_summary := Label.new()
var _rent_payment := Button.new()
var _rent_plea := Button.new()
var _rent_feedback := Label.new()
var _messages_panel := ScrollContainer.new()
var _messages_list := VBoxContainer.new()
var _messages_bubble: PanelContainer
var _mail_bubble: PanelContainer
## Whether to buy from Card - S - Mart or sell to it.
var _mart_choices := HBoxContainer.new()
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
	_desktop.theme = CardOSArt.theme(_desktop.theme)
	for app: Button in _apps.get_children():
		_add_icon(app)
		app.pressed.connect(_show_app.bind(app))
	_build_wallpaper()
	_build_start_menu()
	_mail.icon = CardOSArt.icon("Messages")
	_mail.pressed.connect(func() -> void: _show_app(_apps.get_node("Messages")))
	_back.pressed.connect(_step_back)
	_stand_up.pressed.connect(stand_up_requested.emit)
	get_viewport().size_changed.connect(_layout)
	wallet.changed.connect(_show_funds)
	if game:
		game.rent.changed.connect(_refresh_account)
		_build_account_apps()
		_build_mart_choices()
	_show_funds()
	hide()


## The picture above a desktop icon's label.
static func _add_icon(app: Button) -> void:
	var picture := TextureRect.new()
	picture.name = "Picture"
	picture.texture = CardOSArt.icon(app.name, 2)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	app.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 1)


## The tiled wallpaper, with the logo and name in the middle of the desktop.
func _build_wallpaper() -> void:
	_wallpaper.texture = CardOSArt.wallpaper()
	_wallpaper.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

	var brand := VBoxContainer.new()
	brand.name = "Brand"
	brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand.alignment = BoxContainer.ALIGNMENT_CENTER
	brand.add_theme_constant_override("separation", 8)
	var logo := CardOSLogo.new()
	logo.custom_minimum_size = Vector2(170, 238)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	brand.add_child(logo)
	var word := HBoxContainer.new()
	word.alignment = BoxContainer.ALIGNMENT_CENTER
	word.add_theme_constant_override("separation", 0)
	for part in [["Card", CardOSArt.CREAM], ["OS", CardOSArt.AMBER]]:
		var label := Label.new()
		label.text = part[0]
		label.add_theme_font_size_override("font_size", 72)
		label.add_theme_color_override("font_color", part[1])
		label.add_theme_color_override("font_shadow_color", CardOSArt.NIGHT)
		label.add_theme_constant_override("shadow_offset_x", 4)
		label.add_theme_constant_override("shadow_offset_y", 4)
		word.add_child(label)
	brand.add_child(word)
	var shop := Label.new()
	shop.text = "CARD - S - MART"
	shop.theme_type_variation = &"Muted"
	shop.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand.add_child(shop)
	_home.add_child(brand)
	_home.move_child(brand, 0)
	brand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_start_menu() -> void:
	_overlay.name = "Overlay"
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_workspace.add_child(_overlay)

	# Anywhere above the taskbar closes the menu.
	var catcher := Control.new()
	catcher.name = "Catcher"
	_overlay.add_child(catcher)
	catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	catcher.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			_close_menu())

	_menu.name = "StartMenu"
	_menu.theme_type_variation = &"MenuFrame"
	var columns := HBoxContainer.new()
	columns.name = "Columns"
	var strip := Control.new()
	strip.custom_minimum_size.x = 38.0
	var fade := CardOSArt.gradient(true)
	strip.draw.connect(func() -> void:
		strip.draw_style_box(fade, Rect2(Vector2.ZERO, strip.size))
		strip.draw_set_transform(Vector2(28.0, strip.size.y - 10.0), -PI / 2.0)
		strip.draw_string(CardOSArt.FONT, Vector2.ZERO, "CardOS", HORIZONTAL_ALIGNMENT_LEFT,
				-1, 26, CardOSArt.CREAM))
	columns.add_child(strip)
	_menu_items.name = "Items"
	_menu_items.add_theme_constant_override("separation", 2)
	columns.add_child(_menu_items)
	_menu.add_child(columns)

	for app: Button in _apps.get_children():
		if app.name == &"Bin":
			continue
		_add_menu_item(app.name, app.text.replace("\n", " "), _show_app.bind(app))
	var line := ColorRect.new()
	line.color = CardOSArt.BORDER
	line.custom_minimum_size.y = 2.0
	_menu_items.add_child(line)
	_add_menu_item("StandUp", "Stand up...", stand_up_requested.emit)

	_overlay.add_child(_menu)
	_menu.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_overlay.hide()
	_start.pressed.connect(_toggle_menu)


func _add_menu_item(id: String, text: String, chosen: Callable) -> void:
	var item := Button.new()
	item.name = id
	item.text = text
	item.icon = CardOSArt.icon(id)
	item.theme_type_variation = &"MenuItem"
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	item.pressed.connect(func() -> void:
		_close_menu()
		chosen.call())
	_menu_items.add_child(item)


func _toggle_menu() -> void:
	if _overlay.visible:
		_close_menu()
		_focus()
		return
	_menu.offset_left = 4.0
	_menu.offset_bottom = -_taskbar.size.y
	_menu.offset_top = _menu.offset_bottom
	_overlay.get_node("Catcher").offset_bottom = -_taskbar.size.y
	_overlay.show()
	(_menu_items.get_child(0) as Button).grab_focus()


func _close_menu() -> void:
	_overlay.hide()


func _show_funds() -> void:
	_funds.text = "Funds: " + wallet.text
	_refresh_account()


func _show_date() -> void:
	if game:
		var day := game.calendar.day
		var weekday := DeskCalendar.WEEKDAYS[(day - 1) % DeskCalendar.WEEKDAYS.size()]
		_date.text = "%s - Day %d" % [weekday.left(3).to_upper(), day]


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
	# On the corner of the envelope rather than of the wider icon.
	_messages_bubble.offset_left = -34.0
	_messages_bubble.offset_right = -34.0
	_mail_bubble = _add_bubble(_mail)
	var count: Label = _mail_bubble.get_node("Count")
	count.custom_minimum_size = Vector2(16, 16)
	count.add_theme_font_size_override("font_size", 12)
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


func _build_mart_choices() -> void:
	_mart_choices.name = "MartChoices"
	_mart_choices.alignment = BoxContainer.ALIGNMENT_CENTER
	_mart_choices.add_theme_constant_override("separation", 16)
	for choice in [["Buy", _show_store], ["Sell", _show_sales]]:
		var button := Button.new()
		button.name = choice[0]
		button.text = choice[0]
		button.theme_type_variation = &"AppButton"
		button.custom_minimum_size = Vector2(320, 160)
		button.pressed.connect(choice[1])
		_mart_choices.add_child(button)
	_mart_choices.hide()
	_body.add_child(_mart_choices)


## Built on first use, as the shelf whose wrappers it sells must be ready.
func _show_store() -> void:
	if not _store:
		_store = PackStore.new()
		_store.game = game
		_store.wallet = wallet
		_body.add_child(_store)
	_mart_choices.hide()
	_description.hide()
	_store.show()
	_store.show_series(_store.series)
	_heading.text = "Card - S - Mart - Buy"
	_footer.text = "[Esc] Back to Card - S - Mart"
	_focus()


func _show_sales() -> void:
	if not _sales:
		_sales = SalePanel.new()
		_sales.game = game
		_body.add_child(_sales)
	else:
		_sales.refresh()
	_mart_choices.hide()
	_description.hide()
	_sales.show()
	_heading.text = "Card - S - Mart - Sell"
	_footer.text = "[Esc] Back to Card - S - Mart"
	_focus()


func _show_market() -> void:
	if not _market:
		_market = MarketPanel.new()
		_market.game = game
		_market.chart_toggled.connect(func(open: bool) -> void:
			_footer.text = "[Esc] Close chart" if open else "[Esc] Back to Home")
		_body.add_child(_market)
	else:
		_market.close_chart()
		_market.refresh()
	_description.hide()
	_market.show()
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
	_set_bubble(_mail_bubble, game.rent.unread_count())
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
	_show_date()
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


## Closes the Start menu or steps back out of an app. Returns false if there is
## nowhere to go but out.
func go_back() -> bool:
	if _blocker.visible:
		return false
	if _overlay.visible:
		_close_menu()
		_focus()
		return true
	if not _app.visible:
		return false
	_step_back()
	return true


## Out of a price chart to the market, out of a sender's messages to the list of
## senders, out of Card - S - Mart's buying or selling to that choice, and
## otherwise home.
func _step_back() -> void:
	if _market and _market.visible and _market.close_chart():
		_focus()
		return
	if _sender.is_empty() and not (_store and _store.visible) \
			and not (_sales and _sales.visible):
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
	_close_menu()
	_app.hide()
	_home.show()
	_stand_up.text = "Stand up [Esc]"
	_focus()


func _show_app(app: Button) -> void:
	_current = app
	_sender = ""
	_heading.text = app.text.replace("\n", " ")
	# Escape goes back from here, rather than standing up.
	_stand_up.text = "Stand up"
	_description.text = DESCRIPTIONS[app.name]
	var research := app.name == &"Research" and game != null
	var bills := app.name == &"Bills"
	var messages := app.name == &"Messages"
	var mart := app.name == &"Mart" and game != null
	var trading := app.name == &"Market" and game != null
	var ordering := app.name == &"Orders" and game != null
	var emptying := app.name == &"Bin"
	_body.visible = not research
	_report.visible = research
	_body.get_node("Placeholder").visible = \
			not (bills or messages or research or mart or trading or ordering or emptying)
	_description.visible = not ordering
	_mart_choices.visible = mart
	if _sales:
		_sales.hide()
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
	if trading:
		_show_market()
	else:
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
	var full := get_viewport().get_visible_rect()
	_frame.size = full.size
	_frame.position = top_left.lerp(full.position, _progress)
	_frame.scale = (bottom_right - top_left).lerp(full.size, _progress) / full.size
	_frame.modulate.a = clampf(_progress * 3.0, 0.0, 1.0)
	_backdrop.modulate.a = _progress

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
	"Buy": "Browse products and inspect listings.",
	"Sell": "View owned cards and list items.",
	"Messages": "Read contacts and notifications.",
	"Research": "",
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
	_back.pressed.connect(_show_home)
	_stand_up.pressed.connect(stand_up_requested.emit)
	get_viewport().size_changed.connect(_layout)
	wallet.changed.connect(_show_funds)
	_show_funds()
	hide()


func _show_funds() -> void:
	_funds.text = "Funds: " + wallet.text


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
	_show_home()
	return true


func _grow(to: float, duration: float) -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "_progress", to, duration)
	return _tween


func _show_home() -> void:
	_app.hide()
	_home.show()
	_footer.text = "[Esc] Stand up"
	_focus()


func _show_app(app: Button) -> void:
	_current = app
	_heading.text = app.text
	_description.text = DESCRIPTIONS[app.name]
	var research := app.name == &"Research" and game != null
	_body.visible = not research
	_report.visible = research
	if research:
		_report_text.text = _market_report()
		_report.scroll_vertical = 0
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
		"Listed for sale: %d cards" % market.listings.size(),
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

	lines.append("\nLATEST SALES (stand-in prices)")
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

class_name PackStore
extends VBoxContainer
## Card - S - Mart's booster shop: one series at a time, in every wrapper. Orders
## are paid for at once and delivered overnight.

const FOV := 20.0
## Pictures are rendered at twice the size shown, to stay sharp when scaled up.
const PICTURE_SIZE := Vector2i(108, 192)

var game: GameState
var wallet: CashLabel
## The series on show.
var series := "A"

var _summary := Label.new()
var _feedback := Label.new()
var _series_buttons := HBoxContainer.new()
var _shelf := HBoxContainer.new()
## For each wrapper: its design, name, viewport, model and buy button.
var _products: Array[Dictionary] = []


func _ready() -> void:
	name = "PackStore"
	add_theme_constant_override("separation", 10)

	_series_buttons.name = "Series"
	_series_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	var group := ButtonGroup.new()
	for letter in CardUniverse.SERIES.split():
		var button := Button.new()
		button.name = letter
		button.text = letter
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = letter == series
		button.custom_minimum_size.x = 52.0
		button.pressed.connect(show_series.bind(letter))
		_series_buttons.add_child(button)
	add_child(_series_buttons)

	_summary.name = "Summary"
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_summary)

	_shelf.name = "Packs"
	_shelf.alignment = BoxContainer.ALIGNMENT_CENTER
	_shelf.add_theme_constant_override("separation", 12)
	for design: PackedScene in game.shelf.finishes:
		_add_product(design)
	add_child(_shelf)

	_feedback.name = "Feedback"
	_feedback.theme_type_variation = &"Notice"
	_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_feedback)


func show_series(of_series: String) -> void:
	series = of_series
	_feedback.text = ""
	for product in _products:
		(product.model as Node3D).set("series", series)
		(product.view as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	refresh()


func refresh() -> void:
	_summary.text = "Series %s    |    Delivery: next day" % series
	for product in _products:
		var type: PackRules.Type = product.type
		var left := PackRules.packs_left(game.universe, series, type)
		var cost := PackRules.price(series, type)
		var locked := PackRules.locked_reason(type, game.calendar.day)
		(product.stock as Label).text = "%d pack%s left" % [left, "" if left == 1 else "s"]
		var button: Button = product.button
		if not locked.is_empty():
			button.text = locked
		else:
			button.text = "Sold out" if left == 0 else "Buy  $%d" % cost
		button.disabled = not locked.is_empty() or left == 0 or wallet.cash < cost


func buy(design: PackedScene) -> void:
	var type := PackRules.type_of(design)
	var cost := PackRules.price(series, type)
	if not PackRules.locked_reason(type, game.calendar.day).is_empty() or wallet.cash < cost \
			or PackRules.packs_left(game.universe, series, type) == 0:
		return
	game.delivery.packs_on_order.append(game.order_pack(design, series))
	wallet.cash -= cost
	var waiting := game.delivery.packs_on_order.size()
	_feedback.text = "Ordered. %d pack%s arriving tomorrow." % [waiting, "" if waiting == 1 else "s"]
	refresh()


func _add_product(design: PackedScene) -> void:
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.size = PICTURE_SIZE * 2
	add_child(view)

	var environment := Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.7, 0.9)
	environment.ambient_light_energy = 0.55
	var world := WorldEnvironment.new()
	world.environment = environment
	view.add_child(world)
	for angle in [Vector2(-0.5, -0.6), Vector2(0.2, 0.9)]:
		var light := DirectionalLight3D.new()
		light.rotation = Vector3(angle.x, angle.y, 0.0)
		light.light_energy = 0.7
		view.add_child(light)

	var model: Node3D = design.instantiate()
	model.set("series", series)
	view.add_child(model)
	var camera := Camera3D.new()
	camera.fov = FOV
	camera.position.z = model.get("pack_height") * 1.03 / 2.0 / tan(deg_to_rad(FOV / 2.0))
	view.add_child(camera)

	var finish: String = model.get("finish_name")
	var column := VBoxContainer.new()
	column.name = finish
	column.custom_minimum_size.x = 156.0
	column.add_theme_constant_override("separation", 4)
	var picture := TextureRect.new()
	picture.texture = view.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = PICTURE_SIZE
	column.add_child(picture)
	var title := Label.new()
	title.text = finish
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var stock := Label.new()
	stock.theme_type_variation = &"Muted"
	stock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(stock)
	var button := Button.new()
	button.name = "Buy"
	button.pressed.connect(buy.bind(design))
	column.add_child(button)
	_shelf.add_child(column)
	_products.append({view = view, model = model, button = button, stock = stock,
			type = PackRules.type_of(design)})

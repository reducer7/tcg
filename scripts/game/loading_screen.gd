class_name LoadingScreen
extends CanvasLayer
## Covers the way into the game: loads the scene in the background, changes to
## it and fades away.

## Long enough to be seen, rather than flashing past.
const MIN_TIME := 1.5
const FADE_TIME := 0.4
const THEME := preload("res://scenes/holo_desktop_theme.tres")
const CARD_SHADER := preload("res://shaders/card.gdshader")
const FLOAT_SHADER := preload("res://shaders/float_text.gdshader")
const CARD_SIZE := Vector2(140, 210)

var _path := ""
var _time := 0.0
var _changing := false
var _root := ColorRect.new()
var _card := ShaderMaterial.new()
var _bar := ProgressBar.new()


static func start(tree: SceneTree, path: String) -> void:
	var screen := LoadingScreen.new()
	screen._path = path
	tree.root.add_child(screen)


func _ready() -> void:
	name = "LoadingScreen"
	layer = 100
	_build()
	ResourceLoader.load_threaded_request(_path)


# Nothing reaches the menu beneath while it is on its way out.
func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time += delta
	# The card shows its back, turning gently.
	_card.set_shader_parameter("yaw", PI + sin(_time * 2.0) * 0.5)
	_card.set_shader_parameter("pitch", sin(_time * 1.3) * 0.08)
	if _changing:
		return
	var progress := []
	var status := ResourceLoader.load_threaded_get_status(_path, progress)
	var loaded: float = progress[0] if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS else 1.0
	_bar.value = move_toward(_bar.value, minf(loaded, _time / MIN_TIME), delta * 2.0)
	if status != ResourceLoader.THREAD_LOAD_IN_PROGRESS and _bar.value >= 1.0:
		_enter()


func _enter() -> void:
	_changing = true
	var tree := get_tree()
	tree.change_scene_to_packed(ResourceLoader.load_threaded_get(_path))
	await tree.scene_changed
	set_process_input(false)
	# Give the room a couple of frames to draw before showing it.
	await tree.process_frame
	await tree.process_frame
	var tween := create_tween()
	tween.tween_property(_root, "modulate:a", 0.0, FADE_TIME)
	tween.tween_callback(queue_free)


func _build() -> void:
	_root.color = Color(0.035, 0.016, 0.055)
	_root.theme = THEME
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 28)
	_root.add_child(column)

	var title := Label.new()
	title.text = "Holo Dread"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.961, 0.902, 0.827))
	title.add_theme_font_size_override("font_size", 72)
	var foil := ShaderMaterial.new()
	foil.shader = FLOAT_SHADER
	foil.set_shader_parameter("yaw_amount", 0.04)
	foil.set_shader_parameter("pitch_amount", 0.08)
	foil.set_shader_parameter("bob", 1.0)
	title.material = foil
	title.resized.connect(func() -> void: foil.set_shader_parameter("center", title.size / 2.0))
	column.add_child(title)

	# The shader draws past the card, for its glow.
	var holder := Control.new()
	holder.custom_minimum_size = CARD_SIZE * 1.25
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(holder)
	var card := ColorRect.new()
	card.size = CARD_SIZE * 1.6
	card.position = (holder.custom_minimum_size - card.size) / 2.0
	_card.shader = CARD_SHADER
	var back := CardData.new()
	back.art = CardFace.TEMPLATE
	back.apply(_card)
	_card.set_shader_parameter("yaw", PI)
	card.material = _card
	holder.add_child(card)

	var caption := Label.new()
	caption.text = "Loading…"
	caption.theme_type_variation = &"Muted"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(caption)

	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(360, 10)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var track := StyleBoxFlat.new()
	track.bg_color = Color("251529")
	track.border_color = Color("72506e")
	track.set_border_width_all(1)
	track.set_corner_radius_all(5)
	_bar.add_theme_stylebox_override("background", track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("d99a45")
	fill.set_corner_radius_all(5)
	_bar.add_theme_stylebox_override("fill", fill)
	column.add_child(_bar)

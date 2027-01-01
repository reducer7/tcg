class_name CardViewer
extends CanvasLayer
## Presents a card: it spins out of its sleeve, then floats and tilts towards
## the mouse. Click it to flip it, or anywhere else to put it away. A found card
## is instead kept or dropped, with buttons.

signal close_requested
signal chosen(keep: bool)
## One of the buttons given to offer_actions() was pressed.
signal action_chosen(action: StringName)

const OPEN_TIME := 0.8
const CLOSE_TIME := 0.35
const FLIP_TIME := 0.45
## Card height as a fraction of the screen's.
const HEIGHT := 0.8
const TILT := Vector2(0.32, 0.24)

var flipped := false
## Any click asks to move on, instead of flipping the card.
var click_advances := false
## How far the card turns on the way out.
var _turns := TAU
## 0 is in the sleeve, 1 is fully presented.
var _progress := 0.0
var _flip := 0.0
var _tilt := Vector2.ZERO
var _from := Rect2()
var _time := 0.0
var _closing := false
var _tween: Tween
var _flip_tween: Tween
var _buttons: HBoxContainer
var _actions := HBoxContainer.new()
var _choosing := false

@onready var _root: Control = $Root
@onready var _dim: Control = $Root/Dim
@onready var _rays: Control = $Root/Rays
@onready var _motes: CPUParticles2D = $Root/Motes
@onready var _card: ColorRect = $Root/Card
@onready var _burst: CPUParticles2D = $Root/Burst
@onready var _labels: Control = $Root/Labels
@onready var _finish: Label = $Root/Labels/Finish
@onready var _hint: Label = $Root/Labels/Hint
@onready var _default_hint := _hint.text
@onready var _material: ShaderMaterial = _card.material


func _ready() -> void:
	_root.gui_input.connect(_on_gui_input)
	_build_buttons()
	hide()
	set_process(false)


## from is where the card is on screen before it is taken out. A turn of PI
## brings out a card which was face down.
func open(card: CardData, from: Rect2, title := "", hint := "", turns := TAU) -> void:
	card.apply(_material)
	_present(CardStyle.of(card.finish), from, title if title else card.get_label(), hint)
	_turns = turns
	_layout()


func _present(style: Dictionary, from: Rect2, title: String, hint: String) -> void:
	_material.set_shader_parameter("flash", 0.0)
	_dress(style)
	_finish.text = title
	_hint.text = hint if hint else _default_hint
	_choosing = false
	_buttons.hide()
	offer_actions({})
	_from = from
	_turns = TAU
	_closing = false
	flipped = false
	_flip = 0.0
	_tilt = Vector2.ZERO
	_time = 0.0
	_progress = 0.0
	if _flip_tween:
		_flip_tween.kill()
	_layout()
	show()
	set_process(true)
	_motes.restart()
	_tween = _replace(_tween)
	_tween.tween_property(self, "_progress", 1.0, OPEN_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_reveal)


## After opening, asks whether to keep or drop what is shown, named by noun. Only
## the buttons and keys end this, so a stray click cannot choose for the player.
func offer_choice(noun: String) -> void:
	_choosing = true
	_buttons.show()
	_hint.text = "Click the %s to flip it    |    [E] add to collection    |    [Esc] drop" % noun


## Shows a button under the card for each action, given as name to label.
func offer_actions(actions: Dictionary) -> void:
	for child in _actions.get_children():
		_actions.remove_child(child)
		child.queue_free()
	for action: StringName in actions:
		var button := Button.new()
		button.name = action
		button.text = actions[action]
		button.custom_minimum_size = Vector2(220.0, 0.0)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(func() -> void:
			if is_open():
				action_chosen.emit(action))
		_actions.add_child(button)


## Sends the card back where it came from, or to another place on screen. The
## returned tween finishes once it has gone.
func close(to := Rect2()) -> Tween:
	if to.has_area():
		_from = to
	_closing = true
	flipped = false
	_burst.emitting = false
	if _flip_tween:
		_flip_tween.kill()
	_tween = _replace(_tween)
	_tween.tween_property(self, "_progress", 0.0, CLOSE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.parallel().tween_property(self, "_flip", 0.0, CLOSE_TIME)
	_tween.tween_callback(func() -> void:
		hide()
		set_process(false))
	return _tween


## Out of its sleeve, or on the way out.
func is_open() -> bool:
	return visible and not _closing


func is_presented() -> bool:
	return is_open() and is_equal_approx(_progress, 1.0)


## Where the card sits once presented.
func get_card_rect() -> Rect2:
	var view := _root.size
	var size := Vector2(view.y * HEIGHT * 2.0 / 3.0, view.y * HEIGHT)
	return Rect2((view - size) / 2.0 - Vector2(0.0, view.y * 0.02), size)


func flip() -> void:
	flipped = not flipped
	_flip_tween = _replace(_flip_tween)
	_flip_tween.tween_property(self, "_flip", PI if flipped else 0.0, FLIP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _dress(style: Dictionary) -> void:
	_material.set_shader_parameter("halo_a", style.halo_a)
	_material.set_shader_parameter("halo_b", style.halo_b)
	var rays: ShaderMaterial = _rays.material
	rays.set_shader_parameter("inner", style.halo_b)
	rays.set_shader_parameter("outer", style.halo_a)
	_scatter(_burst, style, style.burst, style.burst_size, style.fall)
	_scatter(_motes, style, style.motes, style.mote_size, style.mote_fall)
	_burst.lifetime = style.lifetime
	_burst.initial_velocity_min = 60.0 * style.speed
	_burst.initial_velocity_max = 340.0 * style.speed


func _scatter(particles: CPUParticles2D, style: Dictionary, shape: CardStyle.Shape, size: Vector2, fall: float) -> void:
	particles.texture = CardStyle.texture(shape)
	particles.scale_amount_min = size.x / CardStyle.SIZE
	particles.scale_amount_max = size.y / CardStyle.SIZE
	particles.gravity = Vector2(0.0, fall)
	# Motes drift the way they fall.
	if not particles.one_shot:
		particles.direction = Vector2(0.0, signf(fall))
	var turned := 0.0 if style.upright else 180.0
	particles.angle_min = -turned
	particles.angle_max = turned
	particles.angular_velocity_min = -style.spin
	particles.angular_velocity_max = style.spin
	# Each piece takes one of the colours, with no blends between them.
	var colors: Array = style.colors
	var palette := Gradient.new()
	palette.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	palette.offsets = PackedFloat32Array(range(colors.size()).map(func(i: int) -> float: return float(i) / colors.size()))
	palette.colors = PackedColorArray(colors)
	particles.color_initial_ramp = palette


func _replace(tween: Tween) -> Tween:
	if tween:
		tween.kill()
	return create_tween()


func _reveal() -> void:
	_burst.restart()
	var flash := create_tween()
	flash.tween_method(func(value: float) -> void: _material.set_shader_parameter("flash", value), 0.4, 0.0, 0.45)


func _on_gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if not is_presented():
		return
	if click_advances:
		close_requested.emit()
	elif get_card_rect().has_point(event.position):
		flip()
	elif not _choosing:
		close_requested.emit()


func _build_buttons() -> void:
	_buttons = HBoxContainer.new()
	_buttons.name = "Buttons"
	_actions.name = "Actions"
	for row: HBoxContainer in [_buttons, _actions]:
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 24)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_labels.add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		row.offset_top = -74.0
		row.offset_bottom = -38.0
	for choice in [["Drop", false], ["Add to Collection", true]]:
		var button := Button.new()
		button.name = "Keep" if choice[1] else "Drop"
		button.text = choice[0]
		button.custom_minimum_size = Vector2(220.0, 0.0)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(func() -> void:
			if is_open():
				chosen.emit(choice[1]))
		_buttons.add_child(button)


func _process(delta: float) -> void:
	_time += delta
	var rect := get_card_rect()
	var offset := (_root.get_local_mouse_position() - rect.get_center()) / (rect.size.y * 0.75)
	var target := offset.clamp(-Vector2.ONE, Vector2.ONE) * TILT
	# A lazy sway keeps the foil alive while the mouse is still.
	target += Vector2(sin(_time * 0.9), cos(_time * 0.7)) * 0.05
	_tilt = _tilt.lerp(target, 1.0 - exp(-8.0 * delta))
	CardData.lure(_material, _root.get_local_mouse_position(), rect, delta)
	_layout()


func _layout() -> void:
	var rect := get_card_rect()
	var bob := Vector2(0.0, sin(_time * 1.6) * 5.0) * _progress
	var center := _from.get_center().lerp(rect.get_center(), _progress) + bob
	# It turns on the way out; it slides straight back.
	var spin := 0.0 if _closing else (1.0 - _progress) * _turns
	_card.size = rect.size * 1.6
	_card.position = center - _card.size / 2.0
	_card.pivot_offset = _card.size / 2.0
	_card.scale = Vector2.ONE * lerpf(_from.size.y / rect.size.y, 1.0, _progress)
	_material.set_shader_parameter("glow", _progress)
	_material.set_shader_parameter("yaw", spin + _flip + _tilt.x * _progress)
	_material.set_shader_parameter("pitch", -_tilt.y * _progress)
	_dim.modulate.a = _progress
	_labels.modulate.a = clampf(_progress * 3.0 - 2.0, 0.0, 1.0)
	_rays.size = Vector2.ONE * _root.size.y * 1.7
	_rays.position = rect.get_center() - _rays.size / 2.0
	_rays.modulate.a = _progress * _progress
	_motes.position = rect.get_center()
	_motes.modulate.a = _progress
	_burst.position = rect.get_center()

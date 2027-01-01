class_name CashLabel
extends Label
## The player's money, in whole dollars. Change `cash` to spend or earn.

signal changed

const GAIN_COLOR := Color("d99a45")
const LOSS_COLOR := Color("d9505f")
const FLOAT_TIME := 2.6
const FLOAT_STAGGER := 0.6
const FLOAT_RISE := 34.0

@export var cash := 37:
	set(value):
		cash = value
		text = "$%d" % cash
		changed.emit()

var _changes: Array[int] = []


func _ready() -> void:
	cash = cash


## Holds on to a gain or loss until it can be pointed out.
func note_change(amount: int) -> void:
	if amount != 0:
		_changes.append(amount)


## Floats each noted change up to the funds, one under another.
func show_changes() -> void:
	for i in _changes.size():
		_float_change(_changes[i], i)
	_changes.clear()


func _float_change(amount: int, place: int) -> void:
	var label := Label.new()
	label.text = "%s$%d" % ["+" if amount > 0 else "-", absi(amount)]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = size
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.modulate.a = 0.0
	label.add_theme_color_override("font_color", GAIN_COLOR if amount > 0 else LOSS_COLOR)
	label.add_theme_color_override("font_shadow_color", get_theme_color("font_shadow_color"))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.add_theme_font_size_override("font_size", get_theme_font_size("font_size"))
	add_child(label)

	var end := size.y + place * FLOAT_RISE
	label.position.y = end + FLOAT_RISE
	var delay := place * FLOAT_STAGGER
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", end, FLOAT_TIME) \
			.set_delay(delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 1.0, FLOAT_TIME * 0.15).set_delay(delay)
	tween.tween_property(label, "modulate:a", 0.0, FLOAT_TIME * 0.3) \
			.set_delay(delay + FLOAT_TIME * 0.7)
	tween.chain().tween_callback(label.queue_free)

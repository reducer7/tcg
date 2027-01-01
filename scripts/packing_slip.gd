class_name PackingSlip
extends DotMatrixSheet
## Card - S - Mart's dot-matrix sales slip, laid out as in PACKING_SLIPS.md. The
## words are in a proportional font, and the logo is set on a grid of characters.

const HEIGHT := 620.0
## What cannot be read is a faint scramble.
const FADED := Color(0.145, 0.082, 0.161, 0.32)
const MOJIBAKE := "ÃÂÅÆÇÐØÞßæðøþ¤¥§©®±µ¶¿×÷†‡•…‰€™¬"
const LOGO := [
	" _____           _     _____     _____         _   ",
	"|     |___ ___ _| |___|   __|___|     |___ ___| |_ ",
	"|   --| .'|  _| . |___|__   |___| | | | .'|  _|  _|",
	"|_____|__,|_| |___|   |_____|   |_|_|_|__,|_| |_|  ",
]
## The weight of one booster pack, in gystirs.
const PACK_WEIGHT := 2.1
const NAME_LENGTH := 21

var _slip := {}
var _random := RandomNumberGenerator.new()


func _init() -> void:
	super(HEIGHT)


func _ready() -> void:
	super()
	var hint := Label.new()
	hint.text = "[E] continue"
	hint.theme_type_variation = &"Muted"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE, PRESET_MODE_MINSIZE)
	add_child(hint)
	hide()


## slip holds the day of the order and a [series, type, price] line for each pack.
func present(slip: Dictionary) -> void:
	_slip = slip
	_reprint()
	show()


func _draw_print() -> void:
	# The same slip always scrambles the same way.
	_random.seed = hash(_slip)
	var font := get_theme_default_font()
	var cell := font.get_char_size("_".unicode_at(0), FONT_SIZE).x
	var logo_left := (WIDTH - cell * LOGO[0].length()) / 2.0
	for row in LOGO.size():
		for column in LOGO[row].length():
			var character: String = LOGO[row][column]
			var width := font.get_char_size(character.unicode_at(0), FONT_SIZE).x
			_text(character, logo_left + column * cell + (cell - width) / 2.0, 36.0 + row * 18.0)

	_field("From", ["Card-S-Mart", "3600 Oxley Street", "Lower Genesee"], LEFT, 112.0, 142.0)
	_field("Ship To", ["", "240/54 N Lake Ave.", "Lower Genesee"], LEFT, 112.0, 224.0)
	_unreadable(112.0 + 14.0, 224.0, 16)
	_field("Order ID", [""], 530.0, 660.0, 142.0)
	_unreadable(674.0, 142.0, 12)
	_field("Order Date", ["Day %d" % _slip.day], 530.0, 660.0, 182.0)
	_field("Shipped Via", ["Croftvale Couriers"], 530.0, 660.0, 224.0)
	_field("Tracking No.", [""], 530.0, 660.0, 244.0)
	_unreadable(674.0, 244.0, 18)

	var y := 320.0
	_text("ITEM", LEFT, y)
	_text("QTY", 300.0, y)
	_text("WEIGHT (Gy)", 420.0, y)
	_right("PRICE", 720.0, y)
	_right("TOTAL", RIGHT, y)
	_rule(y + 18.0, [260.0])

	var counts := {}
	for line: Array in _slip.lines:
		counts[line] = counts.get(line, 0) + 1
	var total := 0
	y += 40.0
	for line: Array in counts:
		var item := "Series %s %s Booster Pack" % [line[0], PackRules.NAMES[line[1]]]
		var quantity: int = counts[line]
		_text(item.left(NAME_LENGTH) + "..", LEFT, y)
		_text(str(quantity), 310.0, y)
		_text("%.1f" % (PACK_WEIGHT * quantity), 420.0, y)
		_right("$%d.00" % line[2], 720.0, y)
		_right("$%d.00" % (line[2] * quantity), RIGHT, y)
		total += line[2] * quantity
		y += 22.0

	y = 490.0
	for sum: Array in [["Sub total:", total], ["Tribute:", 0], ["Total:", total]]:
		_text(sum[0], 680.0, y)
		_right("$%d.00" % sum[1], RIGHT, y)
		y += 22.0
	_text("*Weight is in imperial gystirs on standard meridian measures.", LEFT, 570.0)
	_text("THANK-YOU!", LEFT, 598.0)


## A label, then a bar beside each line of what it names.
func _field(label: String, lines: Array, x: float, bar: float, y: float) -> void:
	_text(label, x, y)
	for i in lines.size():
		_text("|", bar, y + i * 20.0)
		_text(lines[i], bar + 14.0, y + i * 20.0)


func _unreadable(x: float, y: float, length: int) -> void:
	var scramble := ""
	for i in length:
		scramble += MOJIBAKE[_random.randi() % MOJIBAKE.length()]
	_text(scramble, x, y, FADED)

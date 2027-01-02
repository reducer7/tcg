class_name CardOSLogo
extends Control
## The CardOS logo: a trading card with a script S, drawn to fit its size.

const SCRIPT_FONT := preload("res://assets/fonts/GreatVibes-Regular.ttf")
## The card is drawn on a 100 x 140 grid.
const GRID := Vector2(100, 140)
const BURST: Array[Vector2] = [
	Vector2(50, 14), Vector2(61, 52), Vector2(89, 38), Vector2(69, 68), Vector2(91, 90),
	Vector2(61, 86), Vector2(52, 126), Vector2(42, 87), Vector2(11, 98), Vector2(32, 70),
	Vector2(12, 44), Vector2(40, 54),
]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var unit := minf(size.x / GRID.x, size.y / GRID.y)
	var origin := (size - GRID * unit) / 2.0
	_card(Rect2(origin, GRID * unit), 9 * unit, CardOSArt.CREAM, CardOSArt.NIGHT, 4 * unit)
	_card(Rect2(origin + Vector2(9, 9) * unit, Vector2(82, 122) * unit), 4 * unit,
			CardOSArt.ROYAL, CardOSArt.CYAN, 3 * unit)
	var points := PackedVector2Array()
	for point in BURST:
		points.append(origin + point * unit)
	draw_colored_polygon(points, CardOSArt.VIOLET)
	var font_size := roundi(84 * unit)
	var width := SCRIPT_FONT.get_string_size("S", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := origin + Vector2(47 * unit - width / 2.0, 96 * unit)
	draw_string_outline(SCRIPT_FONT, baseline, "S", HORIZONTAL_ALIGNMENT_LEFT, -1,
			font_size, roundi(6 * unit), CardOSArt.DEEP)
	draw_string(SCRIPT_FONT, baseline, "S", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, CardOSArt.CREAM)


func _card(rect: Rect2, radius: float, fill: Color, edge: Color, width: float) -> void:
	var style := CardOSArt.flat(fill, Vector2.ZERO, edge, maxi(1, roundi(width)))
	style.set_corner_radius_all(roundi(radius))
	draw_style_box(style, rect)

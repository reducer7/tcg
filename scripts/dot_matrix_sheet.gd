class_name DotMatrixSheet
extends Control
## A dot-matrix printout on tractor feed paper. Each kind of printout says what is
## on it by overriding _draw_print().

const WIDTH := 900.0
const MARGIN := 36.0
const LEFT := MARGIN + 10.0
const RIGHT := WIDTH - MARGIN - 10.0
const FONT_SIZE := 16
const PAPER := Color("f5e6d3")
const INK := Color("251529")
## Breaks the ink into the dots of the print head.
const DOTS := """shader_type canvas_item;
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	COLOR.a *= 1.0 - 0.8 * smoothstep(0.38, 0.62, length(fract(at / 2.4) - 0.5));
}
"""

var _size: Vector2
var _paper := Control.new()
var _print := Control.new()


func _init(height: float) -> void:
	_size = Vector2(WIDTH, height)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_paper.custom_minimum_size = _size
	_paper.mouse_filter = MOUSE_FILTER_IGNORE
	_paper.set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_MINSIZE)
	_paper.draw.connect(_draw_paper)
	add_child(_paper)

	var shader := Shader.new()
	shader.code = DOTS
	var material_dots := ShaderMaterial.new()
	material_dots.shader = shader
	_print.material = material_dots
	_print.mouse_filter = MOUSE_FILTER_IGNORE
	_print.draw.connect(_draw_print)
	_paper.add_child(_print)


## Draws the words with _text() and _right().
func _draw_print() -> void:
	pass


func _reprint() -> void:
	_print.queue_redraw()


func _draw_paper() -> void:
	_paper.draw_rect(Rect2(Vector2(6, 8), _size), Color(0, 0, 0, 0.35))
	_paper.draw_rect(Rect2(Vector2.ZERO, _size), PAPER)
	# The tractor feed strips down each side.
	for x in [13.0, _size.x - 13.0]:
		for y in range(16, int(_size.y), 28):
			_paper.draw_circle(Vector2(x, y), 5.0, Color(0.09, 0.055, 0.11, 0.8))
	for x in [27.0, _size.x - 27.0]:
		_paper.draw_dashed_line(Vector2(x, 0), Vector2(x, _size.y), Color(INK, 0.25), 1.0, 4.0)


func _text(text: String, x: float, y: float, colour := INK) -> void:
	# Struck twice, just out of line, so that thin strokes survive the dots.
	for offset in [Vector2.ZERO, Vector2(0.5, 0.9)]:
		_print.draw_string(get_theme_default_font(), Vector2(x, y) + offset, text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, colour)


func _right(text: String, x: float, y: float) -> void:
	var width := get_theme_default_font().get_string_size(
			text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	_text(text, x - width, y)


## A ruled line of dashes, with a bar at each column break.
func _rule(y: float, bars: Array) -> void:
	var dash := get_theme_default_font().get_char_size("-".unicode_at(0), FONT_SIZE).x
	for i in int((RIGHT - LEFT) / dash):
		_text("-", LEFT + i * dash, y)
	for x: float in bars:
		_text("|", x, y)

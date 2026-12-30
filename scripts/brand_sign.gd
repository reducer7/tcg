@tool
extends Node3D
## The "Card - S - Mart" wordmark, centred on this node with its baseline at y = 0.

const SCRIPT_FONT := preload("res://assets/fonts/GreatVibes-Regular.ttf")
const GAP_PIXELS := 27.0

@export var pixel_size := 0.01667
@export var colour := Color(1.0, 0.9, 0.68)
## Lit by the room, where the default glows like a sign.
@export var shaded := false


func _ready() -> void:
	# [text, font, font size]
	var parts := [
		["Card -", ThemeDB.fallback_font, 100],
		["S", SCRIPT_FONT, 145],
		["- Mart", ThemeDB.fallback_font, 100],
	]
	var widths: Array[float] = []
	var total := GAP_PIXELS * pixel_size * (parts.size() - 1)
	for part in parts:
		var font: Font = part[1]
		widths.append(font.get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, part[2]).x * pixel_size)
		total += widths[-1]
	var x := -total / 2.0
	for i in parts.size():
		var font: Font = parts[i][1]
		var size: int = parts[i][2]
		var label := Label3D.new()
		label.text = parts[i][0]
		label.font = font
		label.font_size = size
		label.pixel_size = pixel_size
		label.modulate = colour
		label.outline_size = 0
		label.shaded = shaded
		if font == SCRIPT_FONT:
			# Thicken the fine script strokes so they read at a distance.
			label.outline_size = 5
			label.outline_modulate = colour
		# Labels are centred on their line box, so offset each to share one baseline.
		var rise := (font.get_ascent(size) - font.get_descent(size)) / 2.0 * pixel_size
		label.position = Vector3(x + widths[i] / 2.0, rise, 0)
		add_child(label)
		x += widths[i] + GAP_PIXELS * pixel_size

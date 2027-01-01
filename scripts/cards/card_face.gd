class_name CardFace
## Prints a card's face: the frame of the template card, its insides blanked,
## with the series letter and type number across the middle.

const TEMPLATE := preload("res://assets/cards/void_packs/sample_1.png")
const SIZE := Vector2i(512, 768)
const INK := Color(0.961, 0.902, 0.827)
const PANEL := Color(0.12, 0.11, 0.17)
const CYAN := Color(0.3, 0.86, 0.9)
## In template pixels: everything inside the border, going around the emblem.
const INSIDE: PackedVector2Array = [
	Vector2(226, 58), Vector2(974, 58), Vector2(974, 1474), Vector2(50, 1474),
	Vector2(50, 222), Vector2(118, 256), Vector2(222, 196)]


## A viewport which draws the face once, after it has entered the tree.
static func make(text: String) -> SubViewport:
	var view := SubViewport.new()
	view.disable_3d = true
	view.size = SIZE
	view.size_2d_override = Vector2i(TEMPLATE.get_size())
	view.size_2d_override_stretch = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE

	var frame := TextureRect.new()
	frame.texture = TEMPLATE
	view.add_child(frame)
	var inside := Polygon2D.new()
	inside.polygon = INSIDE
	inside.color = PANEL
	view.add_child(inside)

	var window := Panel.new()
	window.position = Vector2(84, 270)
	window.size = Vector2(856, 1150)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.34, 0.13, 0.47)
	style.border_color = CYAN
	style.set_border_width_all(10)
	style.set_corner_radius_all(48)
	window.add_theme_stylebox_override("panel", style)
	view.add_child(window)

	var label := Label.new()
	label.text = text
	label.size = window.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", INK)
	label.add_theme_font_size_override("font_size", 330)
	window.add_child(label)
	return view

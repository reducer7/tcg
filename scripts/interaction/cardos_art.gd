class_name CardOSArt
extends RefCounted
## CardOS's pixel icons and 1990s bevelled theme, drawn in colours from
## docs/colour_swatches.svg.

const FONT := preload("res://assets/fonts/DotGothic16-Regular.ttf")

const NIGHT := Color("09040e")
const PANEL := Color("160e1c")
const BUTTON := Color("251529")
const HOVER := Color("493052")
const BORDER := Color("72506e")
const MAUVE := Color("baa3b8")
const CREAM := Color("f5e6d3")
const AMBER := Color("d99a45")
const PLUM := Color("2b0f3d")
const DEEP := Color("14002a")
const ROYAL := Color("572178")
const VIOLET := Color("9e38d9")
const CYAN := Color("4cdbe6")

## Rectangles on a 32 x 32 grid: x, y, width, height, fill and, if it is boxed,
## the colour of its one pixel edge.
const ICONS := {
	"Mart": [
		[4, 12, 24, 18, "3d1f4c", "baa3b8"], [2, 3, 28, 10, "f5e6d3", "09040e"],
		[3, 4, 4, 8, "d99a45"], [11, 4, 4, 8, "d99a45"], [19, 4, 4, 8, "d99a45"], [27, 4, 2, 8, "d99a45"],
		[7, 15, 9, 12, "572178", "f5e6d3"], [10, 19, 3, 4, "9e38d9"],
		[19, 17, 7, 13, "85542e", "09040e"], [20, 23, 1, 2, "f5e6d3"],
	],
	"Market": [
		[2, 3, 14, 19, "572178", "f5e6d3"], [16, 10, 14, 19, "1f1c2b", "4cdbe6"],
		[5, 7, 8, 8, "9e38d9"], [19, 14, 8, 8, "d99a45"],
		[18, 4, 7, 2, "d99a45"], [23, 2, 2, 6, "d99a45"], [25, 3, 2, 4, "d99a45"],
		[7, 26, 7, 2, "4cdbe6"], [7, 24, 2, 6, "4cdbe6"], [5, 25, 2, 4, "4cdbe6"],
	],
	"Messages": [
		[2, 7, 28, 19, "f5e6d3", "09040e"],
		[3, 8, 2, 1, "72506e"], [4, 9, 2, 1, "72506e"], [5, 10, 2, 1, "72506e"], [7, 11, 2, 1, "72506e"],
		[8, 12, 2, 1, "72506e"], [10, 13, 2, 1, "72506e"], [11, 14, 2, 1, "72506e"], [12, 15, 2, 1, "72506e"],
		[27, 8, 2, 1, "72506e"], [26, 9, 2, 1, "72506e"], [25, 10, 2, 1, "72506e"], [23, 11, 2, 1, "72506e"],
		[22, 12, 2, 1, "72506e"], [20, 13, 2, 1, "72506e"], [19, 14, 2, 1, "72506e"], [18, 15, 2, 1, "72506e"],
		[13, 16, 6, 5, "d99a45", "09040e"],
	],
	"Bills": [
		[6, 2, 20, 28, "e6e0c8", "09040e"],
		[9, 7, 10, 1, "505070"], [21, 7, 2, 1, "505070"], [9, 11, 10, 1, "505070"], [21, 11, 2, 1, "505070"],
		[9, 15, 10, 1, "505070"], [21, 15, 2, 1, "505070"], [9, 20, 14, 1, "505070"],
		[15, 22, 9, 6, "c74557", "09040e"],
	],
	"Research": [
		[2, 3, 28, 23, "160e1c", "f5e6d3"],
		[6, 17, 4, 7, "9e38d9"], [12, 14, 4, 10, "572178"], [18, 16, 4, 8, "9e38d9"], [24, 9, 4, 15, "d99a45"],
		[6, 12, 5, 2, "4cdbe6"], [11, 9, 5, 2, "4cdbe6"], [16, 11, 5, 2, "4cdbe6"], [21, 5, 6, 2, "4cdbe6"],
		[12, 26, 8, 3, "72506e"], [8, 29, 16, 2, "baa3b8"],
	],
	"Orders": [
		[3, 10, 26, 20, "85542e", "09040e"], [1, 6, 30, 7, "cc9673", "09040e"],
		[13, 7, 6, 22, "4c2b17"], [21, 20, 6, 6, "f5e6d3", "09040e"],
	],
	"Bin": [
		[12, 2, 8, 4, "baa3b8", "09040e"], [5, 5, 22, 5, "baa3b8", "09040e"],
		[7, 10, 18, 21, "72506e", "09040e"],
		[11, 13, 2, 15, "251529"], [15, 13, 2, 15, "251529"], [19, 13, 2, 15, "251529"],
	],
	"StandUp": [
		[12, 2, 18, 28, "3d1f4c", "baa3b8"], [15, 16, 2, 3, "d99a45"],
		[2, 15, 12, 3, "d99a45"], [5, 12, 3, 9, "d99a45"], [3, 14, 2, 5, "d99a45"],
	],
}


## An icon at a whole multiple of its 32 pixels, so that they stay square.
static func icon(id: String, times := 1) -> ImageTexture:
	var image := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for part: Array in ICONS[id]:
		var rect := Rect2i(part[0], part[1], part[2], part[3])
		if part.size() > 5:
			image.fill_rect(rect, Color(part[5]))
			rect = rect.grow(-1)
		image.fill_rect(rect, Color(part[4]))
	image.resize(32 * times, 32 * times, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(image)


## The dithered wallpaper, to be tiled.
static func wallpaper() -> ImageTexture:
	var image := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(BUTTON)
	image.fill_rect(Rect2i(2, 0, 2, 2), PLUM)
	image.fill_rect(Rect2i(0, 2, 2, 2), PLUM)
	return ImageTexture.create_from_image(image)


## A panel with a lit top left and shadowed bottom right, or the reverse if sunken.
static func bevel(fill: Color, sunken := false, margin := Vector2(18, 8)) -> StyleBoxTexture:
	var image := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	image.fill(NIGHT if sunken else BORDER)
	image.fill_rect(Rect2i(2, 2, 6, 6), MAUVE if sunken else NIGHT)
	image.fill_rect(Rect2i(2, 2, 4, 4), NIGHT if sunken else BORDER)
	image.fill_rect(Rect2i(0, 0, 6, 2), NIGHT if sunken else MAUVE)
	image.fill_rect(Rect2i(0, 0, 2, 6), NIGHT if sunken else MAUVE)
	image.fill_rect(Rect2i(3, 3, 3, 3), fill)
	var style := StyleBoxTexture.new()
	style.texture = ImageTexture.create_from_image(image)
	style.set_texture_margin_all(3)
	# Tiled rather than stretched, which would smear the edges into the middle.
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	_pad(style, margin)
	return style


## A title bar's fade from royal purple into the night.
static func gradient(vertical := false) -> StyleBoxTexture:
	var fade := Gradient.new()
	fade.set_color(0, ROYAL)
	fade.set_color(1, DEEP)
	var texture := GradientTexture2D.new()
	texture.gradient = fade
	if vertical:
		texture.fill_to = Vector2(0, 1)
	var style := StyleBoxTexture.new()
	style.texture = texture
	_pad(style, Vector2(10, 4))
	return style


static func flat(fill: Color, margin := Vector2(18, 8), edge := Color.TRANSPARENT, width := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	_pad(style, margin)
	return style


## The terminal's theme over the shared one, which keeps its card and tab styles.
static func theme(base: Theme) -> Theme:
	var skin: Theme = base.duplicate()
	skin.default_font = FONT

	var raised := bevel(BUTTON)
	var pressed := bevel(HOVER, true)
	skin.set_stylebox("normal", "Button", raised)
	skin.set_stylebox("hover", "Button", bevel(HOVER))
	skin.set_stylebox("pressed", "Button", pressed)
	skin.set_stylebox("hover_pressed", "Button", pressed)
	skin.set_stylebox("disabled", "Button", bevel(PANEL))
	skin.set_stylebox("focus", "Button", flat(Color.TRANSPARENT, Vector2(18, 8), AMBER, 2))

	skin.set_stylebox("panel", "Frame", StyleBoxEmpty.new())
	skin.set_stylebox("panel", "Workspace", flat(BUTTON, Vector2.ZERO))
	_variation(skin, "CardWindow", "PanelContainer")
	var window := bevel(PANEL, false, Vector2(26, 20))
	# Drawn in from the edges, to leave some desktop showing.
	window.set_expand_margin_all(-12)
	skin.set_stylebox("panel", "CardWindow", window)
	_variation(skin, "MenuFrame", "PanelContainer")
	skin.set_stylebox("panel", "MenuFrame", bevel(PANEL, false, Vector2(4, 4)))
	_variation(skin, "Taskbar", "PanelContainer")
	skin.set_stylebox("panel", "Taskbar", bevel(BUTTON, false, Vector2(5, 5)))
	_variation(skin, "Tray", "PanelContainer")
	skin.set_stylebox("panel", "Tray", bevel(PANEL, true, Vector2(10, 2)))

	_variation(skin, "TitleBar", "Label")
	skin.set_stylebox("normal", "TitleBar", gradient())
	skin.set_font_size("font_size", "TitleBar", 22)

	# Room above the label for the icon, which a button's own would pad too far.
	_variation(skin, "DesktopIcon", "Button")
	var plain := flat(Color.TRANSPARENT, Vector2(2, 0))
	var lit := flat(HOVER, Vector2(2, 0))
	var chosen := flat(Color.TRANSPARENT, Vector2(2, 0), AMBER, 1)
	for style: StyleBox in [plain, lit, chosen]:
		style.content_margin_top = 66.0
	for state in ["normal", "disabled"]:
		skin.set_stylebox(state, "DesktopIcon", plain)
	for state in ["hover", "pressed", "hover_pressed"]:
		skin.set_stylebox(state, "DesktopIcon", lit)
	skin.set_stylebox("focus", "DesktopIcon", chosen)
	skin.set_font_size("font_size", "DesktopIcon", 16)
	skin.set_constant("outline_size", "DesktopIcon", 4)
	skin.set_constant("line_spacing", "DesktopIcon", -7)
	skin.set_color("font_outline_color", "DesktopIcon", NIGHT)

	_variation(skin, "TrayIcon", "Button")
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		skin.set_stylebox(state, "TrayIcon", flat(Color.TRANSPARENT if state == "normal" else HOVER,
				Vector2(2, 0)))
	skin.set_stylebox("focus", "TrayIcon", flat(Color.TRANSPARENT, Vector2(2, 0), AMBER, 1))

	_variation(skin, "MenuItem", "Button")
	var picked := flat(HOVER, Vector2(10, 5))
	skin.set_stylebox("normal", "MenuItem", flat(Color.TRANSPARENT, Vector2(10, 5)))
	for state in ["hover", "pressed", "hover_pressed", "focus"]:
		skin.set_stylebox(state, "MenuItem", picked)
	skin.set_constant("h_separation", "MenuItem", 12)

	for bar in ["VScrollBar", "HScrollBar"]:
		skin.set_stylebox("scroll", bar, bevel(PANEL, true, Vector2(6, 6)))
		skin.set_stylebox("grabber", bar, bevel(HOVER, false, Vector2(6, 6)))
		skin.set_stylebox("grabber_highlight", bar, bevel(BORDER, false, Vector2(6, 6)))
		skin.set_stylebox("grabber_pressed", bar, bevel(BORDER, false, Vector2(6, 6)))
	var line := StyleBoxLine.new()
	line.color = BORDER
	line.vertical = true
	skin.set_stylebox("separator", "VSeparator", line)
	for state in ["checked", "checked_disabled"]:
		skin.set_icon(state, "CheckBox", _tick_box(true))
	for state in ["unchecked", "unchecked_disabled"]:
		skin.set_icon(state, "CheckBox", _tick_box(false))
	return skin


static func _tick_box(ticked: bool) -> ImageTexture:
	var image := Image.create_empty(18, 18, false, Image.FORMAT_RGBA8)
	image.fill(MAUVE)
	image.fill_rect(Rect2i(0, 0, 16, 16), NIGHT)
	image.fill_rect(Rect2i(2, 2, 14, 14), PANEL)
	if ticked:
		for x in 10:
			var y := 9 + x if x < 3 else 14 - x
			image.fill_rect(Rect2i(4 + x, y - 1, 1, 4), AMBER)
	return ImageTexture.create_from_image(image)


static func _variation(skin: Theme, type: String, base: String) -> void:
	skin.set_type_variation(type, base)


static func _pad(style: StyleBox, margin: Vector2) -> void:
	style.content_margin_left = margin.x
	style.content_margin_right = margin.x
	style.content_margin_top = margin.y
	style.content_margin_bottom = margin.y

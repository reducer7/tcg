class_name CardStyle
extends RefCounted
## The confetti and light which go with each finish, for CardViewer.

enum Shape { PAPER, DOT, SPARK, DIAMOND, SHARD, DROP, SPORE, CHAD, PIXEL, TENDRIL, SIGIL, MISPRINT }

const SIZE := 32

static var _textures := {}


## burst and motes are shapes; sizes are in pixels; a positive fall sinks and a
## negative one rises; spin is in degrees a second.
static func of(finish: CardData.Finish) -> Dictionary:
	match finish:
		CardData.Finish.FOIL:
			return _style(Shape.PAPER, Shape.SPARK, ["e8f0ff", "aab8d0", "7f93b8", "ffffff"], "b8c8e8", "5a6a90")
		CardData.Finish.HOLO:
			return _style(Shape.SPARK, Shape.SPARK, ["ff6b8b", "ffd166", "6bffb0", "4dd8ff", "b58cff"], "c759d9", "4ddbe6",
					{burst_size = Vector2(8, 22), spin = 60.0})
		CardData.Finish.REVERSE_HOLO:
			return _style(Shape.DIAMOND, Shape.DIAMOND, ["9ff5e0", "a8c8ff", "e0b0ff", "ffc4dd"], "7fe0d0", "a080e0",
					{spin = 90.0})
		CardData.Finish.COSMOS:
			return _style(Shape.DOT, Shape.SPARK, ["ffffff", "6a8cff", "b060ff", "ff70c0"], "5040c0", "d050b0",
					{fall = 0.0, burst_size = Vector2(3, 14), mote_size = Vector2(4, 13)})
		CardData.Finish.CRACKED_ICE:
			return _style(Shape.SHARD, Shape.SHARD, ["ffffff", "c8f4ff", "7fd4ff", "4a90d0"], "a0e8ff", "3870c0",
					{fall = 260.0, burst_size = Vector2(9, 24), spin = 220.0})
		CardData.Finish.RAINBOW:
			return _style(Shape.PAPER, Shape.PAPER, ["ff3b3b", "ff9f1c", "ffe93b", "3ddc63", "2fb8ff", "8a5cff"], "ff5090", "40d0ff",
					{fall = 140.0, burst_size = Vector2(9, 17)})
		CardData.Finish.GOLD:
			return _style(Shape.PAPER, Shape.SPARK, ["fff1b8", "ffd24a", "d99a1e", "a86f10"], "ffc840", "b06a10",
					{fall = 120.0})
		CardData.Finish.BLACK_AND_WHITE:
			return _style(Shape.PAPER, Shape.DOT, ["ffffff", "b4b4b4", "6e6e6e", "303030"], "d8d8d8", "505050",
					{fall = 130.0})
		CardData.Finish.MISPRINT:
			# The colour is in the shape, out of register like the card.
			return _style(Shape.MISPRINT, Shape.MISPRINT, ["ffffff"], "ff30c0", "20e0ff",
					{burst_size = Vector2(12, 22), mote_size = Vector2(6, 11), spin = 40.0})
		CardData.Finish.CURSED:
			return _style(Shape.TENDRIL, Shape.TENDRIL, ["12001c", "35084d", "6b1c8c", "9a3cc0"], "7a20a8", "200830",
					{fall = -45.0, burst_size = Vector2(16, 40), mote_size = Vector2(9, 20), spin = 110.0})
		CardData.Finish.MASCARA_RAIN:
			return _style(Shape.DROP, Shape.DROP, ["07040f", "1c1830", "3c3c60", "6c7098"], "7880a8", "282840",
					{fall = 420.0, burst_size = Vector2(10, 24), mote_size = Vector2(6, 14), spin = 0.0, upright = true,
					mote_fall = 90.0})
		CardData.Finish.BLACK_MOULD:
			return _style(Shape.SPORE, Shape.SPORE, ["0c1408", "34461f", "5f7238", "93a878"], "6a8040", "1c2810",
					{fall = -6.0, speed = 0.45, lifetime = 2.6, burst_size = Vector2(8, 30), mote_size = Vector2(6, 18), spin = 15.0})
		CardData.Finish.DOT_MATRIX:
			return _style(Shape.CHAD, Shape.PIXEL, ["f2eed8", "d8d2b8", "a8a498", "3c3c58"], "e6e0c8", "505070",
					{fall = 200.0, burst_size = Vector2(7, 12), mote_size = Vector2(4, 6), spin = 0.0, upright = true})
		CardData.Finish.DOUBLE_CURSED:
			return _style(Shape.TENDRIL, Shape.SIGIL, ["ff1438", "c02070", "8a28c8", "2a0638"], "e01848", "7020b0",
					{fall = -45.0, burst_size = Vector2(16, 40), mote_size = Vector2(12, 24), spin = 80.0})
		CardData.Finish.DEEP_BLACK:
			return _style(Shape.SHARD, Shape.SPARK, ["000000", "240046", "5a189a", "9d4edd", "c77dff"], "7b2cbf", "14002a",
					{burst_size = Vector2(9, 24)})
	return _style(Shape.PAPER, Shape.DOT, ["fff4dc", "4ddbe6", "c759d9", "f273bf"], "9e38d9", "4ddbe6")


static func texture(shape: Shape) -> Texture2D:
	if not _textures.has(shape):
		var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		for y in SIZE:
			for x in SIZE:
				var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / SIZE * 2.0 - Vector2.ONE
				image.set_pixel(x, y, _pixel(shape, p))
		_textures[shape] = ImageTexture.create_from_image(image)
	return _textures[shape]


static func _style(burst: Shape, motes: Shape, colors: Array, halo_a: String, halo_b: String, changes := {}) -> Dictionary:
	var style := {
		burst = burst, motes = motes, colors = colors.map(func(hex: String) -> Color: return Color(hex)),
		halo_a = Color(halo_a), halo_b = Color(halo_b),
		fall = 60.0, mote_fall = 0.0, speed = 1.0, lifetime = 1.1, spin = 180.0, upright = false,
		burst_size = Vector2(6, 15), mote_size = Vector2(4, 9),
	}
	style.merge(changes, true)
	if style.mote_fall == 0.0:
		style.mote_fall = signf(style.fall) * 6.0 if style.fall != 0.0 else -3.0
	return style


static func _pixel(shape: Shape, p: Vector2) -> Color:
	var a := p.abs()
	var alpha := 0.0
	match shape:
		Shape.PAPER:
			alpha = _edge(maxf(a.x - 0.85, a.y - 0.55))
		Shape.DOT:
			alpha = _edge(p.length() - 0.8)
		Shape.SPARK:
			alpha = _edge((sqrt(a.x) + sqrt(a.y) - 1.0) * 0.5)
		Shape.DIAMOND:
			alpha = _edge(a.x * 1.5 + a.y - 0.95)
		Shape.SHARD:
			alpha = _edge(maxf(absf(p.x + p.y * 0.15) - (p.y + 1.0) * 0.22, p.y - 0.75))
		Shape.DROP:
			var bead := (p - Vector2(0.0, 0.45)).length() - 0.4
			var tail := a.x - 0.4 * clampf((p.y + 0.95) / 1.4, 0.0, 1.0)
			alpha = _edge(minf(bead, maxf(tail, maxf(p.y - 0.45, -0.95 - p.y))))
		Shape.SPORE:
			# A round dot fading into a speckled fuzz.
			var fuzz := 0.65 + 0.7 * fposmod(sin(p.dot(Vector2(127.1, 311.7))) * 43758.5453, 1.0)
			alpha = (1.0 - smoothstep(0.3, 0.95, p.length())) * fuzz
			alpha = clampf(maxf(alpha, _edge(p.length() - 0.42)), 0.0, 1.0)
		Shape.CHAD:
			alpha = _edge(p.length() - 0.85) * (0.75 if p.length() > 0.62 else 1.0)
		Shape.PIXEL:
			alpha = _edge(maxf(a.x, a.y) - 0.75)
		Shape.TENDRIL:
			var t := (p.y + 1.0) * 0.5
			var x := p.x - sin(t * 7.0) * 0.42 * t
			alpha = _edge(maxf(absf(x) - 0.04 - 0.22 * (1.0 - t), a.y - 0.95))
		Shape.SIGIL:
			var d := absf(p.length() - 0.85) - 0.07
			for i in 7:
				var from := Vector2.from_angle(TAU * i / 7.0) * 0.82
				var to := Vector2.from_angle(TAU * (i + 3) / 7.0) * 0.82
				d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, from, to)) - 0.055)
			alpha = _edge(d)
		Shape.MISPRINT:
			var plates := Color(0, 0, 0, 0)
			var offsets := [Vector2(-0.24, 0.1), Vector2.ZERO, Vector2(0.24, -0.14)]
			for i in 3:
				var q: Vector2 = (p - offsets[i]).abs()
				if maxf(q.x - 0.6, q.y - 0.45) < 0.0:
					plates[i] = 1.0
					plates.a = 1.0
			return plates
	return Color(1, 1, 1, alpha)


## Smooths the edge of a shape, given the distance outside it.
static func _edge(distance: float) -> float:
	return clampf(0.5 - distance * SIZE * 0.5, 0.0, 1.0)

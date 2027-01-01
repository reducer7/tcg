shader_type canvas_item;

// A trading card as a flat plane turned in 3D, with foil, glare, a halo and a
// drawn back. The rect is PADDING times the card, to leave room for both.

uniform sampler2D card : source_color, filter_linear_mipmap;
uniform float yaw = 0.0;
uniform float pitch = 0.0;
uniform float flash = 0.0;
// Strength of the halo around the card; zero while it sits in a sleeve.
uniform float glow = 1.0;
// CardData.Finish
uniform int finish = 2;
// Zero once the card has been taken out, leaving only what it leaked.
uniform float body = 1.0;
// Where the card is on its texture: position, then size.
uniform vec4 region = vec4(0.014, 0.018, 0.972, 0.964);
// Half the card's width, in card heights.
uniform float half_width = 0.3333;
uniform vec3 halo_a : source_color = vec3(0.62, 0.22, 0.85);
uniform vec3 halo_b : source_color = vec3(0.3, 0.86, 0.9);

const float PADDING = 1.6;
const float DISTANCE = 3.0;
// Half the card, in card heights.
#define HALF vec2(half_width, 0.5)
// Half a 2:3 card, which the rect is sized around.
const vec2 FRAME = vec2(0.3333, 0.5);
const float RADIUS = 0.028;
// The span of the card in the coordinates the finishes are drawn in.
const vec2 CROP_MIN = vec2(0.014, 0.018);
const vec2 CROP_MAX = vec2(0.986, 0.982);

const vec3 PURPLE = vec3(0.62, 0.22, 0.85);
const vec3 CYAN = vec3(0.3, 0.86, 0.9);
// Where the sigil hovers, and how far above the card in card heights.
const vec2 SIGIL_CENTER = vec2(0.0, -0.06);
const float SIGIL_HEIGHT = 0.21;
const float SIGIL_SCALE = 1.04;

float rounded_box(vec2 p, vec2 half_size, float radius) {
	vec2 q = abs(p) - half_size + radius;
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

vec3 spectrum(float phase) {
	return 0.5 + 0.5 * cos(TAU * (phase + vec3(0.0, 0.33, 0.67)));
}

// Round sparkles, one to a cell, which come and go as the phase moves.
float sparkles(vec2 uv, vec2 count, float rarity, float phase) {
	vec2 cell = floor(uv * count);
	float lit = step(rarity, hash(cell)) * pow(max(sin(hash(cell + 7.0) * TAU + phase * 9.0), 0.0), 4.0);
	return lit * (1.0 - smoothstep(0.15, 0.5, length(fract(uv * count) - 0.5)));
}

// A random number for whichever irregular shard the point falls in.
float shard(vec2 p) {
	vec2 base = floor(p);
	float nearest = 8.0;
	float id = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 cell = base + vec2(float(x), float(y));
			vec2 point = cell + vec2(hash(cell), hash(cell + 19.0));
			float d = distance(p, point);
			if (d < nearest) {
				nearest = d;
				id = hash(cell + 3.0);
			}
		}
	}
	return id;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.3 + 11.0) * 0.28 + noise(p * 5.1 + 23.0) * 0.17;
}

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	return length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0));
}

#include "res://shaders/tentacles.gdshaderinc"

void add_layer(inout vec4 under, vec4 over) {
	under = vec4(mix(under.rgb, over.rgb, over.a / max(over.a + under.a * (1.0 - over.a), 0.0001)),
			over.a + under.a * (1.0 - over.a));
}

// A summoning circle. Returns its lines and the glow around them.
vec2 sigil(vec2 p) {
	float r = length(p);
	float angle = atan(p.y, p.x) + TIME * 0.12;
	vec2 q = vec2(cos(angle), sin(angle)) * r;
	float d = min(abs(r - 0.29), abs(r - 0.255));
	d = min(d, abs(r - 0.085));
	// A seven pointed star.
	for (int i = 0; i < 7; i++) {
		float a = float(i) * TAU / 7.0;
		float b = a + TAU * 3.0 / 7.0;
		d = min(d, segment(q, vec2(cos(a), sin(a)) * 0.255, vec2(cos(b), sin(b)) * 0.255));
	}
	// Runes between the outer rings.
	float cell = angle / TAU * 36.0;
	vec2 rune = vec2(fract(cell) - 0.5, (r - 0.2725) / 0.028);
	float id = mod(floor(cell), 36.0);
	float stroke = min(segment(rune, vec2(hash(vec2(id, 1.0)) - 0.5, -0.35), vec2(hash(vec2(id, 2.0)) - 0.5, 0.35)),
			segment(rune, vec2(-0.3, hash(vec2(id, 3.0)) - 0.5), vec2(0.3, hash(vec2(id, 4.0)) - 0.5)));
	float runes = (1.0 - smoothstep(0.08, 0.16, stroke)) * step(abs(rune.y), 0.45);
	return vec2(max(1.0 - smoothstep(0.0018, 0.0045, d), runes), exp(-d * 90.0) * step(r, 0.33));
}

// The eye left clean in the middle of the mascara: its centre and half width.
const vec2 EYE = vec2(-0.01, -0.19);
const float HALF_EYE = 0.17;

// A brush stroke from a to b, tapering from one half width to the other.
float stroke_of(vec2 p, vec2 a, vec2 b, float from, float to, float soft) {
	vec2 ab = b - a;
	float h = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.000001), 0.0, 1.0);
	return 1.0 - smoothstep(-soft, soft, length(p - a - ab * h) - mix(from, to, h));
}

// Clotted lashes which curl up off the card from the upper lid. p is where the
// ray from eye meets the card, so each point of a lash is drawn where it would
// be seen against it. Returns their cover, how high that part stands, and the
// shadow they drop.
vec3 lashes(vec2 p, vec3 eye) {
	vec3 result = vec3(0.0);
	if (abs(p.x - EYE.x) > 0.34 || abs(p.y - EYE.y) > 0.25) {
		return result;
	}
	const int PIECES_OF = 4;
	for (int i = 0; i < 17; i++) {
		float jitter = hash(vec2(float(i), 9.0));
		float at = -0.84 + float(i) * 0.108 + (jitter - 0.5) * 0.05;
		float reach = 0.8 + 0.4 * jitter + 0.25 * at;
		vec3 root = vec3(EYE + vec2(at * HALF_EYE, -0.072 * (1.0 - at * at) - at * 0.02), 0.0);
		// Out towards the viewer first, then curling up and away.
		vec3 bend = root + vec3(at * 0.02, -0.004, 0.11) * reach;
		vec3 tip = root + vec3(at * 0.055 + 0.012, -0.062, 0.14) * reach;
		vec2 seen = root.xy;
		vec2 shade = root.xy;
		float width = 0.0048;
		for (int piece = 1; piece <= PIECES_OF; piece++) {
			float t = float(piece) / float(PIECES_OF);
			vec3 point = mix(mix(root, bend, t), mix(bend, tip, t), t);
			float nearer = eye.z / (eye.z - point.z);
			vec2 to = eye.xy + (point.xy - eye.xy) * nearer;
			// Lit from above, so the shadow falls down into the eye.
			vec2 shade_to = point.xy + point.z * vec2(0.2, 0.75);
			float to_width = 0.0048 * pow(1.0 - t, 0.7) * nearer + 0.0004;
			float cover = stroke_of(p, seen, to, width, to_width, 0.0014);
			if (cover > result.x) {
				result.xy = vec2(cover, point.z);
			}
			// Fading towards the tip, where it falls furthest from the lash.
			result.z = max(result.z, stroke_of(p, shade, shade_to, width, to_width, 0.006) * (1.0 - 0.8 * t));
			seen = to;
			shade = shade_to;
			width = to_width;
		}
	}
	return result;
}

// A wandering black tear, from x and y at its top down to end.
float tear(vec2 p, vec2 top, float end, float width, float seed) {
	end += sin(TIME * 0.35 + seed * 2.0) * 0.02;
	float along = clamp((p.y - top.y) / (end - top.y), 0.0, 1.0);
	float wander = sin(p.y * 31.0 + seed * 3.0) * 0.008 + (noise(vec2(p.y * 22.0, seed)) - 0.5) * 0.03;
	float x = p.x - top.x - wander * smoothstep(0.0, 0.3, along) + (noise(p * 90.0) - 0.5) * 0.006;
	// Broad where it leaves the smear, then thin and uneven.
	float w = width * mix(2.2, 0.6, smoothstep(0.0, 0.4, along)) * (0.55 + 0.9 * noise(vec2(p.y * 34.0, seed + 7.0)));
	float run = (1.0 - smoothstep(w * 0.25, w * 1.3, abs(x))) * smoothstep(-0.02, 0.04, p.y - top.y)
			* (1.0 - smoothstep(end - 0.02, end, p.y));
	float bead = 1.0 - smoothstep(width * 0.8, width * 1.7, length(vec2(x, (p.y - end) * 0.65)));
	return max(run * (0.9 - 0.3 * sin(along * PI)), bead * 0.95);
}

// The make-up left around an eye, and the black tears running from it off the
// card. The eye itself is only the shape left clean in the middle.
float mascara(vec2 p) {
	vec2 q = p - EYE;
	float u = q.x / HALF_EYE;
	// The outer corner, on the right, sits higher.
	float v = q.y + u * 0.02;
	float open_by = max(1.0 - u * u, 0.0);
	float upper = -0.072 * open_by;
	float lower = 0.046 * open_by;
	float clear = smoothstep(-0.004, 0.012, max(max(upper - v, v - lower), (abs(u) - 1.0) * HALF_EYE));
	float grain = fbm(p * 38.0);
	float fine = noise(p * 150.0);
	vec2 rough = vec2(noise(p * 26.0), noise(p * 26.0 + 17.0)) - 0.5;
	float span = 1.0 - smoothstep(0.75, 1.25, abs(u - 0.1 + rough.x * 0.5));

	// The lids: heavy above with a flick at the corner, softer below.
	float on_eye = 1.0 - smoothstep(0.95, 1.08, abs(u));
	float wet = (1.0 - smoothstep(0.004, 0.012, abs(v - upper) - 0.006 * smoothstep(-1.0, 1.0, u))) * on_eye;
	wet = max(wet, (1.0 - smoothstep(0.001, 0.008, abs(v - lower - rough.y * 0.006))) * on_eye * 0.85);
	vec2 e = vec2(q.x, v);
	wet = max(wet, 1.0 - smoothstep(0.002, 0.009, segment(e, vec2(HALF_EYE * 0.93, -0.008), vec2(HALF_EYE * 1.27, -0.036))));

	// Smoky shadow over the lid, heaviest at the outer corner, and in its crease.
	float heavy = mix(0.55, 1.0, smoothstep(-0.8, 0.9, u));
	float above = (v - upper + 0.03 + rough.y * 0.035) / 0.045;
	float smoke = exp(-above * above) * span * heavy;
	float crease = (v - upper * 1.25 + 0.058 + rough.y * 0.014) / 0.014;
	smoke = max(smoke, exp(-crease * crease) * span * 0.65);
	vec2 corner = (e - vec2(HALF_EYE * 1.02, -0.012) + rough * 0.06) * vec2(1.0, 1.25);
	smoke = max(smoke, exp(-dot(corner, corner) * 320.0));

	// A blotchy smear below, breaking up as it spreads down the cheek.
	float below = v - lower + (grain - 0.5) * 0.13 + rough.y * 0.04;
	float smear = (1.0 - smoothstep(0.015, 0.125, below)) * smoothstep(-0.006, 0.004, v - lower) * span;
	smear *= (0.4 + 0.85 * smoothstep(0.25, 0.75, grain)) * mix(0.85, 1.1, fine);
	wet = max(wet, max(smoke * (0.5 + 0.9 * grain), smear) * clear * (0.85 + 0.3 * fine));

	wet = max(wet, tear(p, vec2(-0.085, -0.15), 0.63, 0.008, 1.0));
	wet = max(wet, tear(p, vec2(0.105, -0.17), 0.31, 0.007, 2.0));
	wet = max(wet, tear(p, vec2(0.15, -0.2), 0.7, 0.006, 3.0));
	wet = max(wet, tear(p, vec2(0.01, -0.15), 0.08, 0.005, 4.0));
	wet = max(wet, tear(p, vec2(-0.13, -0.18), -0.02, 0.005, 5.0));
	return min(wet, 1.0) * 0.94;
}

// Finds a point of the card on its texture.
vec2 sheet(vec2 uv) {
	return region.xy + (uv - CROP_MIN) / (CROP_MAX - CROP_MIN) * region.zw;
}

vec3 front(vec2 local) {
	vec2 uv = mix(CROP_MIN, CROP_MAX, local / (HALF * 2.0) + 0.5);
	vec3 color = texture(card, sheet(uv)).rgb;

	float saturation = max(color.r, max(color.g, color.b)) - min(color.r, min(color.g, color.b));
	float luma = dot(color, vec3(0.299, 0.587, 0.114));
	// Effects stay off the cream lettering, so it remains crisp.
	float ink = 1.0 - smoothstep(0.7, 0.9, luma) * (1.0 - smoothstep(0.15, 0.3, saturation));
	// The picture: the window CardFace prints.
	vec2 window = smoothstep(vec2(0.077, 0.17), vec2(0.089, 0.182), uv)
			* (1.0 - smoothstep(vec2(0.911, 0.918), vec2(0.923, 0.93), uv));
	float art = window.x * window.y;
	float tip = yaw * 2.4 + pitch * 2.0;
	float phase = dot(uv, vec2(1.0, 0.7)) * 1.6 + tip + TIME * 0.05;

	if (finish == 1) { // Foil: bright silver streaks over a brushed grain.
		float streak = pow(0.5 + 0.5 * sin(dot(uv, vec2(1.0, 0.55)) * 11.0 + tip * 5.0 + TIME * 0.6), 5.0);
		float grain = hash(vec2(floor(uv.y * 260.0), 3.0));
		color += vec3(0.72, 0.82, 1.0) * ink * (streak * (0.34 + 0.14 * grain) + 0.025 * grain);
	} else if (finish == 2) { // Holo: rainbow bands and glitter in the picture.
		float band = smoothstep(0.55, 1.0, 0.5 + 0.5 * sin(phase * TAU * 0.7));
		color += spectrum(phase) * band * saturation * mix(0.12, 0.6, art);
		color += vec3(0.8, 0.95, 1.0) * sparkles(uv, vec2(70.0, 105.0), 0.97, phase) * art;
	} else if (finish == 3) { // Reverse holo: a diamond lattice everywhere but the picture.
		vec2 lattice = vec2(uv.x + uv.y * 1.5, uv.x - uv.y * 1.5) * 9.0;
		vec2 diamond = abs(fract(lattice) - 0.5);
		float facet = 1.0 - smoothstep(0.25, 0.5, max(diamond.x, diamond.y));
		float shift = tip + TIME * 0.08 + hash(floor(lattice)) * 0.25 + uv.y;
		color += spectrum(shift) * (0.1 + 0.3 * facet) * ink * (1.0 - art);
	} else if (finish == 4) { // Cosmos: clouds of colour and twinkling discs.
		float cloud = 0.5 + 0.5 * sin(uv.x * 9.0 + sin(uv.y * 7.0 + tip * 2.0) * 2.0);
		color += spectrum(cloud * 0.35 + 0.5 + tip * 0.2) * cloud * 0.2 * art;
		float stars = sparkles(uv, vec2(9.0, 13.5), 0.6, phase * 0.5) * 0.45
				+ sparkles(uv + 0.37, vec2(24.0, 36.0), 0.75, phase)
				+ sparkles(uv + 0.71, vec2(70.0, 105.0), 0.93, phase);
		color += mix(vec3(1.0), spectrum(phase), 0.5) * stars * art * ink;
	} else if (finish == 5) { // Cracked ice: each shard catches the light in turn.
		float id = shard(uv * vec2(8.0, 12.0));
		float lit = pow(0.5 + 0.5 * sin(id * TAU * 3.0 + tip * 4.0 + TIME * 0.7), 3.0);
		color += mix(spectrum(id + tip * 0.3), vec3(0.7, 0.95, 1.0), 0.2) * lit * ink * mix(0.2, 0.46, art);
	} else if (finish == 6) { // Rainbow: the whole card washed in moving colour.
		vec3 wash = spectrum(dot(uv, vec2(0.8, 0.6)) * 1.3 + tip * 0.6 + TIME * 0.08);
		vec3 screened = 1.0 - (1.0 - color) * (1.0 - wash * 0.55);
		color = mix(color, screened, ink * 0.85);
		color += sparkles(uv, vec2(60.0, 90.0), 0.95, phase) * ink;
	} else if (finish == 7) { // Gold: gilded, with a warm sheen.
		vec3 gold = mix(vec3(0.12, 0.06, 0.01), vec3(1.0, 0.72, 0.22), smoothstep(0.0, 0.55, luma));
		gold = mix(gold, vec3(1.0, 0.95, 0.7), smoothstep(0.55, 1.0, luma));
		color = mix(color, gold, 0.9);
		float sheen = pow(0.5 + 0.5 * sin(dot(uv, vec2(1.0, 0.6)) * 7.0 + tip * 4.0 + TIME * 0.7), 8.0);
		color += vec3(1.0, 0.85, 0.45) * sheen * 0.35 * ink;
		color += vec3(1.0, 0.95, 0.75) * sparkles(uv, vec2(60.0, 90.0), 0.95, phase) * ink;
	} else if (finish == 8) { // Black and white, with film grain.
		float grey = smoothstep(0.03, 0.92, luma);
		color = vec3(grey + (hash(floor(uv * vec2(260.0, 390.0))) - 0.5) * 0.09);
	} else if (finish == 9) { // Misprint: the colour plates are out of register.
		color.r = texture(card, sheet(uv + vec2(-0.017, 0.007))).r;
		color.b = texture(card, sheet(uv + vec2(0.015, -0.009))).b;
	} else if (finish == 11) { // Mascara rain: the colour washes out where it has run.
		color = mix(color, vec3(luma) * vec3(0.82, 0.86, 1.0), 0.45);
	} else if (finish == 12) { // Black mould, creeping in from the damp edges.
		vec2 from_edge = min(uv, 1.0 - uv) * vec2(0.667, 1.0);
		float damp = 1.0 - smoothstep(0.0, 0.2, min(from_edge.x, from_edge.y));
		damp = max(damp, 1.0 - smoothstep(0.05, 0.36, length((uv - vec2(0.85, 0.8)) * vec2(0.667, 1.0))));
		float growth = fbm(local * 16.0) + damp * 0.34 - 0.37;
		float spore = noise(local * 120.0);
		float stain = smoothstep(0.2, 0.48, growth);
		color = mix(color, color * vec3(0.62, 0.66, 0.38), stain);
		// A pale fuzz around each dark colony.
		float edge_of = growth + (spore - 0.5) * 0.14;
		color = mix(color, vec3(0.36, 0.43, 0.3), smoothstep(0.36, 0.45, edge_of) * (0.3 + 0.35 * spore));
		float colony = smoothstep(0.43, 0.54, edge_of);
		color = mix(color, mix(vec3(0.008, 0.014, 0.008), vec3(0.09, 0.12, 0.07), spore * noise(local * 45.0)), colony);
		float speck = smoothstep(0.76, 0.86, noise(local * 62.0)) * smoothstep(0.18, 0.4, growth);
		color = mix(color, vec3(0.015, 0.025, 0.012), speck * 0.9);
	} else if (finish == 13) { // Dot matrix: one tired ribbon on tractor feed paper.
		vec2 count = vec2(150.0, 225.0);
		vec2 grid = uv * count;
		vec3 sampled = texture(card, sheet((floor(grid) + 0.5) / count)).rgb;
		float dark = 1.0 - smoothstep(0.08, 0.68, dot(sampled, vec3(0.299, 0.587, 0.114)));
		float dots = 1.0 - smoothstep(-0.12, 0.12, length(fract(grid) - 0.5) - sqrt(dark) * 0.64);
		// Too small to resolve in a sleeve, so print a flat tone instead.
		dots = mix(dots, dark, smoothstep(0.35, 0.8, fwidth(grid.x)));
		float ribbon = 0.85 + 0.15 * noise(vec2(uv.y * 45.0, 2.0));
		color = mix(vec3(0.9, 0.88, 0.78), vec3(0.07, 0.07, 0.16), dots * ribbon);
		color *= 1.0 - 0.06 * step(0.5, fract(uv.y * 14.0));
		vec2 hole = vec2((min(uv.x, 1.0 - uv.x) - 0.025) * 0.667, (fract(uv.y * 18.0) - 0.5) / 18.0);
		color = mix(color, vec3(0.04), 1.0 - smoothstep(0.009, 0.011, length(hole)));
	} else if (finish == 15) { // Deep black: nothing but black and purple.
		vec3 deep = mix(vec3(0.004, 0.0, 0.01), vec3(0.2, 0.025, 0.34), smoothstep(0.08, 0.75, luma));
		deep = mix(deep, vec3(0.8, 0.55, 1.0), smoothstep(0.72, 0.98, luma));
		deep += vec3(0.16, 0.02, 0.3) * smoothstep(0.25, 0.7, saturation);
		float gloss = pow(0.5 + 0.5 * sin(dot(uv, vec2(1.0, 0.6)) * 6.0 + tip * 4.0 + TIME * 0.5), 6.0);
		color = deep + vec3(0.3, 0.08, 0.55) * gloss * 0.3;
		color += vec3(0.7, 0.4, 1.0) * sparkles(uv, vec2(45.0, 68.0), 0.95, phase) * art;
	}

	if (finish == 10 || finish == 14) { // Cursed: the card darkens around its visitor.
		color *= mix(0.72, 0.45, smoothstep(0.1, 0.5, length(local)));
	}
	if (finish == 14) { // Double cursed: lit and shadowed by the sigil above.
		color = mix(color, color * vec3(1.1, 0.55, 0.75), 0.5);
		vec2 cast = sigil((local - SIGIL_CENTER - vec2(0.04, 0.085)) / SIGIL_SCALE);
		color *= 1.0 - 0.7 * max(cast.x, cast.y * 0.6);
		color += vec3(0.35, 0.02, 0.18) * exp(-dot(local - SIGIL_CENTER, local - SIGIL_CENTER) * 25.0) * 0.35;
	}

	float sweep = dot(local - vec2(yaw, pitch) * 1.6, normalize(vec2(1.0, 0.55)));
	color += vec3(1.0, 0.92, 0.98) * exp(-sweep * sweep * 45.0) * 0.1;
	return color;
}

vec3 back(vec2 local, float edge) {
	vec3 color = mix(vec3(0.09, 0.06, 0.17), vec3(0.04, 0.03, 0.08), length(local) * 1.6);
	float r = length(local);
	float angle = atan(local.y, local.x);

	float arms = smoothstep(0.35, 0.95, sin(angle * 3.0 + r * 42.0 - TIME * 1.6));
	float swirl = arms * smoothstep(0.015, 0.05, r) * (1.0 - smoothstep(0.1, 0.17, r));
	color = mix(color, mix(CYAN, PURPLE, smoothstep(0.02, 0.15, r)), swirl);
	color += CYAN * exp(-r * r * 1800.0);

	// A hexagon around the swirl, like the emblem on the front.
	vec2 h = abs(local);
	float hexagon = max(h.x * 0.866 + h.y * 0.5, h.y) - 0.21;
	color = mix(color, PURPLE, 1.0 - smoothstep(0.006, 0.009, abs(hexagon)));

	color = mix(color, PURPLE * 0.75, smoothstep(-0.034, -0.031, edge));
	color = mix(color, CYAN, 1.0 - smoothstep(0.002, 0.004, abs(edge + 0.048)));
	color = mix(color, vec3(0.005), smoothstep(-0.012, -0.01, edge));
	return color;
}

// Deep black now and then stutters and goes out altogether. One when it is dark.
float blackout() {
	const float EVERY = 9.0;
	const float FLICKER = 0.5;
	const float DARK = 2.0;
	float cycle = floor(TIME / EVERY);
	// A different moment of each cycle, so it can't be counted on.
	float since = mod(TIME, EVERY) - 1.0 - hash(vec2(cycle, 7.0)) * 5.0;
	if (since < 0.0 || since > FLICKER + DARK) {
		return 0.0;
	}
	return since < FLICKER ? step(0.5, hash(vec2(floor(since * 16.0), cycle))) : 1.0;
}

void fragment() {
	vec2 p = (UV - 0.5) * PADDING * FRAME * 2.0;
	mat3 turn = mat3(vec3(cos(yaw), 0.0, -sin(yaw)), vec3(0.0, 1.0, 0.0), vec3(sin(yaw), 0.0, cos(yaw)));
	mat3 tip = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(pitch), sin(pitch)), vec3(0.0, -sin(pitch), cos(pitch)));
	mat3 rotation = turn * tip;

	// Cast a ray from the eye through this pixel on to the turned card.
	vec3 eye = vec3(0.0, 0.0, -DISTANCE);
	vec3 ray = vec3(p, 0.0) - eye;
	float facing = dot(ray, rotation[2]);
	float along = dot(-eye, rotation[2]) / (abs(facing) < 0.0001 ? 0.0001 : facing);
	vec3 hit = eye + ray * along;
	vec2 local = vec2(dot(hit, rotation[0]), dot(hit, rotation[1]));
	if (facing < 0.0) {
		local.x = -local.x;
	}

	float edge = rounded_box(local, HALF, RADIUS);
	float soft = clamp(fwidth(edge), 0.0005, 0.01);
	float inside = 1.0 - smoothstep(-soft, soft, edge);
	// Cut-out art has its own outline, such as clipped corners.
	inside *= texture(card, region.xy + clamp(local / (HALF * 2.0) + 0.5, 0.0, 1.0) * region.zw).a;
	vec3 color = facing < 0.0 ? back(local, edge) : front(local);
	color += flash * 0.8;

	vec3 halo_color = mix(halo_a, halo_b, 0.5 + 0.5 * sin(atan(local.y, local.x) + TIME * 0.9));
	float halo = exp(-max(edge, 0.0) * 28.0) * (0.5 + 0.08 * sin(TIME * 2.0) + flash * 0.5);
	// Fade out before the rect ends, so the halo never shows a straight edge.
	vec2 border = smoothstep(vec2(0.0), vec2(0.08), min(UV, 1.0 - UV));
	halo *= border.x * border.y * glow;

	vec4 result = vec4(mix(halo_color, color, inside), mix(halo, 1.0, inside) * body);
	// Some finishes spill past the edges of the card.
	if (facing >= 0.0) {
		vec4 arms = vec4(0.0);
		float arm_height = 0.0;
		if (finish == 10 || finish == 14) {
			float twice = finish == 14 ? 1.0 : 0.0;
			vec3 marks = arm_marks(local);
			result.rgb *= 1.0 - 0.55 * marks.x * inside;
			result.rgb = mix(result.rgb, vec3(0.006, 0.0, 0.012), marks.y * 0.94 * inside);
			result.rgb += mix(vec3(0.34, 0.06, 0.5), vec3(0.6, 0.03, 0.2), twice) * marks.z * 0.3 * inside * body;
			// The same ray, measured from the card.
			vec3 from = vec3(dot(eye, rotation[0]), dot(eye, rotation[1]), -dot(eye, rotation[2]));
			vec3 toward = normalize(vec3(dot(ray, rotation[0]), dot(ray, rotation[1]), -dot(ray, rotation[2])));
			arms = cast_arms(from, toward, max(fwidth(p.x), 0.0005), twice, arm_height);
			arms.a *= body * border.x * border.y;
		} else if (finish == 11) {
			add_layer(result, vec4(0.015, 0.008, 0.035, mascara(local) * border.x * border.y));
			vec3 from = vec3(dot(eye, rotation[0]), dot(eye, rotation[1]), -dot(eye, rotation[2]));
			vec3 lash = lashes(local, from);
			result.rgb *= 1.0 - 0.5 * lash.z * inside * body;
			// The higher a lash stands, the more light it catches.
			vec3 gloss = mix(vec3(0.012, 0.006, 0.028), vec3(0.27, 0.22, 0.4), smoothstep(0.02, 0.17, lash.y));
			add_layer(result, vec4(gloss, lash.x * body * border.x * border.y));
		}
		// Whatever hovers higher covers the rest.
		bool arms_on_top = finish == 14 && arm_height > SIGIL_HEIGHT;
		if (!arms_on_top) {
			add_layer(result, arms);
		}
		if (finish == 14) {
			// Meet the ray with a second plane, parallel to the card, so it
			// shifts as the card tilts.
			float height = SIGIL_HEIGHT + sin(TIME * 1.3) * 0.025;
			vec3 lift = -rotation[2] * height;
			float reach = dot(lift - eye, rotation[2]) / max(facing, 0.0001);
			vec3 over = eye + ray * reach - lift;
			vec2 at = vec2(dot(over, rotation[0]), dot(over, rotation[1]));
			vec2 mark = sigil((at - SIGIL_CENTER) / SIGIL_SCALE);
			vec3 light = mix(vec3(1.0, 0.1, 0.25), vec3(0.8, 0.3, 1.0), 0.5 + 0.5 * sin(at.x * 7.0 + at.y * 5.0 + TIME));
			float pulse = 0.85 + 0.15 * sin(TIME * 2.3);
			float cover = max(mark.x * 0.95, mark.y * 0.45) * pulse;
			add_layer(result, vec4(mix(light, vec3(1.0, 0.85, 0.95), mark.x * 0.35), cover * body * border.x * border.y));
		}
		if (arms_on_top) {
			add_layer(result, arms);
		}
	}

	if (finish == 15) {
		float dark = blackout();
		result.rgb *= 1.0 - dark;
		// The glow around it goes out too.
		result.a *= 1.0 - dark * (1.0 - inside);
	}

	COLOR = vec4(result.rgb, result.a * COLOR.a);
}

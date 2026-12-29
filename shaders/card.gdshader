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

// A writhing, tapering arm from root towards tip. Returns its colour and cover.
vec4 tentacle(vec2 p, vec2 root, vec2 tip, float width, float curl, float seed) {
	vec2 along = tip - root;
	float len = length(along);
	vec2 dir = along / len;
	float t = dot(p - root, dir) / len;
	float wave = sin(t * 8.0 - TIME * 1.7 + seed) * 0.022 * t + curl * t * t * t;
	float side = dot(p - root, vec2(-dir.y, dir.x)) - wave;
	float thick = width * pow(clamp(1.0 - t, 0.0, 1.0), 0.8) + 0.002;
	float d = abs(side) - thick;
	// It fades in at the root, as if reaching out of the dark.
	float cover = (1.0 - smoothstep(-0.002, 0.003, d)) * smoothstep(0.0, 0.3, t) * step(t, 1.0);
	float rim = smoothstep(-thick * 0.55, 0.0, d);
	vec3 color = mix(vec3(0.012, 0.0, 0.02), vec3(0.3, 0.07, 0.42), rim * 0.75);
	// Suckers along one side.
	vec2 sucker = vec2(fract(t * 15.0) - 0.5, (side / thick - 0.35) * 1.5);
	float ring = 1.0 - smoothstep(0.07, 0.16, abs(length(sucker) - 0.27));
	color = mix(color, vec3(0.48, 0.2, 0.55), ring * step(t, 0.85) * 0.7);
	return vec4(color, cover);
}

void add_layer(inout vec4 under, vec4 over) {
	under = vec4(mix(under.rgb, over.rgb, over.a / max(over.a + under.a * (1.0 - over.a), 0.0001)),
			over.a + under.a * (1.0 - over.a));
}

vec4 tentacles(vec2 p) {
	vec4 result = vec4(0.0);
	add_layer(result, tentacle(p, vec2(-0.39, 0.42), vec2(-0.05, 0.08), 0.05, 0.11, 0.0));
	add_layer(result, tentacle(p, vec2(0.4, 0.3), vec2(0.1, -0.12), 0.046, -0.12, 2.0));
	add_layer(result, tentacle(p, vec2(-0.4, -0.18), vec2(-0.14, -0.02), 0.032, -0.09, 4.0));
	add_layer(result, tentacle(p, vec2(0.22, 0.57), vec2(0.02, 0.22), 0.042, 0.1, 1.0));
	add_layer(result, tentacle(p, vec2(0.39, -0.42), vec2(0.15, -0.3), 0.028, 0.08, 3.0));
	add_layer(result, tentacle(p, vec2(-0.2, 0.58), vec2(-0.3, 0.2), 0.03, -0.07, 5.0));
	return result;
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

// Black tears from the drake's eye and thin rain, running off the card.
float mascara(vec2 p) {
	float ragged = (noise(p * 60.0) - 0.5) * 0.008;
	float wet = 0.0;
	const int DRIPS = 7;
	// x, where it starts, where it ends, width
	const vec4 drip[DRIPS] = {
		vec4(-0.14, -0.215, 0.6, 0.011), vec4(-0.112, -0.21, 0.29, 0.007),
		vec4(-0.245, 0.12, 0.68, 0.008), vec4(0.04, 0.14, 0.57, 0.006),
		vec4(0.19, 0.1, 0.72, 0.012), vec4(0.27, 0.36, 0.59, 0.006), vec4(-0.04, 0.47, 0.65, 0.009)};
	for (int i = 0; i < DRIPS; i++) {
		vec4 d = drip[i];
		float end = d.z + sin(TIME * 0.35 + float(i) * 2.0) * 0.025;
		float x = p.x - d.x - sin(p.y * 23.0 + float(i)) * 0.006 - ragged;
		float along = clamp((p.y - d.y) / (end - d.y), 0.0, 1.0);
		float width = d.w * mix(1.0, 0.45, sin(along * PI)) + d.w * 0.3 * noise(vec2(p.y * 30.0, float(i)));
		width *= smoothstep(d.y, d.y + 0.07, p.y);
		float run = (1.0 - smoothstep(width * 0.6, width, abs(x))) * step(d.y, p.y) * step(p.y, end);
		float bead = 1.0 - smoothstep(d.w * 1.1, d.w * 1.5, length(vec2(x, (p.y - end) * 0.75)));
		wet = max(wet, max(run, bead));
	}
	// Smudged make-up around the eye.
	float smudge = 1.0 - smoothstep(0.012, 0.05, length((p - vec2(-0.135, -0.205)) * vec2(1.0, 2.2)) + ragged * 2.0);
	wet = max(wet, smudge * 0.8);
	vec2 rain = vec2(p.x * 85.0 + p.y * 2.0, p.y * 7.0 - TIME * 0.25);
	float column = floor(rain.x);
	float streak = step(0.8, hash(vec2(column, 5.0))) * smoothstep(0.45, 0.85, noise(vec2(column, rain.y)));
	streak *= (1.0 - smoothstep(0.08, 0.3, abs(fract(rain.x) - 0.5))) * step(abs(p.x), HALF.x) * step(abs(p.y), 0.56);
	return max(wet * 0.94, streak * 0.6);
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
	float art = smoothstep(0.1, 0.14, uv.y) * (1.0 - smoothstep(0.62, 0.66, uv.y));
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
		if (finish == 10 || finish == 14) {
			vec4 arms = tentacles(local);
			arms.a *= body * border.x * border.y;
			add_layer(result, arms);
		} else if (finish == 11) {
			add_layer(result, vec4(0.015, 0.008, 0.035, mascara(local) * border.x * border.y));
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
	}

	COLOR = vec4(result.rgb, result.a * COLOR.a);
}

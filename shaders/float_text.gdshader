shader_type canvas_item;
// Floats flat 2D text the way the cards move, with a lazy 3D sway and a gentle
// bob, and foils it like them.

// Middle of the control being swayed, in its own pixels.
uniform vec2 center = vec2(50.0, 20.0);
uniform float yaw_amount = 0.45;
uniform float pitch_amount = 0.35;
uniform float bob = 3.0;

const float DEPTH = 130.0;

// Where the pixel is on the text before it sways.
varying vec2 flat_point;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

vec3 spectrum(float phase) {
	return 0.5 + 0.5 * cos(TAU * (phase + vec3(0.0, 0.33, 0.67)));
}

void vertex() {
	flat_point = VERTEX;
	float yaw = sin(TIME * 1.8) * yaw_amount;
	float pitch = cos(TIME * 1.4) * pitch_amount;
	vec2 p = VERTEX - center;
	float z = p.x * sin(yaw) + p.y * sin(pitch);
	p *= vec2(cos(yaw), cos(pitch));
	VERTEX = center + p * (DEPTH / (DEPTH + z)) + vec2(0.0, sin(TIME * 1.6) * bob);
}

void fragment() {
	// The dark drop shadow is left as it is.
	float lit = smoothstep(0.25, 0.6, max(COLOR.r, max(COLOR.g, COLOR.b)));
	float run = flat_point.x + flat_point.y * 0.8;
	// Rainbow tints which drift, bright streaks sweeping across and a brushed grain.
	vec3 foil = mix(COLOR.rgb, spectrum(run / 150.0 - TIME * 0.18), 0.6);
	foil *= 0.9 + 0.2 * hash(vec2(floor(flat_point.y * 0.7), 3.0));
	float streak = pow(0.5 + 0.5 * sin(run / 14.0 - TIME * 2.2), 8.0);
	foil = mix(foil, vec3(1.0), streak * 0.85);
	vec2 cell = floor(flat_point / 3.0);
	float glint = step(0.93, hash(cell)) * pow(max(sin(hash(cell + 7.0) * TAU + TIME * 3.0), 0.0), 8.0);
	COLOR.rgb = mix(COLOR.rgb, foil + glint, lit);
}

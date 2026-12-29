shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform float strength : hint_range(0.0, 1.0) = 0.0;

// Sine-free, so neighbouring noise cells agree exactly on every GPU.
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	float ragged = noise(UV * 7.0) * 0.6 + noise(UV * 17.0) * 0.4;
	float shape = smoothstep(1.0, 0.15, length((UV - 0.5) * 2.0) + (ragged - 0.5) * 0.7);
	float droplets = 0.75 + 0.25 * noise(UV * 90.0);
	ALBEDO = vec3(0.62, 0.74, 0.78);
	ALPHA = shape * droplets * strength * 0.32;
}

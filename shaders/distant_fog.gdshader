shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;

float hash3(vec3 point) {
	point = fract(point * 0.1031);
	point += dot(point, point.yzx + 33.33);
	return fract((point.x + point.y) * point.z);
}

float noise3(vec3 point) {
	vec3 cell = floor(point);
	vec3 fraction = fract(point);
	fraction = fraction * fraction * (3.0 - 2.0 * fraction);
	float a = mix(hash3(cell), hash3(cell + vec3(1.0, 0.0, 0.0)), fraction.x);
	float b = mix(hash3(cell + vec3(0.0, 1.0, 0.0)), hash3(cell + vec3(1.0, 1.0, 0.0)), fraction.x);
	float c = mix(hash3(cell + vec3(0.0, 0.0, 1.0)), hash3(cell + vec3(1.0, 0.0, 1.0)), fraction.x);
	float d = mix(hash3(cell + vec3(0.0, 1.0, 1.0)), hash3(cell + vec3(1.0, 1.0, 1.0)), fraction.x);
	return mix(mix(a, b, fraction.y), mix(c, d, fraction.y), fraction.z);
}

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).r;
	vec3 ndc = vec3(SCREEN_UV, depth) * 2.0 - 1.0;
	vec4 view_position = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	vec3 scene_position = (INV_VIEW_MATRIX * vec4(view_position.xyz / view_position.w, 1.0)).xyz;
	vec3 window_position = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 ray = scene_position - window_position;
	float distance_outside = min(length(ray), 500.0);
	if (depth < 0.000001) {
		distance_outside = min(distance_outside, 100.0);
	}
	vec3 direction = ray / max(length(ray), 0.001);
	float density = 0.0;
	for (int i = 0; i < 6; i++) {
		vec3 sample_position = window_position + direction * distance_outside * (float(i) + 0.5) / 6.0;
		density += 0.7 + 0.6 * noise3(sample_position * 0.12 + vec3(TIME * 0.008, 0.0, 0.0));
	}
	ALBEDO = vec3(0.035, 0.20, 0.22);
	ALPHA = 1.0 - exp(-0.03 * distance_outside * density / 6.0);
	// Thinner over open sky only, so the dark clouds show through.
	if (depth < 0.000001) {
		ALPHA *= 0.8;
	}
}

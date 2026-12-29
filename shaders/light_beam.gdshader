shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;

#include "res://shaders/lamp_light.gdshaderinc"

uniform float strength = 0.55;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
// Metres over which a beam fades where it meets something solid.
uniform float soft_depth = 0.8;
// Half extents (x, z) of the light source and of the area it reaches on the ground.
uniform vec2 source_half = vec2(0.5, 0.25);
uniform vec2 ground_half = vec2(1.5, 2.2);
uniform float beam_height = 6.8;
// How far the beam's foot leans along the instance's local X axis.
uniform float lean = 0.0;

varying float height;
varying float across;
varying float half_width;
varying float view_distance;
varying vec3 world_position;
varying float power;
varying float lamp_variation;

float hash3(vec3 point) {
	point = fract(point * 0.1031);
	point += dot(point, point.yzx + 33.33);
	return fract((point.x + point.y) * point.z);
}

float noise3(vec3 point) {
	vec3 cell = floor(point);
	vec3 f = fract(point);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(hash3(cell), hash3(cell + vec3(1.0, 0.0, 0.0)), f.x);
	float b = mix(hash3(cell + vec3(0.0, 1.0, 0.0)), hash3(cell + vec3(1.0, 1.0, 0.0)), f.x);
	float c = mix(hash3(cell + vec3(0.0, 0.0, 1.0)), hash3(cell + vec3(1.0, 0.0, 1.0)), f.x);
	float d = mix(hash3(cell + vec3(0.0, 1.0, 1.0)), hash3(cell + vec3(1.0, 1.0, 1.0)), f.x);
	return mix(mix(a, b, f.y), mix(c, d, f.y), f.z);
}

// The mesh is a quad spanning x -1..1 and y 0..1, turned here to face the camera about the vertical.
void vertex() {
	height = VERTEX.y;
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec3 slant = normalize(MODEL_MATRIX[0].xyz) * lean;
	vec3 to_camera = INV_VIEW_MATRIX[3].xyz - (foot + slant * 0.5);
	vec3 right = normalize(vec3(to_camera.z, 0.0, -to_camera.x) + vec3(0.00001, 0.0, 0.0));
	// The beam is as wide as its source appears from this direction.
	float top = dot(abs(right.xz), source_half) * 1.15;
	float bottom = dot(abs(right.xz), ground_half);
	half_width = mix(bottom, top, height);
	across = VERTEX.x * half_width;
	world_position = foot + slant * (1.0 - height) + vec3(0.0, height * beam_height, 0.0) + right * across;
	VERTEX = (VIEW_MATRIX * vec4(world_position, 1.0)).xyz;
	view_distance = length(VERTEX);
	power = lamp_power(INSTANCE_CUSTOM, TIME);
	// Per lamp, so both of its beams share one colour.
	lamp_variation = INSTANCE_CUSTOM.g;
}

void fragment() {
	vec3 flow = vec3(TIME * 0.22, TIME * 0.08, TIME * 0.05);
	float drift = noise3(world_position * vec3(0.55, 0.4, 0.55) + flow);
	float wisps = noise3(world_position * vec3(1.7, 0.9, 1.7) - flow * 1.6);
	// Bell-shaped across the width; flatter just under the source so it fills the diffuser.
	float u = clamp(across / half_width, -1.0, 1.0);
	float profile = pow(1.0 - u * u, mix(2.5, 1.0, pow(height, 5.0)));
	// Scattering thins with distance from the source and dies out before the ground.
	float falloff = mix(0.2, 1.0, height * height) * smoothstep(0.0, 0.3, height);
	float density = mix(0.65, 1.25, drift) * mix(0.85, 1.15, wisps);

	// Slightly vary the colour temperature.
	vec3 warm = vec3(1.0, 0.48, 0.12);
	vec3 cool = vec3(1.0, 0.68, 0.30);

	// Without this the flat beam leaves a sharp line where it slices through banners and cars.
	vec3 ndc = vec3(SCREEN_UV, texture(depth_texture, SCREEN_UV).r) * 2.0 - 1.0;
	vec4 scene = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float soft = smoothstep(0.0, soft_depth, VERTEX.z - scene.z / scene.w);

	ALBEDO = mix(warm, cool, lamp_variation);
	ALPHA = clamp(strength * profile * falloff * density, 0.0, 0.8) * soft * power * haze(view_distance);
}

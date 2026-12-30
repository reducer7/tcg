shader_type spatial;
// Iridescent foil. The bands run in world space so body and crimps line up.
render_mode cull_disabled;

uniform vec3 base_color : source_color = vec3(0.5, 0.4, 0.8);
uniform float strength : hint_range(0.0, 1.0) = 0.8;
uniform float bands = 9.0;
uniform float glow : hint_range(0.0, 1.0) = 0.15;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float phase = (world_position.x + world_position.z + world_position.y * 0.6) * bands
			+ (1.0 - facing) * 2.0 + 0.12 * sin(world_position.y * 90.0);
	vec3 rainbow = 0.5 + 0.5 * cos(TAU * (phase + vec3(0.0, 0.33, 0.67)));
	ALBEDO = mix(base_color, rainbow, strength);
	METALLIC = 0.35;
	ROUGHNESS = 0.25;
	EMISSION = ALBEDO * glow;
}

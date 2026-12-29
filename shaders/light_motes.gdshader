shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shaders/lamp_light.gdshaderinc"

uniform vec3 mote_color : source_color = vec3(1.0, 0.72, 0.4);

varying float fade;

// Each instance shares its cone's transform; custom.b is the cone's top/bottom radius ratio.
void vertex() {
	float id = float(INSTANCE_ID);
	float speed = mix(0.05, 0.13, hash1(id + 0.3));
	float height = fract(hash1(id + 1.7) - TIME * speed);
	float angle = hash1(id + 2.9) * TAU + sin(TIME * 0.3 + id) * 0.25;
	float radius = sqrt(hash1(id + 4.1)) * mix(1.0, INSTANCE_CUSTOM.b, height) * 0.9;
	vec3 centre = (MODEL_MATRIX * vec4(cos(angle) * radius, height - 0.5, sin(angle) * radius, 1.0)).xyz;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(centre, 1.0));
	fade = lamp_power(INSTANCE_CUSTOM, TIME) * smoothstep(0.0, 0.15, height) * (1.0 - smoothstep(0.85, 1.0, height));
}

void fragment() {
	ALBEDO = mote_color;
	ALPHA = 0.75 * fade * max(1.0 - length((UV - vec2(0.5)) * 2.0), 0.0) * haze(length(VERTEX));
}

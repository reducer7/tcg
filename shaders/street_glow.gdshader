shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

#include "res://shaders/lamp_light.gdshaderinc"

uniform vec4 glow_color : source_color = vec4(1.0, 0.55, 0.16, 0.55);
uniform float falloff = 2.5;

varying float power;

void vertex() {
	power = lamp_power(INSTANCE_CUSTOM, TIME);
}

void fragment() {
	float distance_from_center = length((UV - vec2(0.5)) * 2.0);
	float glow = pow(max(1.0 - distance_from_center, 0.0), falloff);
	ALBEDO = glow_color.rgb;
	ALPHA = glow * glow_color.a * power * haze(length(VERTEX));
}

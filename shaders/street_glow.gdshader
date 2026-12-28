shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform vec4 glow_color : source_color = vec4(0.35, 0.95, 0.86, 0.55);

void fragment() {
	float distance_from_center = length((UV - vec2(0.5)) * 2.0);
	float glow = pow(max(1.0 - distance_from_center, 0.0), 2.5);
	ALBEDO = glow_color.rgb;
	ALPHA = glow * glow_color.a;
}

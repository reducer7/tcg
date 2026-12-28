shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

void fragment() {
	float fresnel = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	float edge = pow(max(abs(UV.x - 0.5), abs(UV.y - 0.5)) * 2.0, 7.0);
	float reflection = smoothstep(0.9, 0.99, sin((UV.x + UV.y * 0.5) * 12.0) * 0.5 + 0.5);
	float hue = 0.5 + 0.5 * sin(fresnel * 5.0 + UV.y * 3.0);
	vec3 foil = mix(vec3(0.2, 0.65, 0.72), vec3(0.66, 0.32, 0.61), hue);
	ALBEDO = mix(vec3(0.68, 0.46, 0.43), foil, edge);
	ALPHA = 0.012 + fresnel * 0.06 + reflection * 0.012 + edge * (0.018 + fresnel * 0.04);
}

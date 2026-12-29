shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

// A soft, slowly pulsing rim around something which can be picked up. The quad
// is larger than the card in front of it by margin on every side.

uniform vec2 half_size = vec2(0.05, 0.08);
uniform float margin = 0.03;
uniform vec3 color : source_color = vec3(0.3, 0.86, 0.9);

void fragment() {
	vec2 p = (UV - 0.5) * (half_size + margin) * 2.0;
	vec2 q = abs(p) - half_size;
	float outside = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
	float glow = exp(-max(outside, 0.0) * 130.0) * (1.0 - smoothstep(margin * 0.6, margin, outside));
	ALBEDO = color;
	ALPHA = glow * (0.6 + 0.25 * sin(TIME * 2.5));
}

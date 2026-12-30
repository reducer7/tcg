shader_type canvas_item;
// Eyelids closing over the view: a soft almond-shaped opening that narrows.

uniform float openness : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = UV - 0.5;
	float lid = openness * 1.2 * (1.0 - p.x * p.x * 1.6);
	COLOR = vec4(0.0, 0.0, 0.0, smoothstep(lid - 0.12, lid, abs(p.y)));
}

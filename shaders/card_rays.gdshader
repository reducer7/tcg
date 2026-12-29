shader_type canvas_item;

// Slowly turning shafts of light behind a presented card.

uniform vec3 inner : source_color = vec3(0.3, 0.7, 0.95);
uniform vec3 outer : source_color = vec3(0.6, 0.18, 0.75);

void fragment() {
	vec2 p = UV - 0.5;
	float r = length(p) * 2.0;
	float angle = atan(p.y, p.x);
	float rays = pow(0.5 + 0.5 * sin(angle * 11.0 + TIME * 0.25), 3.0)
			+ 0.6 * pow(0.5 + 0.5 * sin(angle * 7.0 - TIME * 0.17), 4.0);
	float fade = 1.0 - smoothstep(0.25, 1.0, r);
	vec3 color = mix(inner, outer, smoothstep(0.15, 0.7, r));
	COLOR = vec4(color, fade * (0.16 + rays * 0.17) * COLOR.a);
}

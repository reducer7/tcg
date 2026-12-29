shader_type spatial;
render_mode unshaded;

#include "res://shaders/lamp_light.gdshaderinc"

uniform vec3 lit_color : source_color = vec3(1.0, 0.82, 0.52);
uniform vec3 unlit_color : source_color = vec3(0.12, 0.09, 0.08);

varying float power;

void vertex() {
	power = lamp_power(INSTANCE_CUSTOM, TIME);
}

void fragment() {
	ALBEDO = mix(unlit_color, lit_color, power);
	// Drawn after the window fog so a lit panel still reads as a light source.
	ALPHA = haze(length(VERTEX)) * mix(0.25, 1.0, power);
}

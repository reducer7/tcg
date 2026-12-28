shader_type spatial;
render_mode unshaded;

uniform sampler2D atlas : source_color, filter_nearest;

void fragment() {
	vec3 source = texture(atlas, UV).rgb;
	float value = dot(source, vec3(0.299, 0.587, 0.114));
	ALBEDO = mix(vec3(0.025, 0.11, 0.14), vec3(0.14, 0.37, 0.38), value);
}

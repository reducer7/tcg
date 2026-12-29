shader_type spatial;

uniform sampler2D palette : filter_nearest;
uniform vec4 case_color : source_color;
uniform vec4 front_color : source_color;

void fragment() {
	// The model's palette greys identify its parts.
	float grey = texture(palette, UV).r * 255.0;
	bool is_front = grey < 5.0 || grey > 90.0;
	ALBEDO = is_front ? front_color.rgb : case_color.rgb;
}

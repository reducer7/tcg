shader_type sky;

uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_enable;

void sky() {
	vec3 clouds = texture(panorama, SKY_COORDS).rgb;
	// Deep navy-teal, keeping enough of the panorama for the clouds to read.
	COLOR = mix(clouds, vec3(0.004, 0.045, 0.075), 0.5) * 0.55;
}

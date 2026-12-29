shader_type spatial;
render_mode unshaded;

uniform vec4 tree_color : source_color;
varying vec3 world_normal;

void vertex() {
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float light = 0.65 + 0.45 * max(dot(normalize(world_normal), normalize(vec3(0.35, 0.8, 0.25))), 0.0);
	ALBEDO = tree_color.rgb * light;
}

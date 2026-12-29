shader_type canvas_item;
// Floats flat 2D text the way the cards move: a lazy 3D sway and a gentle bob.

// Middle of the control being swayed, in its own pixels.
uniform vec2 center = vec2(50.0, 20.0);
uniform float yaw_amount = 0.45;
uniform float pitch_amount = 0.35;
uniform float bob = 3.0;

const float DEPTH = 130.0;

void vertex() {
	float yaw = sin(TIME * 1.8) * yaw_amount;
	float pitch = cos(TIME * 1.4) * pitch_amount;
	vec2 p = VERTEX - center;
	float z = p.x * sin(yaw) + p.y * sin(pitch);
	p *= vec2(cos(yaw), cos(pitch));
	VERTEX = center + p * (DEPTH / (DEPTH + z)) + vec2(0.0, sin(TIME * 1.6) * bob);
}

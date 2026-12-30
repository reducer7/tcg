shader_type canvas_item;

// Shows only the part of a picture above or below a cut.

uniform float cut = 0.25;
uniform bool top = false;

void fragment() {
	if ((UV.y < cut) != top) {
		discard;
	}
}
